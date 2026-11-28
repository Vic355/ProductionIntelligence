-- =============================================================================
-- KMS schema, migration 0004: usage records (classroom and stage 3 floor)
-- sessions, questions, answers and citations, quiz attempts, outcomes,
-- feedback, setting observations, escalations, proposals.
--
-- These are records, not content: no status or versioning, append-mostly.
-- Polymorphic item references (citations, feedback targets, proposal targets)
-- use item_table + item_id + item_version, checked against kms.citable_tables.
-- =============================================================================
SET search_path = kms, public, extensions;

-- Tables whose rows can be cited, reported or proposed against.
CREATE FUNCTION kms.citable_tables() RETURNS text[]
LANGUAGE sql IMMUTABLE AS $$
  SELECT ARRAY['sections', 'parts', 'glossary_terms', 'procedures', 'media', 'recipe_values',
               'defect_codes', 'trees', 'tree_nodes', 'lessons', 'quiz_questions', 'documents',
               'assistant_rules']
$$;

CREATE TYPE kms.assist_mode AS ENUM ('classroom', 'floor');

CREATE TABLE kms.assist_sessions (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  mode        kms.assist_mode NOT NULL,
  person_id   uuid REFERENCES kms.people(id),       -- operator or student
  trainer_id  uuid REFERENCES kms.people(id),       -- classroom
  machine_id  uuid REFERENCES kms.machines(id),     -- floor: from the machine QR
  product_id  uuid REFERENCES kms.products(id),
  film_id     uuid REFERENCES kms.films(id),
  shift       text CHECK (shift IN ('1', '2', '3')),
  device      text,
  class_label text,                                  -- classroom group, e.g. "Batch Dec-2026"
  started_at  timestamptz NOT NULL DEFAULT now(),
  ended_at    timestamptz,
  CHECK (mode = 'classroom' OR machine_id IS NOT NULL)
);
CREATE INDEX assist_sessions_machine_idx ON kms.assist_sessions (machine_id, started_at);

CREATE TYPE kms.answer_path AS ENUM ('setting', 'tree', 'search');

CREATE TABLE kms.questions (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  session_id     uuid NOT NULL REFERENCES kms.assist_sessions(id),
  asked_by       uuid REFERENCES kms.people(id),
  text           text NOT NULL,
  language       kms.lang,
  path           kms.answer_path NOT NULL,
  defect_code_id uuid REFERENCES kms.defect_codes(id),
  setting_id     uuid REFERENCES kms.recipe_settings(id),
  is_gap         boolean NOT NULL DEFAULT false,   -- "not in the material yet" (report_gap)
  asked_at       timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX questions_gap_idx ON kms.questions (asked_at) WHERE is_gap;

CREATE TABLE kms.answers (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  question_id     uuid NOT NULL REFERENCES kms.questions(id),
  text            text NOT NULL,
  language        kms.lang,
  rules_id        uuid,                       -- FK added in 0005
  rules_version   integer,
  model           text,                       -- model id used, from the gateway
  response_ms     integer,
  checks_passed   boolean NOT NULL,
  check_failures  text[] NOT NULL DEFAULT '{}',   -- no_citation, number_not_cited, loto_missing, wrong_language, unapproved_row
  fell_back       boolean NOT NULL DEFAULT false, -- showed "not in the material yet"
  created_at      timestamptz NOT NULL DEFAULT now()
);

-- Every row or recipe value an answer cited, pinned to the version it saw.
CREATE TABLE kms.answer_citations (
  answer_id    uuid NOT NULL REFERENCES kms.answers(id) ON DELETE CASCADE,
  seq          smallint NOT NULL,
  item_table   text NOT NULL CHECK (item_table = ANY (kms.citable_tables())),
  item_id      uuid NOT NULL,
  item_version integer NOT NULL,
  item_status  kms.content_status NOT NULL,
  score        real,                          -- retrieval score
  PRIMARY KEY (answer_id, seq)
);
CREATE INDEX answer_citations_item_idx ON kms.answer_citations (item_table, item_id);

-- Quiz attempts (stage 2)
CREATE TABLE kms.quiz_attempts (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  session_id       uuid REFERENCES kms.assist_sessions(id),
  person_id        uuid NOT NULL REFERENCES kms.people(id),
  quiz_question_id uuid NOT NULL REFERENCES kms.quiz_questions(id),
  question_version integer NOT NULL,
  answer           jsonb NOT NULL,
  is_correct       boolean NOT NULL,
  answered_at      timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX quiz_attempts_question_idx ON kms.quiz_attempts (quiz_question_id, answered_at);

-- The repair log
CREATE TYPE kms.outcome_result AS ENUM ('solved', 'not_solved', 'called_mechanic');

CREATE TABLE kms.outcomes (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  session_id       uuid REFERENCES kms.assist_sessions(id),
  question_id      uuid REFERENCES kms.questions(id),
  machine_id       uuid NOT NULL REFERENCES kms.machines(id),
  defect_code_id   uuid REFERENCES kms.defect_codes(id),
  tree_id          uuid REFERENCES kms.trees(id),
  tree_version     integer,
  steps_tried      uuid[] NOT NULL DEFAULT '{}',      -- tree_nodes ids, in order
  fix_node_id      uuid REFERENCES kms.tree_nodes(id), -- the node that fixed it, if any
  fix_text         text,                               -- what fixed it, in the operator's words
  part_id          uuid REFERENCES kms.parts(id),
  result           kms.outcome_result NOT NULL,
  minutes_lost     integer CHECK (minutes_lost >= 0),
  reported_by      uuid REFERENCES kms.people(id),
  reported_at      timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX outcomes_defect_idx ON kms.outcomes (defect_code_id, reported_at);

CREATE TYPE kms.feedback_kind AS ENUM ('thumbs_up', 'thumbs_down', 'dont_understand', 'wrong');
CREATE TYPE kms.feedback_role AS ENUM ('student', 'trainer', 'operator', 'senior_operator', 'mechanic', 'engineer');

CREATE TABLE kms.feedback (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  answer_id    uuid REFERENCES kms.answers(id),
  item_table   text CHECK (item_table = ANY (kms.citable_tables())),   -- a specific row, if pointed at
  item_id      uuid,
  item_version integer,
  kind         kms.feedback_kind NOT NULL,
  comment      text,
  given_by     uuid REFERENCES kms.people(id),
  giver_role   kms.feedback_role NOT NULL,     -- a student's "wrong" carries low weight
  mode         kms.assist_mode NOT NULL,
  given_at     timestamptz NOT NULL DEFAULT now(),
  CHECK (answer_id IS NOT NULL OR item_id IS NOT NULL),
  CHECK ((item_table IS NULL) = (item_id IS NULL))
);
CREATE INDEX feedback_item_idx ON kms.feedback (item_table, item_id, kind);

-- Values operators report using on good runs (evidence for the recipe table)
CREATE TABLE kms.setting_observations (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  session_id      uuid REFERENCES kms.assist_sessions(id),
  machine_id      uuid NOT NULL REFERENCES kms.machines(id),
  product_id      uuid REFERENCES kms.products(id),
  film_id         uuid REFERENCES kms.films(id),
  setting_id      uuid NOT NULL REFERENCES kms.recipe_settings(id),
  value_num       numeric,
  value_text      text,
  speed_ppm       numeric,
  good_run        boolean NOT NULL,
  table_value_id  uuid REFERENCES kms.recipe_values(id),    -- what the recipe table said at the time
  table_value_version integer,
  reported_by     uuid REFERENCES kms.people(id),
  observed_at     timestamptz NOT NULL DEFAULT now(),
  CHECK (value_num IS NOT NULL OR value_text IS NOT NULL)
);
CREATE INDEX setting_observations_idx ON kms.setting_observations (machine_id, setting_id, observed_at);

CREATE TYPE kms.escalation_state AS ENUM ('created', 'sent', 'acknowledged', 'closed', 'failed');

CREATE TABLE kms.escalations (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  session_id     uuid REFERENCES kms.assist_sessions(id),
  outcome_id     uuid REFERENCES kms.outcomes(id),
  machine_id     uuid NOT NULL REFERENCES kms.machines(id),
  defect_code_id uuid REFERENCES kms.defect_codes(id),
  problem_text   text NOT NULL,
  steps_tried    uuid[] NOT NULL DEFAULT '{}',
  channel        text NOT NULL DEFAULT 'email',   -- placeholder until the escalation channel is chosen
  recipient      text,
  state          kms.escalation_state NOT NULL DEFAULT 'created',
  created_by     uuid REFERENCES kms.people(id),
  created_at     timestamptz NOT NULL DEFAULT now(),
  sent_at        timestamptz,
  closed_at      timestamptz
);

-- -----------------------------------------------------------------------------
-- Proposals (doc section 6). Written by the collector or by people; never
-- applied automatically. Accepting one creates a new version of the target
-- (source type floor or classroom evidence); "recheck source" sends it to Curator 1.
-- -----------------------------------------------------------------------------
CREATE TYPE kms.proposal_kind AS ENUM
  ('correction', 'new_knowledge', 'recipe_observation', 'tree_rerank', 'glossary_alias', 'explanation', 'quiz_rewording', 'gap');
CREATE TYPE kms.proposal_state AS ENUM ('open', 'accepted', 'rejected', 'recheck_source');

CREATE TABLE kms.proposals (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  kind           kms.proposal_kind NOT NULL,
  tag            kms.assist_mode NOT NULL,             -- classroom or floor
  priority       text NOT NULL DEFAULT 'normal' CHECK (priority IN ('low', 'normal', 'high')),
  target_table   text CHECK (target_table = ANY (kms.citable_tables())),
  target_id      uuid,
  target_version integer,
  summary        text NOT NULL,                        -- may be AI-written
  draft_change   jsonb,                                -- proposed new values for the target
  evidence_key   text NOT NULL,                        -- stable hash of the evidence set
  state          kms.proposal_state NOT NULL DEFAULT 'open',
  decision_reason text,
  decided_by     uuid REFERENCES kms.people(id),
  decided_at     timestamptz,
  result_version integer,                              -- target version created on accept
  created_by     uuid REFERENCES kms.people(id),       -- NULL when written by the collector
  created_by_worker text,                              -- e.g. "collector/classroom-votes"
  created_at     timestamptz NOT NULL DEFAULT now(),
  CHECK ((target_table IS NULL) = (target_id IS NULL)),
  CHECK (state = 'open' OR (decided_by IS NOT NULL AND decided_at IS NOT NULL)),
  CHECK (state <> 'rejected' OR decision_reason IS NOT NULL)
);
-- The same evidence never re-proposes the same thing (rejected ones keep their reason).
CREATE UNIQUE INDEX proposals_evidence_uq ON kms.proposals (kind, target_table, target_id, evidence_key) NULLS NOT DISTINCT;
CREATE INDEX proposals_queue_idx ON kms.proposals (state, tag, priority, created_at);
SELECT kms.make_logged_table('proposals');

CREATE TABLE kms.proposal_evidence (
  proposal_id    uuid NOT NULL REFERENCES kms.proposals(id) ON DELETE CASCADE,
  evidence_table text NOT NULL CHECK (evidence_table IN
                   ('feedback', 'outcomes', 'setting_observations', 'questions', 'quiz_attempts', 'answers')),
  evidence_id    uuid NOT NULL,
  note           text,
  PRIMARY KEY (proposal_id, evidence_table, evidence_id)
);
