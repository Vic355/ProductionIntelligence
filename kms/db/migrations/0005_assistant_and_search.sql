-- =============================================================================
-- KMS schema, migration 0005: assistant configuration, testing, search
-- =============================================================================
SET search_path = kms, public, extensions;

-- -----------------------------------------------------------------------------
-- Assistant rules: one row per mode, edited in place. Every edit is a new
-- version (change_history keeps each one); only the KB owner approves.
-- The backend loads the approved row; answers record rules_id + rules_version.
-- -----------------------------------------------------------------------------
CREATE TABLE kms.assistant_rules (
  id        uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code      kms.code NOT NULL UNIQUE,           -- RULES-CLASSROOM, RULES-FLOOR
  mode      kms.assist_mode NOT NULL UNIQUE,
  body      text NOT NULL,                      -- the instructions sent with every question
  min_citation_status kms.content_status NOT NULL,   -- classroom: extraction_checked, floor: approved
  default_lang kms.lang NOT NULL DEFAULT 'id',
  CHECK (min_citation_status IN ('extraction_checked', 'approved')),
  CHECK (mode <> 'floor' OR min_citation_status = 'approved')
);
SELECT kms.make_content_table('assistant_rules');

ALTER TABLE kms.answers ADD CONSTRAINT answers_rules_fk FOREIGN KEY (rules_id) REFERENCES kms.assistant_rules(id);

-- Every hosted model call, with names and IDs already removed by the gateway.
CREATE TABLE kms.gateway_log (
  id             bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  called_at      timestamptz NOT NULL DEFAULT now(),
  purpose        text NOT NULL CHECK (purpose IN ('answer', 'translation', 'proposal_summary', 'extraction', 'test', 'other')),
  provider       text NOT NULL,
  model          text NOT NULL,
  request_redacted text NOT NULL,
  response       text,
  input_tokens   integer,
  output_tokens  integer,
  cost_usd       numeric(10, 5),
  latency_ms     integer,
  answer_id      uuid REFERENCES kms.answers(id),
  test_run_id    uuid,                            -- FK below
  error          text
);
CREATE INDEX gateway_log_month_idx ON kms.gateway_log (called_at);
COMMENT ON TABLE kms.gateway_log IS 'Audit of every hosted model call. Monthly spend cap = sum(cost_usd) for the month.';

-- -----------------------------------------------------------------------------
-- Test set: approved questions with expected answers; a run per model, rules
-- and content version.
-- -----------------------------------------------------------------------------
CREATE TABLE kms.test_questions (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code          kms.code NOT NULL UNIQUE,         -- TQ-AW-001
  mode          kms.assist_mode NOT NULL,
  machine_kind  kms.code NOT NULL REFERENCES kms.machine_kinds(code),
  question      text NOT NULL,
  language      kms.lang NOT NULL,
  expected_path kms.answer_path,
  expected_answer text NOT NULL,
  must_cite     jsonb NOT NULL DEFAULT '[]',      -- [{"table":"sections","id":"..."}]
  must_contain  text[] NOT NULL DEFAULT '{}',     -- numbers or words that must appear
  must_refuse   boolean NOT NULL DEFAULT false    -- "not in the material yet" is the right answer
);
SELECT kms.make_content_table('test_questions');

CREATE TABLE kms.test_runs (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  started_at      timestamptz NOT NULL DEFAULT now(),
  finished_at     timestamptz,
  model           text NOT NULL,
  embedding_model text,
  rules_versions  jsonb NOT NULL,                 -- {"classroom": 4, "floor": 2}
  content_mark    bigint NOT NULL,                -- max(change_history.id) at the start: the content version
  total           integer,
  passed          integer,
  notes           text
);
ALTER TABLE kms.gateway_log ADD CONSTRAINT gateway_log_test_run_fk FOREIGN KEY (test_run_id) REFERENCES kms.test_runs(id);

CREATE TABLE kms.test_results (
  test_run_id      uuid NOT NULL REFERENCES kms.test_runs(id) ON DELETE CASCADE,
  test_question_id uuid NOT NULL REFERENCES kms.test_questions(id),
  question_version integer NOT NULL,
  answer_id        uuid REFERENCES kms.answers(id),
  passed           boolean NOT NULL,
  failure          text,
  PRIMARY KEY (test_run_id, test_question_id)
);

-- -----------------------------------------------------------------------------
-- Search (doc 4.7). The KMS API keeps this index: one row per chunk of a
-- searchable item that passed Curator 1, with its embedding ("meaning
-- fingerprint") and a keyword vector. Re-embedded when the item's version changes.
-- -----------------------------------------------------------------------------
CREATE TABLE kms.embedding_models (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  provider    text NOT NULL,
  model       text NOT NULL,
  dimensions  integer NOT NULL CHECK (dimensions = 1024),   -- column below is vector(1024)
  is_active   boolean NOT NULL DEFAULT false,
  added_at    timestamptz NOT NULL DEFAULT now(),
  UNIQUE (provider, model)
);
CREATE UNIQUE INDEX embedding_models_one_active ON kms.embedding_models (is_active) WHERE is_active;
COMMENT ON TABLE kms.embedding_models IS
  'Which model made each fingerprint. Changing the model = add a row, make it active, re-embed every chunk. '
  'Dimensions are fixed at 1024 (common for multilingual models); a model with another size needs a migration of search_chunks.embedding.';

CREATE TABLE kms.search_chunks (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  item_table     text NOT NULL CHECK (item_table = ANY (kms.citable_tables())),
  item_id        uuid NOT NULL,
  item_version   integer NOT NULL,
  chunk_no       smallint NOT NULL DEFAULT 1,
  status         kms.content_status NOT NULL,   -- copy of the item status, for filtering
  machine_kind   kms.code REFERENCES kms.machine_kinds(code),
  model_id       uuid REFERENCES kms.machine_models(id),
  part_ids       uuid[] NOT NULL DEFAULT '{}',
  topic_code     text REFERENCES kms.topics(code),
  language       kms.lang NOT NULL,
  body           text NOT NULL,                 -- text that was embedded (incl. glossary aliases)
  tsv            tsvector GENERATED ALWAYS AS (to_tsvector('simple', body)) STORED,
  embedding      vector(1024),
  embedding_model_id uuid REFERENCES kms.embedding_models(id),
  embedded_at    timestamptz,
  UNIQUE (item_table, item_id, chunk_no, language),
  CHECK ((embedding IS NULL) = (embedding_model_id IS NULL))
);
CREATE INDEX search_chunks_embedding_idx ON kms.search_chunks USING hnsw (embedding vector_cosine_ops);
CREATE INDEX search_chunks_tsv_idx       ON kms.search_chunks USING gin (tsv);
CREATE INDEX search_chunks_trgm_idx      ON kms.search_chunks USING gin (body gin_trgm_ops);
CREATE INDEX search_chunks_parts_idx     ON kms.search_chunks USING gin (part_ids);
CREATE INDEX search_chunks_filter_idx    ON kms.search_chunks (status, machine_kind, topic_code);
COMMENT ON TABLE kms.search_chunks IS 'Derived index for search_knowledge: vector + keyword + trigram. Rebuildable from the content tables at any time.';

-- Current version and status of any citable item.
CREATE VIEW kms.citable_items AS
            SELECT 'sections'::text       AS item_table, id, version, status FROM kms.sections
  UNION ALL SELECT 'parts',          id, version, status FROM kms.parts
  UNION ALL SELECT 'glossary_terms', id, version, status FROM kms.glossary_terms
  UNION ALL SELECT 'procedures',     id, version, status FROM kms.procedures
  UNION ALL SELECT 'media',          id, version, status FROM kms.media
  UNION ALL SELECT 'recipe_values',  id, version, status FROM kms.recipe_values
  UNION ALL SELECT 'defect_codes',   id, version, status FROM kms.defect_codes
  UNION ALL SELECT 'trees',          id, version, status FROM kms.trees
  UNION ALL SELECT 'lessons',        id, version, status FROM kms.lessons
  UNION ALL SELECT 'quiz_questions', id, version, status FROM kms.quiz_questions
  UNION ALL SELECT 'documents',      id, version, status FROM kms.documents
  UNION ALL SELECT 'assistant_rules', id, version, status FROM kms.assistant_rules;

-- Chunks to (re)embed: item changed, status changed, model changed, or never embedded.
CREATE VIEW kms.search_chunks_stale AS
SELECT c.id, c.item_table, c.item_id, c.item_version, i.version AS current_version,
       c.status, i.status AS current_status,
       CASE WHEN i.id IS NULL THEN 'item_gone'
            WHEN i.version <> c.item_version THEN 'item_changed'
            WHEN i.status  <> c.status THEN 'status_changed'
            WHEN c.embedding IS NULL THEN 'not_embedded'
            ELSE 'embedding_model_changed' END AS reason
FROM kms.search_chunks c
LEFT JOIN kms.citable_items i ON i.item_table = c.item_table AND i.id = c.item_id
WHERE i.id IS NULL OR i.version <> c.item_version OR i.status <> c.status
   OR c.embedding IS NULL
   OR c.embedding_model_id IS DISTINCT FROM (SELECT id FROM kms.embedding_models WHERE is_active);

-- Rebuild any version of an item from change_history (used to show what an answer cited).
CREATE FUNCTION kms.item_at_version(p_table text, p_id uuid, p_version integer) RETURNS jsonb
LANGUAGE sql STABLE AS $$
  SELECT new_data FROM kms.change_history
  WHERE item_table = p_table AND item_key = p_id::text AND version = p_version AND new_data IS NOT NULL
  ORDER BY id DESC LIMIT 1
$$;
