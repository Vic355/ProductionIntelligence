-- =============================================================================
-- KMS schema, migration 0003: stage 2 (teacher)
-- defect codes, troubleshooting trees, lessons, quizzes.
-- =============================================================================
SET search_path = kms, public, extensions;

-- One code per defect or breakdown, e.g. AW-SEAL-01 "pack open at the side seal".
CREATE TABLE kms.defect_codes (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code          kms.code NOT NULL UNIQUE,
  machine_kind  kms.code NOT NULL REFERENCES kms.machine_kinds(code),
  model_id      uuid,                              -- NULL = all models
  part_id       uuid REFERENCES kms.parts(id),     -- main part involved
  name_id       text NOT NULL,                     -- as written on the floor ("Pack open")
  name_en       text NOT NULL,
  name_zh       text,
  symptom_id    text,
  symptom_en    text,
  is_breakdown  boolean NOT NULL DEFAULT false,    -- breakdown answers must start with LOTO
  source_section_id uuid REFERENCES kms.sections(id),
  FOREIGN KEY (model_id, machine_kind) REFERENCES kms.machine_models(id, machine_kind)
);
SELECT kms.make_content_table('defect_codes');

-- Other parts a defect touches (the tree nodes name the exact part per step).
CREATE TABLE kms.defect_parts (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  defect_code_id uuid NOT NULL REFERENCES kms.defect_codes(id) ON DELETE CASCADE,
  part_id        uuid NOT NULL REFERENCES kms.parts(id),
  UNIQUE (defect_code_id, part_id)
);
SELECT kms.make_child_table('defect_parts', 'defect_codes', 'defect_code_id');

-- One troubleshooting tree per defect code (optionally one per model when the fix differs).
CREATE TABLE kms.trees (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  defect_code_id uuid NOT NULL REFERENCES kms.defect_codes(id),
  model_id       uuid REFERENCES kms.machine_models(id),   -- NULL = all models
  title_id       text NOT NULL,
  title_en       text NOT NULL
);
SELECT kms.make_content_table('trees');
CREATE UNIQUE INDEX trees_one_live_per_defect ON kms.trees (defect_code_id, model_id)
  NULLS NOT DISTINCT WHERE status <> 'outdated';

CREATE TYPE kms.tree_node_type AS ENUM ('safety', 'check', 'cause', 'fix', 'call_mechanic', 'end');

-- Nodes form a tree through parent_node_id; branch says which answer of the
-- parent leads here (yes / no for checks, next for a straight sequence).
CREATE TABLE kms.tree_nodes (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tree_id         uuid NOT NULL REFERENCES kms.trees(id) ON DELETE CASCADE,
  node_key        text NOT NULL CHECK (node_key ~ '^[a-z0-9_]+$'),   -- stable within the tree: "check_phase"
  parent_node_id  uuid REFERENCES kms.tree_nodes(id) ON DELETE CASCADE,
  branch          text NOT NULL DEFAULT 'next' CHECK (branch IN ('yes', 'no', 'next')),
  seq             smallint NOT NULL DEFAULT 1,
  node_type       kms.tree_node_type NOT NULL,
  text_id         text NOT NULL,
  text_en         text,
  part_id         uuid REFERENCES kms.parts(id),
  media_id        uuid REFERENCES kms.media(id),
  source_section_id uuid REFERENCES kms.sections(id),
  needs_engineering boolean NOT NULL DEFAULT false,
  UNIQUE (tree_id, node_key),
  CHECK (parent_node_id IS DISTINCT FROM id)
);
CREATE UNIQUE INDEX tree_nodes_one_root ON kms.tree_nodes (tree_id) WHERE parent_node_id IS NULL;
SELECT kms.make_child_table('tree_nodes', 'trees', 'tree_id');

-- A breakdown tree starts with a safety (LOTO) node.
CREATE FUNCTION kms.tree_root_rule() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.parent_node_id IS NULL AND NEW.node_type <> 'safety' AND EXISTS (
       SELECT 1 FROM kms.trees t JOIN kms.defect_codes d ON d.id = t.defect_code_id
       WHERE t.id = NEW.tree_id AND d.is_breakdown) THEN
    RAISE EXCEPTION 'tree_nodes: the first node of a breakdown tree must be a safety (LOTO) node'
      USING ERRCODE = 'check_violation';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER b_root_rule BEFORE INSERT OR UPDATE ON kms.tree_nodes
  FOR EACH ROW EXECUTE FUNCTION kms.tree_root_rule();

-- Lessons and quizzes
CREATE TABLE kms.lessons (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code         kms.code NOT NULL UNIQUE,
  machine_kind kms.code NOT NULL REFERENCES kms.machine_kinds(code),
  title_id     text NOT NULL,
  title_en     text NOT NULL,
  outline_id   text,
  outline_en   text,
  duration_min integer
);
SELECT kms.make_content_table('lessons');

CREATE TABLE kms.lesson_items (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  lesson_id  uuid NOT NULL REFERENCES kms.lessons(id) ON DELETE CASCADE,
  seq        smallint NOT NULL,
  section_id uuid REFERENCES kms.sections(id),
  part_id    uuid REFERENCES kms.parts(id),
  media_id   uuid REFERENCES kms.media(id),
  procedure_id uuid REFERENCES kms.procedures(id),
  note       text,
  UNIQUE (lesson_id, seq),
  CHECK (num_nonnulls(section_id, part_id, media_id, procedure_id) >= 1)
);
SELECT kms.make_child_table('lesson_items', 'lessons', 'lesson_id');

CREATE TYPE kms.quiz_kind AS ENUM ('single_choice', 'multi_choice', 'true_false', 'order_steps', 'identify_part');

CREATE TABLE kms.quiz_questions (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code        kms.code NOT NULL UNIQUE,
  lesson_id   uuid REFERENCES kms.lessons(id),
  kind        kms.quiz_kind NOT NULL,
  prompt_id   text NOT NULL,
  prompt_en   text,
  options     jsonb NOT NULL DEFAULT '[]',     -- [{"key":"a","id":"...","en":"..."}]
  correct     jsonb NOT NULL,                  -- ["b"] or ordered keys
  explanation_id text,
  explanation_en text,
  part_id     uuid REFERENCES kms.parts(id),
  section_id  uuid REFERENCES kms.sections(id),
  media_id    uuid REFERENCES kms.media(id),
  CHECK (jsonb_typeof(options) = 'array' AND jsonb_typeof(correct) = 'array')
);
SELECT kms.make_content_table('quiz_questions');
