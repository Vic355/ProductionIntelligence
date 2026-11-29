-- =============================================================================
-- KMS schema, migration 0002: core knowledge (stage 1)
-- machines, products and films, media, documents, sections, parts, glossary,
-- procedures, recipe table, conflicts.
--
-- "Scope" convention used by sections, procedures, recipe values, defect codes:
--   machine_kind  required  (AUTOWRAP)
--   model_id      optional  NULL = every model of that kind
--   machine_id    optional  NULL = every unit of that model
-- Composite foreign keys keep the three consistent (a unit must belong to the
-- model given, the model must be of the kind given).
-- =============================================================================
SET search_path = kms, public, extensions;

-- -----------------------------------------------------------------------------
-- Machines (the backbone, together with parts)
-- -----------------------------------------------------------------------------
CREATE TABLE kms.machine_kinds (
  code     kms.code PRIMARY KEY,         -- AUTOWRAP, FOLDER, LOGSAW ...
  name_id  text NOT NULL,
  name_en  text NOT NULL,
  name_zh  text,
  process_order smallint                  -- position in the converting flow
);
COMMENT ON TABLE kms.machine_kinds IS 'Kinds of unit in the converting flow: unwind, folder, accumulator, logsaw, bandsaw, autowrap, cartonizer.';

CREATE TABLE kms.machine_models (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code          kms.code NOT NULL UNIQUE,  -- AW-OK, AW-NEWOK, AW-CHENRONG
  machine_kind  kms.code NOT NULL REFERENCES kms.machine_kinds(code),
  name          text NOT NULL,             -- as operators say it: "OK", "New OK", "Chenrong"
  maker         text,
  variant       text,
  notes         text,
  UNIQUE (id, machine_kind)
);

CREATE TABLE kms.lines (
  id     uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code   kms.code NOT NULL UNIQUE,
  name   text NOT NULL,
  area   text,                             -- plant section
  notes  text,
  is_example boolean NOT NULL DEFAULT false
);

CREATE TABLE kms.machines (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code          kms.code NOT NULL UNIQUE,  -- AW-01 ... (printed on the machine QR)
  machine_kind  kms.code NOT NULL REFERENCES kms.machine_kinds(code),
  model_id      uuid NOT NULL,
  line_id       uuid REFERENCES kms.lines(id),
  name          text NOT NULL,             -- "Autowrap #3"
  floor_label   text,                      -- what is written on the machine, e.g. "B"
  variant       text,
  active        boolean NOT NULL DEFAULT true,
  is_example    boolean NOT NULL DEFAULT false,
  notes         text,
  FOREIGN KEY (model_id, machine_kind) REFERENCES kms.machine_models(id, machine_kind),
  UNIQUE (id, model_id)
);
COMMENT ON TABLE kms.machines IS 'Each physical unit, e.g. Autowrap #3. code is what the floor QR carries.';

-- -----------------------------------------------------------------------------
-- Products and films (conditions for recipe values and floor sessions)
-- -----------------------------------------------------------------------------
CREATE TABLE kms.products (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code        text NOT NULL UNIQUE,        -- mill SKU code as used by PPIC
  brand       text,
  name        text NOT NULL,
  sheets      integer CHECK (sheets > 0),
  ply         smallint CHECK (ply > 0),
  pack_length_mm numeric,
  active      boolean NOT NULL DEFAULT true,
  is_example  boolean NOT NULL DEFAULT false,
  notes       text
);

CREATE TABLE kms.films (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code         text NOT NULL UNIQUE,       -- film spec / item code
  brand        text,
  product_id   uuid REFERENCES kms.products(id),   -- printed film usually belongs to one SKU
  supplier     text,
  material     text,
  thickness_um numeric CHECK (thickness_um > 0),
  width_mm     numeric CHECK (width_mm > 0),
  has_eye_mark boolean NOT NULL DEFAULT true,
  active       boolean NOT NULL DEFAULT true,
  is_example   boolean NOT NULL DEFAULT false,
  notes        text
);

CREATE TABLE kms.topics (
  code    text PRIMARY KEY CHECK (code ~ '^[a-z][a-z_]*$'),
  name_id text NOT NULL,
  name_en text NOT NULL
);

-- Steps of the wrapping process (the order the pack travels). Parts point here.
CREATE TABLE kms.process_steps (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  machine_kind kms.code NOT NULL REFERENCES kms.machine_kinds(code),
  step_no      smallint NOT NULL,
  name_id      text NOT NULL,
  name_en      text NOT NULL,
  description_id text,
  description_en text,
  UNIQUE (machine_kind, step_no)
);

-- -----------------------------------------------------------------------------
-- Media (agreed convention, doc 4.5)
--   * id is the only handle anything outside the KMS API ever sees
--   * storage_name + storage_key say where the bytes are inside a storage
--   * key = 'media/<id>.<ext>', lowercase, '/' only, never an absolute path
--   * file_name is the readable original name, for people only
--   * sha256 fingerprint is checked after every storage move
-- Original documents (PPTX, manuals) are media rows too (kind = document):
-- their bytes stay in the local files folder, only the record goes online.
-- -----------------------------------------------------------------------------
CREATE TYPE kms.media_kind AS ENUM ('image', 'video', 'model_3d', 'audio', 'document');

CREATE TABLE kms.media (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  media_kind    kms.media_kind NOT NULL,
  storage_name  text NOT NULL REFERENCES kms.storage_locations(name) ON UPDATE CASCADE,
  storage_key   text NOT NULL,
  file_name     text NOT NULL,             -- readable name, e.g. "deck slide 042 - HMI home (OK).jpg"
  mime_type     text,
  byte_size     bigint CHECK (byte_size >= 0),
  sha256        text NOT NULL CHECK (sha256 ~ '^[0-9a-f]{64}$'),
  width_px      integer,
  height_px     integer,
  duration_s    numeric,
  caption_id    text,
  caption_en    text,
  transcript    text,
  source_document_id uuid,                 -- FK added after documents exists
  source_slide  integer,
  source_page   integer,
  UNIQUE (storage_name, storage_key),
  CONSTRAINT media_key_convention CHECK (
        storage_key = lower(storage_key)
    AND storage_key ~ ('^media/' || id::text || '(\.[a-z0-9]{1,8})?$')
  )
);
COMMENT ON TABLE kms.media IS
  'Images, video, 3D, originals. Callers only ever use media.id (GET /media/{id}); '
  'storage_name, storage_key and the storage root stay inside the KMS API.';
COMMENT ON COLUMN kms.media.storage_key IS 'media/<id>.<ext>, lowercase, forward slashes only. Never a drive letter, share or URL.';
SELECT kms.make_content_table('media');

-- Bytes for media whose storage kind is "database" (option to move images into Postgres later).
CREATE TABLE kms.media_blobs (
  media_id uuid PRIMARY KEY REFERENCES kms.media(id) ON DELETE CASCADE,
  bytes    bytea NOT NULL
);

-- Video time ranges per topic
CREATE TABLE kms.media_segments (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  media_id   uuid NOT NULL REFERENCES kms.media(id) ON DELETE CASCADE,
  start_s    numeric NOT NULL CHECK (start_s >= 0),
  end_s      numeric NOT NULL,
  topic_code text REFERENCES kms.topics(code),
  part_id    uuid,                          -- FK added after parts exists
  caption_id text,
  caption_en text,
  transcript text,
  CHECK (end_s > start_s)
);
SELECT kms.make_child_table('media_segments', 'media', 'media_id');

-- Hotspots on images (x, y as 0..1 of width/height) and 3D models (mesh named by part code)
CREATE TABLE kms.media_hotspots (
  id        uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  media_id  uuid NOT NULL REFERENCES kms.media(id) ON DELETE CASCADE,
  part_id   uuid NOT NULL,                  -- FK added after parts exists
  mesh_name text,                            -- glTF node name = part code
  x numeric, y numeric, z numeric,
  label     text
);
SELECT kms.make_child_table('media_hotspots', 'media', 'media_id');

-- -----------------------------------------------------------------------------
-- Documents (each source file)
-- -----------------------------------------------------------------------------
CREATE TYPE kms.doc_type AS ENUM
  ('deck', 'manual', 'sop', 'interview', 'floor_evidence', 'classroom_evidence', 'drawing', 'other');

CREATE TABLE kms.documents (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code          kms.code NOT NULL,            -- AW-DECK-TRAINING
  revision      text NOT NULL,
  title         text NOT NULL,
  doc_type      kms.doc_type NOT NULL,
  language      kms.lang NOT NULL,
  publisher     text,                         -- OEM, mill training, engineering ...
  revision_date date,
  machine_kind  kms.code NOT NULL REFERENCES kms.machine_kinds(code),
  model_id      uuid,
  machine_id    uuid,
  file_media_id uuid REFERENCES kms.media(id),   -- the original file (bytes stay local)
  supersedes_id uuid REFERENCES kms.documents(id),
  notes         text,
  UNIQUE (code, revision),
  FOREIGN KEY (model_id, machine_kind) REFERENCES kms.machine_models(id, machine_kind),
  FOREIGN KEY (machine_id, model_id) REFERENCES kms.machines(id, model_id),
  CHECK (machine_id IS NULL OR model_id IS NOT NULL)
);
COMMENT ON TABLE kms.documents IS 'Each source file: deck, manual, SOP, interview, floor evidence. Trust order for procedures: SOP > manual > deck > interview.';
SELECT kms.make_content_table('documents');

ALTER TABLE kms.media ADD CONSTRAINT media_source_document_fk
  FOREIGN KEY (source_document_id) REFERENCES kms.documents(id);

-- -----------------------------------------------------------------------------
-- Sections: one row per slide, manual section or interview point
-- -----------------------------------------------------------------------------
CREATE TYPE kms.locator_kind AS ENUM ('slide', 'page', 'heading', 'interview_point', 'video_range', 'other');

CREATE TABLE kms.sections (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  document_id   uuid NOT NULL REFERENCES kms.documents(id),
  seq           integer NOT NULL,              -- order inside the document
  locator_kind  kms.locator_kind NOT NULL,
  slide_no      integer,
  page_no       integer,
  page_to       integer,
  heading       text,
  body          text NOT NULL,                 -- extracted text in the source language
  language      kms.lang NOT NULL,
  topic_code    text REFERENCES kms.topics(code),
  tags          text[] NOT NULL DEFAULT '{}',
  machine_kind  kms.code NOT NULL REFERENCES kms.machine_kinds(code),
  model_id      uuid,
  machine_id    uuid,
  second_confirmed_by uuid REFERENCES kms.people(id),  -- interviews: second person
  contains_secret boolean NOT NULL DEFAULT false,      -- e.g. HMI passwords: never embedded, never sent to a model
  UNIQUE (document_id, seq),
  FOREIGN KEY (model_id, machine_kind) REFERENCES kms.machine_models(id, machine_kind),
  FOREIGN KEY (machine_id, model_id) REFERENCES kms.machines(id, model_id),
  CHECK (machine_id IS NULL OR model_id IS NOT NULL),
  CHECK (locator_kind <> 'slide' OR slide_no IS NOT NULL),
  CHECK (locator_kind <> 'page'  OR page_no  IS NOT NULL)
);
CREATE INDEX sections_document_idx ON kms.sections (document_id, slide_no, page_no);
CREATE INDEX sections_body_trgm ON kms.sections USING gin (body gin_trgm_ops);
COMMENT ON TABLE kms.sections IS 'Citable unit of knowledge. Referenced as document code + revision + slide/page, e.g. "AW-DECK-TRAINING r1, slide 93".';
SELECT kms.make_content_table('sections');

-- Interview content stays draft until a second person confirms it (doc 4.5).
CREATE FUNCTION kms.sections_interview_rule() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.status IN ('extraction_checked', 'approved')
     AND (SELECT doc_type FROM kms.documents WHERE id = NEW.document_id) = 'interview'
     AND (NEW.second_confirmed_by IS NULL OR NEW.second_confirmed_by IS NOT DISTINCT FROM NEW.created_by) THEN
    RAISE EXCEPTION 'sections: interview content needs a second person (second_confirmed_by) before it leaves draft'
      USING ERRCODE = 'check_violation';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER b_interview_rule BEFORE INSERT OR UPDATE ON kms.sections
  FOR EACH ROW EXECUTE FUNCTION kms.sections_interview_rule();

-- Translations (draft English of Bahasa slides, Bahasa of Chinese manual sections...)
CREATE TYPE kms.translation_source AS ENUM ('ai_draft', 'human');

CREATE TABLE kms.section_translations (
  section_id uuid NOT NULL REFERENCES kms.sections(id) ON DELETE CASCADE,
  language   kms.lang NOT NULL,
  body       text NOT NULL,
  source     kms.translation_source NOT NULL DEFAULT 'ai_draft',
  PRIMARY KEY (section_id, language)
);
ALTER TABLE kms.section_translations ADD COLUMN id uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE;
SELECT kms.make_child_table('section_translations', 'sections', 'section_id');

-- -----------------------------------------------------------------------------
-- Parts: the backbone every section, image, hotspot, tree node, defect and
-- log entry points to. One row per part of a machine kind (the autowrap
-- elevator), with per-model presence in part_models.
-- -----------------------------------------------------------------------------
CREATE TABLE kms.parts (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code            kms.code NOT NULL UNIQUE,     -- AW-DANCER; also the 3D mesh name
  machine_kind    kms.code NOT NULL REFERENCES kms.machine_kinds(code),
  parent_part_id  uuid REFERENCES kms.parts(id),
  deck_no         smallint,                     -- number in the training deck (1..22)
  process_step_id uuid REFERENCES kms.process_steps(id),
  name_id         text NOT NULL,
  name_en         text NOT NULL,
  name_zh         text,
  zh_machine_drafted boolean NOT NULL DEFAULT true,  -- Chinese name not yet checked by a person
  description_id  text,
  description_en  text,
  CHECK (parent_part_id IS DISTINCT FROM id)
);
CREATE INDEX parts_names_trgm ON kms.parts USING gin ((name_id || ' ' || name_en || ' ' || coalesce(name_zh, '')) gin_trgm_ops);
SELECT kms.make_content_table('parts');

CREATE TYPE kms.presence AS ENUM ('yes', 'no', 'unknown');

CREATE TABLE kms.part_models (
  id        uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  part_id   uuid NOT NULL REFERENCES kms.parts(id) ON DELETE CASCADE,
  model_id  uuid NOT NULL REFERENCES kms.machine_models(id),
  present   kms.presence NOT NULL,
  note      text,
  UNIQUE (part_id, model_id)
);
SELECT kms.make_child_table('part_models', 'parts', 'part_id');

CREATE TABLE kms.part_media (
  id        uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  part_id   uuid NOT NULL REFERENCES kms.parts(id) ON DELETE CASCADE,
  media_id  uuid NOT NULL REFERENCES kms.media(id),
  model_id  uuid REFERENCES kms.machine_models(id),   -- photo shows this model
  role      text NOT NULL DEFAULT 'photo' CHECK (role IN ('photo', 'diagram', 'video', 'model_3d')),
  seq       smallint NOT NULL DEFAULT 1,
  UNIQUE (part_id, media_id)
);
SELECT kms.make_child_table('part_media', 'parts', 'part_id');

-- Mill material numbers (nomat / SAP / stock codes). A KMS part can map to
-- several stock items (per model, per supplier, old and new numbers); some
-- parts (whole assemblies) have none. The nomat is a lookup key, never a link:
-- every table keeps pointing at parts.id, so correcting a nomat breaks nothing.
CREATE TABLE kms.part_numbers (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  part_id     uuid NOT NULL REFERENCES kms.parts(id) ON DELETE CASCADE,
  model_id    uuid REFERENCES kms.machine_models(id),   -- NULL = fits every model
  nomat       text NOT NULL,                            -- the mill's material number, as written
  system      text NOT NULL DEFAULT 'mill',             -- which numbering: mill, sap, oem ...
  description text,                                     -- stock description in the mill system
  supplier    text,
  active      boolean NOT NULL DEFAULT true,            -- false = old number kept for lookups
  note        text
);
CREATE UNIQUE INDEX part_numbers_uq ON kms.part_numbers (system, upper(nomat));
CREATE INDEX part_numbers_part_idx ON kms.part_numbers (part_id);
SELECT kms.make_child_table('part_numbers', 'parts', 'part_id');

ALTER TABLE kms.media_segments ADD CONSTRAINT media_segments_part_fk FOREIGN KEY (part_id) REFERENCES kms.parts(id);
ALTER TABLE kms.media_hotspots ADD CONSTRAINT media_hotspots_part_fk FOREIGN KEY (part_id) REFERENCES kms.parts(id);

-- Section labels and pictures
CREATE TABLE kms.section_parts (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  section_id uuid NOT NULL REFERENCES kms.sections(id) ON DELETE CASCADE,
  part_id    uuid NOT NULL REFERENCES kms.parts(id),
  UNIQUE (section_id, part_id)
);
CREATE INDEX section_parts_part_idx ON kms.section_parts (part_id);
SELECT kms.make_child_table('section_parts', 'sections', 'section_id');

CREATE TABLE kms.section_media (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  section_id uuid NOT NULL REFERENCES kms.sections(id) ON DELETE CASCADE,
  media_id   uuid NOT NULL REFERENCES kms.media(id),
  role       text NOT NULL DEFAULT 'figure' CHECK (role IN ('slide_image', 'figure', 'photo', 'video_clip', 'table_image')),
  seq        smallint NOT NULL DEFAULT 1,
  UNIQUE (section_id, media_id)
);
SELECT kms.make_child_table('section_media', 'sections', 'section_id');

-- -----------------------------------------------------------------------------
-- Glossary: terms in three languages plus aliases (classroom and floor slang)
-- -----------------------------------------------------------------------------
CREATE TABLE kms.glossary_terms (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  term_id       text NOT NULL,                -- Bahasa as used in the mill
  term_en       text NOT NULL,
  term_zh       text,
  zh_machine_drafted boolean NOT NULL DEFAULT true,
  definition_id text,
  definition_en text,
  machine_kind  kms.code REFERENCES kms.machine_kinds(code),   -- NULL = general
  part_id       uuid REFERENCES kms.parts(id),
  source_section_id uuid REFERENCES kms.sections(id)
);
CREATE UNIQUE INDEX glossary_terms_en_uq ON kms.glossary_terms (lower(term_en), coalesce(machine_kind, ''));
SELECT kms.make_content_table('glossary_terms');

CREATE TYPE kms.alias_origin AS ENUM ('document', 'classroom', 'floor', 'curator');

CREATE TABLE kms.glossary_aliases (
  id        uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  term_id   uuid NOT NULL REFERENCES kms.glossary_terms(id) ON DELETE CASCADE,
  alias     text NOT NULL,
  language  kms.lang,
  origin    kms.alias_origin NOT NULL,
  note      text
);
CREATE UNIQUE INDEX glossary_aliases_uq ON kms.glossary_aliases (term_id, lower(alias));
CREATE INDEX glossary_aliases_trgm ON kms.glossary_aliases USING gin (alias gin_trgm_ops);
SELECT kms.make_child_table('glossary_aliases', 'glossary_terms', 'term_id');

-- -----------------------------------------------------------------------------
-- Procedures: start-up, shut-down, film change, brand change, settings
-- -----------------------------------------------------------------------------
CREATE TYPE kms.procedure_kind AS ENUM
  ('startup', 'shutdown', 'film_change', 'brand_change', 'setting', 'reset', 'cleaning', 'other');

CREATE TABLE kms.procedures (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code          kms.code NOT NULL UNIQUE,      -- AW-PROC-FILM-CHANGE
  kind          kms.procedure_kind NOT NULL,
  title_id      text NOT NULL,
  title_en      text NOT NULL,
  machine_kind  kms.code NOT NULL REFERENCES kms.machine_kinds(code),
  model_id      uuid,
  machine_id    uuid,
  safety_note_id text,
  safety_note_en text,
  FOREIGN KEY (model_id, machine_kind) REFERENCES kms.machine_models(id, machine_kind),
  FOREIGN KEY (machine_id, model_id) REFERENCES kms.machines(id, model_id),
  CHECK (machine_id IS NULL OR model_id IS NOT NULL)
);
SELECT kms.make_content_table('procedures');

CREATE TABLE kms.procedure_steps (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  procedure_id  uuid NOT NULL REFERENCES kms.procedures(id) ON DELETE CASCADE,
  step_no       smallint NOT NULL,
  text_id       text NOT NULL,
  text_en       text,
  is_safety     boolean NOT NULL DEFAULT false,   -- LOTO, machine off, hot surface ...
  part_id       uuid REFERENCES kms.parts(id),
  media_id      uuid REFERENCES kms.media(id),
  source_section_id uuid REFERENCES kms.sections(id),
  UNIQUE (procedure_id, step_no)
);
SELECT kms.make_child_table('procedure_steps', 'procedures', 'procedure_id');

-- -----------------------------------------------------------------------------
-- Recipe table (doc 4.6). Not a document: one row per scope + conditions + setting.
-- Exact numbers are looked up here, never generated.
-- -----------------------------------------------------------------------------
CREATE TABLE kms.recipe_settings (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code         kms.code NOT NULL UNIQUE,       -- AW-TEMP-CROSS
  machine_kind kms.code NOT NULL REFERENCES kms.machine_kinds(code),
  name_id      text NOT NULL,
  name_en      text NOT NULL,
  unit         text,                            -- degC, mm, pack/min, encoder, -
  part_id      uuid REFERENCES kms.parts(id),
  description_en text
);
SELECT kms.make_logged_table('recipe_settings');

-- What the setting is called on each model's HMI
CREATE TABLE kms.recipe_setting_labels (
  id          uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
  setting_id  uuid NOT NULL REFERENCES kms.recipe_settings(id) ON DELETE CASCADE,
  model_id    uuid NOT NULL REFERENCES kms.machine_models(id),
  hmi_label   text NOT NULL,                    -- "Vaccuum", "Top1"
  hmi_screen  text,                             -- "User", "Normal"
  PRIMARY KEY (setting_id, model_id)
);
SELECT kms.make_logged_table('recipe_setting_labels');

CREATE TYPE kms.confidence AS ENUM ('oem_spec', 'observed_good', 'tested', 'unknown');
CREATE TYPE kms.value_source AS ENUM ('oem_manual', 'training_deck', 'hmi_photo', 'engineer', 'floor_observation', 'trial');

CREATE TABLE kms.recipe_values (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  setting_id    uuid NOT NULL REFERENCES kms.recipe_settings(id),
  machine_kind  kms.code NOT NULL REFERENCES kms.machine_kinds(code),
  model_id      uuid,                           -- NULL = any model
  machine_id    uuid,                           -- NULL = any unit
  product_id    uuid REFERENCES kms.products(id),   -- NULL = any product
  film_id       uuid REFERENCES kms.films(id),      -- NULL = any film
  speed_min_ppm numeric,                        -- NULL = any speed
  speed_max_ppm numeric,
  value_num     numeric,
  value_min     numeric,
  value_max     numeric,
  value_text    text,                           -- for settings that are not numbers (e.g. "Mark")
  unit          text,
  confidence    kms.confidence NOT NULL,
  value_source  kms.value_source NOT NULL,
  source_section_id uuid REFERENCES kms.sections(id),
  source_page   integer,
  source_slide  integer,
  note          text,
  FOREIGN KEY (model_id, machine_kind) REFERENCES kms.machine_models(id, machine_kind),
  FOREIGN KEY (machine_id, model_id) REFERENCES kms.machines(id, model_id),
  CHECK (machine_id IS NULL OR model_id IS NOT NULL),
  CHECK (value_min IS NULL OR value_max IS NULL OR value_min <= value_max),
  CHECK (speed_min_ppm IS NULL OR speed_max_ppm IS NULL OR speed_min_ppm <= speed_max_ppm),
  -- Ranges are never invented: without a value the confidence must say unknown.
  CHECK (confidence = 'unknown' OR value_num IS NOT NULL OR value_min IS NOT NULL OR value_max IS NOT NULL OR value_text IS NOT NULL)
);
COMMENT ON TABLE kms.recipe_values IS 'Settings per machine scope and conditions. Lookup picks the most specific matching row (kms.get_recipe_value).';
SELECT kms.make_content_table('recipe_values');

-- One live row per setting and exact set of conditions.
CREATE UNIQUE INDEX recipe_values_conditions_uq ON kms.recipe_values
  (setting_id, machine_kind, model_id, machine_id, product_id, film_id, speed_min_ppm, speed_max_ppm)
  NULLS NOT DISTINCT WHERE status <> 'outdated';

-- Most specific matching row for a unit and conditions.
-- Specificity: unit > film > product > model > speed band. Outdated rows never match.
CREATE FUNCTION kms.get_recipe_value(
  p_machine_code text,
  p_setting_code text,
  p_product_id   uuid DEFAULT NULL,
  p_film_id      uuid DEFAULT NULL,
  p_speed_ppm    numeric DEFAULT NULL,
  p_min_status   kms.content_status DEFAULT 'approved'
) RETURNS TABLE (
  recipe_value_id uuid, version integer, status kms.content_status,
  value_num numeric, value_min numeric, value_max numeric, value_text text, unit text,
  confidence kms.confidence, value_source kms.value_source,
  source_section_id uuid, source_page integer, source_slide integer, specificity integer
)
LANGUAGE sql STABLE AS $$
  SELECT r.id, r.version, r.status, r.value_num, r.value_min, r.value_max, r.value_text,
         coalesce(r.unit, s.unit), r.confidence, r.value_source,
         r.source_section_id, r.source_page, r.source_slide,
         (CASE WHEN r.machine_id    IS NOT NULL THEN 16 ELSE 0 END
        + CASE WHEN r.film_id       IS NOT NULL THEN 8  ELSE 0 END
        + CASE WHEN r.product_id    IS NOT NULL THEN 4  ELSE 0 END
        + CASE WHEN r.model_id      IS NOT NULL THEN 2  ELSE 0 END
        + CASE WHEN r.speed_min_ppm IS NOT NULL OR r.speed_max_ppm IS NOT NULL THEN 1 ELSE 0 END) AS specificity
  FROM kms.machines m
  JOIN kms.recipe_settings s ON s.code = p_setting_code AND s.machine_kind = m.machine_kind
  JOIN kms.recipe_values r   ON r.setting_id = s.id AND r.machine_kind = m.machine_kind
  WHERE m.code = p_machine_code
    AND r.status >= p_min_status AND r.status <> 'outdated'
    AND (r.model_id   IS NULL OR r.model_id   = m.model_id)
    AND (r.machine_id IS NULL OR r.machine_id = m.id)
    AND (r.product_id IS NULL OR r.product_id = p_product_id)
    AND (r.film_id    IS NULL OR r.film_id    = p_film_id)
    AND (r.speed_min_ppm IS NULL OR p_speed_ppm >= r.speed_min_ppm)
    AND (r.speed_max_ppm IS NULL OR p_speed_ppm <= r.speed_max_ppm)
  ORDER BY specificity DESC, r.status DESC, r.updated_at DESC
  LIMIT 1
$$;

-- -----------------------------------------------------------------------------
-- Conflicts: two items that disagree, and what a person decided
-- -----------------------------------------------------------------------------
CREATE TYPE kms.conflict_state AS ENUM ('open', 'not_a_conflict', 'decided');

CREATE TABLE kms.conflicts (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  item_a_table   text NOT NULL,
  item_a_id      uuid NOT NULL,
  item_a_version integer,
  item_b_table   text NOT NULL,
  item_b_id      uuid NOT NULL,
  item_b_version integer,
  description    text NOT NULL,
  state          kms.conflict_state NOT NULL DEFAULT 'open',
  -- different machine / product / date counts as "not a conflict" (doc 4.5)
  resolution     text CHECK (resolution IN ('a_wins', 'b_wins', 'both_valid_different_scope', 'merged', 'neither')),
  rule_applied   text CHECK (rule_applied IN ('different_scope', 'recipe_table', 'sop_over_manual_over_deck_over_interview', 'strictest_safety', 'person_decision')),
  reason         text,
  raised_by      uuid REFERENCES kms.people(id),
  raised_at      timestamptz NOT NULL DEFAULT now(),
  decided_by     uuid REFERENCES kms.people(id),
  decided_at     timestamptz,
  CHECK (state = 'open' OR (reason IS NOT NULL AND decided_by IS NOT NULL AND decided_at IS NOT NULL))
);
SELECT kms.make_logged_table('conflicts');

SELECT kms.make_logged_table('machine_models');
SELECT kms.make_logged_table('machines');
SELECT kms.make_logged_table('lines');
SELECT kms.make_logged_table('products');
SELECT kms.make_logged_table('films');
