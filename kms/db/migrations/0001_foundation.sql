-- =============================================================================
-- KMS schema, migration 0001: foundation
-- PostgreSQL 17 + pgvector (Supabase, Singapore). Runs on plain PostgreSQL too,
-- so a later move to a mill server is a dump and restore.
--
-- This file holds what every other table relies on:
--   * extensions, the kms schema and shared enums
--   * people (who did what) and the actor setting
--   * storage_locations (the only place an absolute path or URL may live)
--   * change_history and the triggers that version, guard and log content rows
--   * helpers that attach the content columns and triggers to a table
--
-- Conventions (see kms/db/README.md for the long version):
--   * Every table links by UUID. People and screens use the readable `code`
--     (AW-01, AW-DANCER, AW-SEAL-01). Codes can be renamed without breaking links.
--   * Content rows carry status, version, owner and who checked/approved them.
--   * The API names the acting person once per transaction:
--         SET LOCAL kms.actor = '<people.id>';
--     Triggers stamp it on rows and on change_history.
-- =============================================================================

CREATE EXTENSION IF NOT EXISTS vector;     -- embeddings (pgvector)
CREATE EXTENSION IF NOT EXISTS pg_trgm;    -- fuzzy matching of names and aliases

CREATE SCHEMA IF NOT EXISTS kms;
COMMENT ON SCHEMA kms IS 'Knowledge Management System for the operator AI helper. Only the KMS API reads and writes here.';

SET search_path = kms, public, extensions;

-- -----------------------------------------------------------------------------
-- Shared enums
-- -----------------------------------------------------------------------------

-- Order matters: draft < extraction_checked < approved < outdated.
-- "Minimum status" filters (classroom = extraction_checked, floor = approved)
-- use this order and always exclude outdated.
CREATE TYPE kms.content_status AS ENUM ('draft', 'extraction_checked', 'approved', 'outdated');
COMMENT ON TYPE kms.content_status IS
  'draft = extracted by script, unchecked; extraction_checked = Curator 1 confirmed it matches the source; '
  'approved = Curator 2 confirmed the knowledge; outdated = superseded, kept for history and old citations.';

CREATE TYPE kms.lang AS ENUM ('id', 'en', 'zh');   -- Bahasa Indonesia, English, Chinese

CREATE TYPE kms.person_role AS ENUM
  ('operator', 'senior_operator', 'trainer', 'mechanic', 'engineer',
   'curator', 'reviewer', 'kb_owner', 'admin');

-- -----------------------------------------------------------------------------
-- People
-- Identities stay in the database; they are never sent to a model.
-- auth_user_id holds the Supabase Auth user id (no FK, so the schema also
-- restores on a mill server that uses Active Directory or Keycloak instead).
-- -----------------------------------------------------------------------------
CREATE TABLE kms.people (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  display_name  text NOT NULL,
  employee_no   text UNIQUE,
  roles         kms.person_role[] NOT NULL DEFAULT '{}',
  auth_user_id  uuid UNIQUE,
  preferred_lang kms.lang NOT NULL DEFAULT 'id',
  active        boolean NOT NULL DEFAULT true,
  created_at    timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE kms.people IS 'Operators, trainers, curators, reviewers. Only reviewers (or the KB owner) approve content; only the KB owner approves assistant rules.';

CREATE FUNCTION kms.current_actor() RETURNS uuid
LANGUAGE sql STABLE AS $$
  SELECT nullif(current_setting('kms.actor', true), '')::uuid
$$;
COMMENT ON FUNCTION kms.current_actor() IS 'The person the API is acting for, from SET LOCAL kms.actor. NULL for scripts and migrations.';

CREATE FUNCTION kms.has_role(p_person uuid, VARIADIC p_roles kms.person_role[]) RETURNS boolean
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (SELECT 1 FROM kms.people WHERE id = p_person AND active AND roles && p_roles)
$$;

-- -----------------------------------------------------------------------------
-- Storage locations (agreed media convention, doc section 4.5)
-- Media rows store storage_name + key only. This table is the single place that
-- says where a storage really is. Moving files = changing one row here.
-- -----------------------------------------------------------------------------
CREATE TYPE kms.storage_kind AS ENUM ('local_folder', 'network_share', 'object_store', 'video_server', 'database');

CREATE TABLE kms.storage_locations (
  name        text PRIMARY KEY CHECK (name ~ '^[a-z][a-z0-9_-]*$'),
  kind        kms.storage_kind NOT NULL,
  root        text,           -- absolute folder, share or URL; NULL when kind = database
  description text,
  active      boolean NOT NULL DEFAULT true,
  updated_at  timestamptz NOT NULL DEFAULT now(),
  CHECK ((kind = 'database') = (root IS NULL))
);
COMMENT ON TABLE kms.storage_locations IS
  'Storage name -> root. The only table allowed to hold an absolute path or URL. '
  'A PC may override the root of a local_folder in its own config (the files folder can sit on a different drive per PC).';

-- -----------------------------------------------------------------------------
-- Change history: every insert, edit, status change and delete of a tracked row.
-- new_data is the full row after the change, so any version of an item can be
-- rebuilt ("what did section X say at v3, when the assistant cited it?").
-- -----------------------------------------------------------------------------
CREATE TABLE kms.change_history (
  id           bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  item_table   text NOT NULL,
  item_id      uuid,                 -- id of the row (NULL for tables keyed by code or name)
  item_key     text NOT NULL,        -- id, code or name as text: always set
  version      integer,              -- version of the item after the change (content tables)
  action       text NOT NULL CHECK (action IN ('insert', 'edit', 'status', 'delete')),
  from_status  kms.content_status,
  to_status    kms.content_status,
  old_data     jsonb,
  new_data     jsonb,
  changed_by   uuid REFERENCES kms.people(id),
  changed_at   timestamptz NOT NULL DEFAULT clock_timestamp(),
  note         text
);
CREATE INDEX change_history_item_idx ON kms.change_history (item_table, item_key, id);
CREATE INDEX change_history_by_idx   ON kms.change_history (changed_by, changed_at);
COMMENT ON TABLE kms.change_history IS 'Append-only audit of every tracked row: item, version, from, to, by whom, when. note comes from SET LOCAL kms.change_note.';

-- Columns that are bookkeeping, not content. A change limited to these does not
-- create a new version.
CREATE FUNCTION kms.meta_columns() RETURNS text[]
LANGUAGE sql IMMUTABLE AS $$
  SELECT ARRAY['status', 'version', 'owner_id', 'status_note',
               'created_at', 'created_by', 'updated_at', 'updated_by',
               'checked_at', 'checked_by', 'approved_at', 'approved_by']
$$;

-- -----------------------------------------------------------------------------
-- Content guard (BEFORE INSERT OR UPDATE on every content table)
--   * new rows start as draft or extraction_checked, version 1
--   * allowed moves: draft -> extraction_checked -> approved -> outdated,
--     and back to draft ("Recheck source", note required)
--   * draft can never jump straight to approved (both curator steps are needed)
--   * a content edit bumps the version; editing an approved row without a fresh
--     approval drops it to extraction_checked so it must be approved again
--   * only reviewers / KB owner approve; only the KB owner approves assistant rules
--   * outdated rows are frozen
-- -----------------------------------------------------------------------------
CREATE FUNCTION kms.content_guard() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
  actor   uuid := kms.current_actor();
  changed boolean;
BEGIN
  IF TG_OP = 'INSERT' THEN
    NEW.version    := 1;
    NEW.created_at := coalesce(NEW.created_at, now());
    NEW.created_by := coalesce(NEW.created_by, actor);
    NEW.updated_at := NEW.created_at;
    NEW.updated_by := NEW.created_by;
    NEW.owner_id   := coalesce(NEW.owner_id, NEW.created_by);
    IF NEW.status NOT IN ('draft', 'extraction_checked') THEN
      RAISE EXCEPTION '%: new rows start as draft or extraction_checked, not %', TG_TABLE_NAME, NEW.status
        USING ERRCODE = 'check_violation';
    END IF;
    IF NEW.status = 'extraction_checked' THEN
      NEW.checked_at := coalesce(NEW.checked_at, now());
      NEW.checked_by := coalesce(NEW.checked_by, actor);
    END IF;
    RETURN NEW;
  END IF;

  -- UPDATE
  IF OLD.status = 'outdated' THEN
    RAISE EXCEPTION '%: row % is outdated and frozen; create a new row instead', TG_TABLE_NAME, OLD.id
      USING ERRCODE = 'check_violation';
  END IF;

  changed := (to_jsonb(NEW) - kms.meta_columns()) IS DISTINCT FROM (to_jsonb(OLD) - kms.meta_columns());

  NEW.created_at := OLD.created_at;
  NEW.created_by := OLD.created_by;
  -- Edits inside the transaction that created the row (e.g. adding its steps
  -- or translations right after the insert) still belong to version 1.
  NEW.version    := OLD.version + CASE WHEN changed AND OLD.created_at <> now() THEN 1 ELSE 0 END;
  NEW.updated_at := now();
  NEW.updated_by := coalesce(actor, NEW.updated_by);

  -- An approved row whose content changed needs a fresh approval in the same update.
  IF changed AND OLD.status = 'approved' AND NEW.status = 'approved'
     AND NEW.approved_at IS NOT DISTINCT FROM OLD.approved_at
     AND NEW.approved_by IS NOT DISTINCT FROM OLD.approved_by THEN
    NEW.status := 'extraction_checked';
    NEW.approved_at := NULL;
    NEW.approved_by := NULL;
  END IF;

  IF NEW.status IS DISTINCT FROM OLD.status THEN
    IF NOT (
         (OLD.status = 'draft'              AND NEW.status IN ('extraction_checked', 'outdated'))
      OR (OLD.status = 'extraction_checked' AND NEW.status IN ('draft', 'approved', 'outdated'))
      OR (OLD.status = 'approved'           AND NEW.status IN ('draft', 'extraction_checked', 'outdated'))
    ) THEN
      RAISE EXCEPTION '%: status % -> % is not allowed (draft must pass the extraction check before approval)',
        TG_TABLE_NAME, OLD.status, NEW.status USING ERRCODE = 'check_violation';
    END IF;

    IF NEW.status = 'draft' THEN            -- "Recheck source"
      IF NEW.status_note IS NULL OR NEW.status_note IS NOT DISTINCT FROM OLD.status_note THEN
        RAISE EXCEPTION '%: sending a row back to draft needs a status_note saying what to recheck', TG_TABLE_NAME
          USING ERRCODE = 'check_violation';
      END IF;
      NEW.checked_at := NULL; NEW.checked_by := NULL;
      NEW.approved_at := NULL; NEW.approved_by := NULL;
    ELSIF NEW.status = 'extraction_checked' THEN
      NEW.checked_at := now();
      NEW.checked_by := coalesce(actor, NEW.checked_by);
      NEW.approved_at := NULL; NEW.approved_by := NULL;
    END IF;
  END IF;

  -- Fresh approval (status moved to approved, or approval re-stamped with an edit).
  IF NEW.status = 'approved' AND (OLD.status <> 'approved'
       OR NEW.approved_at IS DISTINCT FROM OLD.approved_at
       OR NEW.approved_by IS DISTINCT FROM OLD.approved_by) THEN
    NEW.approved_by := coalesce(actor, NEW.approved_by);
    NEW.approved_at := CASE WHEN NEW.approved_at IS DISTINCT FROM OLD.approved_at
                            THEN coalesce(NEW.approved_at, now()) ELSE now() END;
    IF NEW.approved_by IS NULL THEN
      RAISE EXCEPTION '%: approval needs an approver (SET LOCAL kms.actor or approved_by)', TG_TABLE_NAME
        USING ERRCODE = 'check_violation';
    END IF;
    IF TG_TABLE_NAME = 'assistant_rules' THEN
      IF NOT kms.has_role(NEW.approved_by, 'kb_owner') THEN
        RAISE EXCEPTION 'assistant_rules: only the KB owner approves rule changes' USING ERRCODE = 'insufficient_privilege';
      END IF;
    ELSIF NOT kms.has_role(NEW.approved_by, 'reviewer', 'kb_owner') THEN
      RAISE EXCEPTION '%: only reviewers or the KB owner approve content', TG_TABLE_NAME USING ERRCODE = 'insufficient_privilege';
    END IF;
  END IF;

  RETURN NEW;
END $$;

-- -----------------------------------------------------------------------------
-- Change logger (AFTER INSERT OR UPDATE OR DELETE on content, child and reference tables)
-- -----------------------------------------------------------------------------
CREATE FUNCTION kms.log_change() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
  o jsonb := CASE WHEN TG_OP <> 'INSERT' THEN to_jsonb(OLD) END;
  n jsonb := CASE WHEN TG_OP <> 'DELETE' THEN to_jsonb(NEW) END;
  act text;
BEGIN
  IF TG_OP = 'UPDATE' THEN
    IF (o - ARRAY['updated_at', 'updated_by']) = (n - ARRAY['updated_at', 'updated_by']) THEN
      RETURN NULL;                         -- nothing but a touch
    END IF;
    act := CASE WHEN (o - kms.meta_columns()) = (n - kms.meta_columns()) THEN 'status' ELSE 'edit' END;
  ELSE
    act := lower(TG_OP);
  END IF;

  INSERT INTO kms.change_history (item_table, item_id, item_key, version, action, from_status, to_status,
                                  old_data, new_data, changed_by, note)
  VALUES (TG_TABLE_NAME,
          coalesce(n ->> 'id', o ->> 'id')::uuid,
          coalesce(n ->> 'id', o ->> 'id', n ->> 'code', o ->> 'code', n ->> 'name', o ->> 'name'),
          coalesce(n ->> 'version', o ->> 'version')::integer,
          act,
          (o ->> 'status')::kms.content_status,
          (n ->> 'status')::kms.content_status,
          o, n,
          kms.current_actor(),
          nullif(current_setting('kms.change_note', true), ''));
  RETURN NULL;
END $$;

-- -----------------------------------------------------------------------------
-- Child rows (procedure steps, tree nodes, translations, labels...) have no
-- status of their own. Changing one counts as a content change of its parent:
-- the parent's child_rev goes up, which bumps its version and, if it was
-- approved, sends it back for approval.
-- Trigger args: parent table, FK column in the child.
-- -----------------------------------------------------------------------------
CREATE FUNCTION kms.touch_parent() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
  parent_tbl text := TG_ARGV[0];
  fk_col     text := TG_ARGV[1];
  new_parent uuid := CASE WHEN TG_OP <> 'DELETE' THEN (to_jsonb(NEW) ->> fk_col)::uuid END;
  old_parent uuid := CASE WHEN TG_OP <> 'INSERT' THEN (to_jsonb(OLD) ->> fk_col)::uuid END;
BEGIN
  IF TG_OP = 'UPDATE' AND to_jsonb(NEW) = to_jsonb(OLD) THEN
    RETURN NULL;
  END IF;
  IF new_parent IS NOT NULL THEN
    EXECUTE format('UPDATE kms.%I SET child_rev = child_rev + 1 WHERE id = $1', parent_tbl) USING new_parent;
  END IF;
  IF old_parent IS NOT NULL AND old_parent IS DISTINCT FROM new_parent THEN
    EXECUTE format('UPDATE kms.%I SET child_rev = child_rev + 1 WHERE id = $1', parent_tbl) USING old_parent;
  END IF;
  RETURN NULL;
END $$;

-- -----------------------------------------------------------------------------
-- Helpers used by later migrations
-- -----------------------------------------------------------------------------

-- Adds the standard content columns, the approval check and the triggers.
CREATE FUNCTION kms.make_content_table(p_table text) RETURNS void
LANGUAGE plpgsql AS $$
BEGIN
  EXECUTE format($f$
    ALTER TABLE kms.%1$I
      ADD COLUMN status      kms.content_status NOT NULL DEFAULT 'draft',
      ADD COLUMN version     integer NOT NULL DEFAULT 1,
      ADD COLUMN child_rev   integer NOT NULL DEFAULT 0,
      ADD COLUMN owner_id    uuid REFERENCES kms.people(id),
      ADD COLUMN status_note text,
      ADD COLUMN created_at  timestamptz NOT NULL DEFAULT now(),
      ADD COLUMN created_by  uuid REFERENCES kms.people(id),
      ADD COLUMN updated_at  timestamptz NOT NULL DEFAULT now(),
      ADD COLUMN updated_by  uuid REFERENCES kms.people(id),
      ADD COLUMN checked_at  timestamptz,
      ADD COLUMN checked_by  uuid REFERENCES kms.people(id),
      ADD COLUMN approved_at timestamptz,
      ADD COLUMN approved_by uuid REFERENCES kms.people(id),
      ADD CONSTRAINT %2$I CHECK (status <> 'approved' OR (approved_by IS NOT NULL AND approved_at IS NOT NULL)),
      ADD CONSTRAINT %3$I CHECK (status NOT IN ('extraction_checked', 'approved') OR checked_at IS NOT NULL)
  $f$, p_table, p_table || '_approved_has_approver', p_table || '_checked_has_time');
  EXECUTE format('CREATE INDEX %I ON kms.%I (status)', p_table || '_status_idx', p_table);
  EXECUTE format('CREATE TRIGGER a_guard BEFORE INSERT OR UPDATE ON kms.%I FOR EACH ROW EXECUTE FUNCTION kms.content_guard()', p_table);
  EXECUTE format('CREATE TRIGGER z_log AFTER INSERT OR UPDATE OR DELETE ON kms.%I FOR EACH ROW EXECUTE FUNCTION kms.log_change()', p_table);
END $$;

-- Logs a child table and ties its changes to the parent's version.
CREATE FUNCTION kms.make_child_table(p_table text, p_parent text, p_fk text) RETURNS void
LANGUAGE plpgsql AS $$
BEGIN
  EXECUTE format('CREATE TRIGGER z_log AFTER INSERT OR UPDATE OR DELETE ON kms.%I FOR EACH ROW EXECUTE FUNCTION kms.log_change()', p_table);
  EXECUTE format('CREATE TRIGGER y_touch_parent AFTER INSERT OR UPDATE OR DELETE ON kms.%I FOR EACH ROW EXECUTE FUNCTION kms.touch_parent(%L, %L)',
                 p_table, p_parent, p_fk);
END $$;

-- Logs a reference table (machines, products...) without content workflow.
CREATE FUNCTION kms.make_logged_table(p_table text) RETURNS void
LANGUAGE plpgsql AS $$
BEGIN
  EXECUTE format('CREATE TRIGGER z_log AFTER INSERT OR UPDATE OR DELETE ON kms.%I FOR EACH ROW EXECUTE FUNCTION kms.log_change()', p_table);
END $$;

SELECT kms.make_logged_table('people');
SELECT kms.make_logged_table('storage_locations');

-- Readable codes: upper case letters and digits in dash-separated groups,
-- e.g. AW-01, AW-DANCER, AW-SEAL-01. Also safe as 3D mesh names.
CREATE DOMAIN kms.code AS text CHECK (VALUE ~ '^[A-Z0-9]+(-[A-Z0-9]+)*$' AND length(VALUE) <= 40);
