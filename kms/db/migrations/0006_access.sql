-- =============================================================================
-- KMS schema, migration 0006: access
-- The KMS API is the only way in (doc 4.2). On Supabase the anon and
-- authenticated roles get nothing: row level security is on for every table
-- and no policies are defined, so the PostgREST endpoints return no rows even
-- if the kms schema is exposed by mistake. The API connects with its own
-- database role (or the service role), which bypasses RLS as table owner.
-- =============================================================================
SET search_path = kms, public, extensions;

DO $$
DECLARE t record;
BEGIN
  FOR t IN SELECT tablename FROM pg_tables WHERE schemaname = 'kms' LOOP
    EXECUTE format('ALTER TABLE kms.%I ENABLE ROW LEVEL SECURITY', t.tablename);
  END LOOP;
END $$;

REVOKE ALL ON SCHEMA kms FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA kms FROM PUBLIC;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN
    EXECUTE 'REVOKE ALL ON SCHEMA kms FROM anon, authenticated';
    EXECUTE 'REVOKE ALL ON ALL TABLES IN SCHEMA kms FROM anon, authenticated';
  END IF;
END $$;

-- change_history is append-only for everyone but the owner.
CREATE FUNCTION kms.change_history_append_only() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  RAISE EXCEPTION 'change_history is append-only' USING ERRCODE = 'insufficient_privilege';
END $$;
CREATE TRIGGER no_update_delete BEFORE UPDATE OR DELETE ON kms.change_history
  FOR EACH ROW EXECUTE FUNCTION kms.change_history_append_only();
