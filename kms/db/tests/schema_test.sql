-- =============================================================================
-- KMS schema tests. Run after migrations + seed:
--   psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -f tests/schema_test.sql
-- Everything runs inside one transaction and is rolled back.
-- Each check raises an exception on failure; the last line prints PASS.
-- =============================================================================
\set QUIET on
\o /dev/null
BEGIN;
SET search_path = kms, public, extensions;

CREATE FUNCTION pg_temp.expect_error(p_sql text, p_fragment text) RETURNS void
LANGUAGE plpgsql AS $$
BEGIN
  BEGIN
    EXECUTE p_sql;
  EXCEPTION WHEN OTHERS THEN
    IF position(p_fragment IN SQLERRM) = 0 THEN
      RAISE EXCEPTION 'expected error containing "%", got "%" for: %', p_fragment, SQLERRM, p_sql;
    END IF;
    RETURN;
  END;
  RAISE EXCEPTION 'expected an error containing "%" but the statement succeeded: %', p_fragment, p_sql;
END $$;

CREATE FUNCTION pg_temp.ok(p_cond boolean, p_what text) RETURNS void
LANGUAGE plpgsql AS $$
BEGIN
  IF p_cond IS NOT TRUE THEN RAISE EXCEPTION 'FAILED: %', p_what; END IF;
END $$;

-- people for the tests
INSERT INTO kms.people (id, display_name, roles) VALUES
  ('00000000-0000-0000-0000-0000000000c1', 'test curator',  '{curator}'),
  ('00000000-0000-0000-0000-0000000000a1', 'test reviewer', '{reviewer}'),
  ('00000000-0000-0000-0000-0000000000b1', 'test operator', '{operator}'),
  ('00000000-0000-0000-0000-0000000000f1', 'test owner',    '{kb_owner}');

SET LOCAL kms.actor = '00000000-0000-0000-0000-0000000000c1';

-- New content goes in as draft; a separate transaction is simulated by
-- back-dating created_at so later edits count as new versions.
INSERT INTO kms.sections (id, document_id, seq, locator_kind, slide_no, heading, body, language, topic_code, machine_kind)
SELECT '00000000-0000-0000-0000-000000005e01', id, 9001, 'slide', 999, 'test', 'Vacuum start 160', 'id', 'parameter', 'AUTOWRAP'
FROM kms.documents WHERE code = 'AW-DECK-TRAINING';
ALTER TABLE kms.sections DISABLE TRIGGER a_guard;
UPDATE kms.sections SET created_at = now() - interval '1 day' WHERE id = '00000000-0000-0000-0000-000000005e01';
ALTER TABLE kms.sections ENABLE TRIGGER a_guard;

-- 1. Rows cannot be born approved
SELECT pg_temp.expect_error($$
  INSERT INTO kms.glossary_terms (term_id, term_en, status) VALUES ('x', 'test term', 'approved') $$,
  'new rows start as draft or extraction_checked');

-- 2. Draft cannot jump to approved
SELECT pg_temp.expect_error($$
  UPDATE kms.sections SET status = 'approved' WHERE id = '00000000-0000-0000-0000-000000005e01' $$,
  'is not allowed');

-- 3. Curator 1 check; status-only changes keep the version
UPDATE kms.sections SET status = 'extraction_checked' WHERE id = '00000000-0000-0000-0000-000000005e01';
SELECT pg_temp.ok((SELECT version = 1 AND checked_by = '00000000-0000-0000-0000-0000000000c1' FROM kms.sections
                   WHERE id = '00000000-0000-0000-0000-000000005e01'), 'extraction check stamps checker, keeps version 1');

-- 4. A curator cannot approve
SELECT pg_temp.expect_error($$
  UPDATE kms.sections SET status = 'approved' WHERE id = '00000000-0000-0000-0000-000000005e01' $$,
  'only reviewers');

-- 5. A reviewer can
SET LOCAL kms.actor = '00000000-0000-0000-0000-0000000000a1';
UPDATE kms.sections SET status = 'approved' WHERE id = '00000000-0000-0000-0000-000000005e01';
SELECT pg_temp.ok((SELECT status = 'approved' AND approved_by = '00000000-0000-0000-0000-0000000000a1' AND version = 1
                   FROM kms.sections WHERE id = '00000000-0000-0000-0000-000000005e01'), 'reviewer approves');

-- 6. Editing approved content without a fresh approval sends it back, with a new version
SET LOCAL kms.actor = '00000000-0000-0000-0000-0000000000c1';
UPDATE kms.sections SET body = 'Vacuum start 170' WHERE id = '00000000-0000-0000-0000-000000005e01';
SELECT pg_temp.ok((SELECT status = 'extraction_checked' AND version = 2 AND approved_by IS NULL
                   FROM kms.sections WHERE id = '00000000-0000-0000-0000-000000005e01'), 'edit of approved row needs re-approval');

-- 7. Edit + fresh approval in one update (accepting a proposal) stays approved
SET LOCAL kms.actor = '00000000-0000-0000-0000-0000000000a1';
UPDATE kms.sections SET status = 'approved' WHERE id = '00000000-0000-0000-0000-000000005e01';
UPDATE kms.sections SET body = 'Vacuum start 165', approved_at = clock_timestamp()
 WHERE id = '00000000-0000-0000-0000-000000005e01';
SELECT pg_temp.ok((SELECT status = 'approved' AND version = 3 FROM kms.sections
                   WHERE id = '00000000-0000-0000-0000-000000005e01'), 'edit with fresh approval stays approved');

-- 8. Child change (a translation) bumps the parent and needs re-approval
INSERT INTO kms.section_translations (section_id, language, body) VALUES ('00000000-0000-0000-0000-000000005e01', 'en', 'Vacuum start 165');
SELECT pg_temp.ok((SELECT status = 'extraction_checked' AND version = 4 FROM kms.sections
                   WHERE id = '00000000-0000-0000-0000-000000005e01'), 'child change bumps parent version');

-- 9. Recheck source needs a note
SELECT pg_temp.expect_error($$
  UPDATE kms.sections SET status = 'draft' WHERE id = '00000000-0000-0000-0000-000000005e01' $$,
  'needs a status_note');
UPDATE kms.sections SET status = 'draft', status_note = 'Recheck: slide photo shows 160, not 165'
 WHERE id = '00000000-0000-0000-0000-000000005e01';
SELECT pg_temp.ok((SELECT checked_at IS NULL FROM kms.sections WHERE id = '00000000-0000-0000-0000-000000005e01'),
                  'recheck clears the extraction check');

-- 10. Outdated rows are frozen
UPDATE kms.sections SET status = 'outdated' WHERE id = '00000000-0000-0000-0000-000000005e01';
SELECT pg_temp.expect_error($$
  UPDATE kms.sections SET body = 'x' WHERE id = '00000000-0000-0000-0000-000000005e01' $$, 'frozen');

-- 11. History: every version can be rebuilt; history is append-only
SELECT pg_temp.ok(kms.item_at_version('sections', '00000000-0000-0000-0000-000000005e01', 2) ->> 'body' = 'Vacuum start 170',
                  'item_at_version rebuilds v2');
SELECT pg_temp.ok((SELECT count(*) >= 8 FROM kms.change_history
                   WHERE item_table = 'sections' AND item_key = '00000000-0000-0000-0000-000000005e01'), 'history rows written');
SELECT pg_temp.expect_error($$ DELETE FROM kms.change_history $$, 'append-only');

-- 12. Only the KB owner approves assistant rules
UPDATE kms.assistant_rules SET status = 'extraction_checked' WHERE code = 'RULES-FLOOR';
SELECT pg_temp.expect_error($$ UPDATE kms.assistant_rules SET status = 'approved' WHERE code = 'RULES-FLOOR' $$, 'only the KB owner');
SET LOCAL kms.actor = '00000000-0000-0000-0000-0000000000f1';
UPDATE kms.assistant_rules SET status = 'approved' WHERE code = 'RULES-FLOOR';
SELECT pg_temp.expect_error($$ UPDATE kms.assistant_rules SET min_citation_status = 'extraction_checked' WHERE code = 'RULES-FLOOR' $$,
                            'assistant_rules_check');

-- 13. Media convention: key = media/<id>.<ext>, lowercase, no paths
SELECT pg_temp.expect_error($$
  INSERT INTO kms.media (id, media_kind, storage_name, storage_key, file_name, sha256)
  VALUES ('11111111-1111-1111-1111-111111111111', 'image', 'files', 'D:\mill-kb\files\slide.png', 'slide.png', repeat('a', 64)) $$,
  'media_key_convention');
SELECT pg_temp.expect_error($$
  INSERT INTO kms.media (id, media_kind, storage_name, storage_key, file_name, sha256)
  VALUES ('11111111-1111-1111-1111-111111111111', 'image', 'files', 'media/11111111-1111-1111-1111-111111111111.PNG', 'slide.png', repeat('a', 64)) $$,
  'media_key_convention');
SELECT pg_temp.expect_error($$
  INSERT INTO kms.media (id, media_kind, storage_name, storage_key, file_name, sha256)
  VALUES ('11111111-1111-1111-1111-111111111111', 'image', 'files', 'images/autowrap/slide-093.png', 'slide.png', repeat('a', 64)) $$,
  'media_key_convention');
SELECT pg_temp.expect_error($$
  INSERT INTO kms.media (id, media_kind, storage_name, storage_key, file_name, sha256)
  VALUES ('11111111-1111-1111-1111-111111111111', 'image', 'nowhere', 'media/11111111-1111-1111-1111-111111111111.png', 'slide.png', repeat('a', 64)) $$,
  'foreign key');
INSERT INTO kms.media (id, media_kind, storage_name, storage_key, file_name, sha256)
VALUES ('11111111-1111-1111-1111-111111111111', 'image', 'files', 'media/11111111-1111-1111-1111-111111111111.png', 'Slide 93.png', repeat('a', 64));

-- 14. Moving storage = one row; media rows do not change
UPDATE kms.storage_locations SET kind = 'network_share', root = '//millserver/kb/files' WHERE name = 'files';
SELECT pg_temp.ok((SELECT count(*) = 0 FROM kms.media WHERE storage_key LIKE '%millserver%'), 'storage move touches no media row');

-- 15. Codes are upper case
SELECT pg_temp.expect_error($$ INSERT INTO kms.parts (code, machine_kind, name_id, name_en) VALUES ('aw-test', 'AUTOWRAP', 'x', 'x') $$, 'code_check');

-- 16. Scope consistency: a unit must belong to the model given
SELECT pg_temp.expect_error($$
  INSERT INTO kms.recipe_values (setting_id, machine_kind, model_id, machine_id, value_num, confidence, value_source)
  SELECT s.id, 'AUTOWRAP', (SELECT id FROM kms.machine_models WHERE code = 'AW-CHENRONG'),
         (SELECT id FROM kms.machines WHERE code = 'AW-01'), 1, 'tested', 'trial'
  FROM kms.recipe_settings s WHERE s.code = 'AW-SPEED' $$, 'foreign key');

-- 17. Recipe values: never invent, one live row per condition set
SELECT pg_temp.expect_error($$
  INSERT INTO kms.recipe_values (setting_id, machine_kind, confidence, value_source)
  SELECT id, 'AUTOWRAP', 'oem_spec', 'oem_manual' FROM kms.recipe_settings WHERE code = 'AW-SPEED' $$, 'recipe_values_check');
SELECT pg_temp.expect_error($$
  INSERT INTO kms.recipe_values (setting_id, machine_kind, model_id, value_num, confidence, value_source)
  SELECT id, 'AUTOWRAP', (SELECT id FROM kms.machine_models WHERE code = 'AW-OK'), 140, 'tested', 'trial'
  FROM kms.recipe_settings WHERE code = 'AW-TEMP-CROSS' $$, 'recipe_values_conditions_uq');

-- 18. Lookup picks the most specific approved row
SET LOCAL kms.actor = '00000000-0000-0000-0000-0000000000c1';
INSERT INTO kms.recipe_values (id, setting_id, machine_kind, model_id, machine_id, film_id, value_num, confidence, value_source, status)
SELECT '00000000-0000-0000-0000-0000000000e1', s.id, 'AUTOWRAP', m.model_id, m.id, f.id, 139, 'tested', 'trial', 'extraction_checked'
FROM kms.recipe_settings s, kms.machines m, kms.films f
WHERE s.code = 'AW-TEMP-CROSS' AND m.code = 'AW-01' AND f.code = 'EX-FILM-FACIAL-250S';
SELECT pg_temp.ok((SELECT value_num = 137 FROM kms.get_recipe_value('AW-01', 'AW-TEMP-CROSS', NULL, NULL, NULL, 'draft')),
                  'model-level row when no film given');
SELECT pg_temp.ok((SELECT value_num = 139 AND specificity = 26 FROM kms.get_recipe_value('AW-01', 'AW-TEMP-CROSS', NULL,
                     (SELECT id FROM kms.films WHERE code = 'EX-FILM-FACIAL-250S'), NULL, 'draft')),
                  'unit + film row wins when the film matches');
SELECT pg_temp.ok((SELECT count(*) = 0 FROM kms.get_recipe_value('AW-01', 'AW-TEMP-CROSS', NULL, NULL, NULL, 'approved')),
                  'floor (approved only) gets nothing while values are unconfirmed');
SELECT pg_temp.ok((SELECT count(*) = 0 FROM kms.get_recipe_value('AW-02', 'AW-TEMP-CROSS', NULL, NULL, NULL, 'draft')),
                  'OK values never leak to a New OK unit');

-- 19. Breakdown trees start with a safety node
CREATE TEMP TABLE t_tree AS
  SELECT gen_random_uuid() AS id, (SELECT id FROM kms.defect_codes WHERE code = 'AW-JAM-01') AS defect;
UPDATE kms.trees SET status = 'outdated'
 WHERE defect_code_id = (SELECT defect FROM t_tree);
INSERT INTO kms.trees (id, defect_code_id, title_id, title_en) SELECT id, defect, 'v2', 'v2' FROM t_tree;
SELECT pg_temp.expect_error(format($$INSERT INTO kms.tree_nodes (tree_id, node_key, node_type, text_id) VALUES (%L, 'root', 'check', 'x')$$,
                                   (SELECT id FROM t_tree)), 'safety (LOTO)');

-- 20. Interview content needs a second person
INSERT INTO kms.documents (id, code, revision, title, doc_type, language, machine_kind)
VALUES ('00000000-0000-0000-0000-0000000000d1', 'AW-INTERVIEW-TEST', '1', 'Interview', 'interview', 'id', 'AUTOWRAP');
INSERT INTO kms.sections (id, document_id, seq, locator_kind, body, language, machine_kind)
VALUES ('00000000-0000-0000-0000-00000000f001', '00000000-0000-0000-0000-0000000000d1', 1, 'interview_point', 'Tip', 'id', 'AUTOWRAP');
SELECT pg_temp.expect_error($$ UPDATE kms.sections SET status = 'extraction_checked' WHERE id = '00000000-0000-0000-0000-00000000f001' $$,
                            'second person');
UPDATE kms.sections SET status = 'extraction_checked', second_confirmed_by = '00000000-0000-0000-0000-0000000000a1'
 WHERE id = '00000000-0000-0000-0000-00000000f001';

-- 21. Proposals: same evidence never re-proposes; rejection keeps a reason
INSERT INTO kms.proposals (kind, tag, target_table, target_id, summary, evidence_key)
SELECT 'glossary_alias', 'classroom', 'glossary_terms', id, 'Add alias "kipas" for flapping', 'votes:2026-12:kipas'
FROM kms.glossary_terms WHERE term_en = 'Eye mark';
SELECT pg_temp.expect_error($$
  INSERT INTO kms.proposals (kind, tag, target_table, target_id, summary, evidence_key)
  SELECT 'glossary_alias', 'classroom', 'glossary_terms', id, 'again', 'votes:2026-12:kipas'
  FROM kms.glossary_terms WHERE term_en = 'Eye mark' $$, 'proposals_evidence_uq');
SELECT pg_temp.expect_error($$
  UPDATE kms.proposals SET state = 'rejected', decided_by = '00000000-0000-0000-0000-0000000000a1', decided_at = now()
  WHERE evidence_key = 'votes:2026-12:kipas' $$, 'proposals_check');

-- 22. Floor usage records: a citation pins the version it saw
INSERT INTO kms.assist_sessions (id, mode, person_id, machine_id, shift)
SELECT '00000000-0000-0000-0000-00000000aa01', 'floor', '00000000-0000-0000-0000-0000000000b1', id, '2' FROM kms.machines WHERE code = 'AW-01';
INSERT INTO kms.questions (id, session_id, text, language, path)
VALUES ('00000000-0000-0000-0000-00000000aa02', '00000000-0000-0000-0000-00000000aa01', 'Kenapa pack terbuka?', 'id', 'search');
INSERT INTO kms.answers (id, question_id, text, checks_passed) VALUES
  ('00000000-0000-0000-0000-00000000aa03', '00000000-0000-0000-0000-00000000aa02', '...', true);
INSERT INTO kms.answer_citations (answer_id, seq, item_table, item_id, item_version, item_status)
SELECT '00000000-0000-0000-0000-00000000aa03', 1, 'sections', id, version, status FROM kms.sections WHERE slide_no = 100;
SELECT pg_temp.expect_error($$
  INSERT INTO kms.answer_citations (answer_id, seq, item_table, item_id, item_version, item_status)
  VALUES ('00000000-0000-0000-0000-00000000aa03', 2, 'people', gen_random_uuid(), 1, 'approved') $$, 'answer_citations_item_table_check');
SELECT pg_temp.expect_error($$
  INSERT INTO kms.assist_sessions (mode) VALUES ('floor') $$, 'assist_sessions_check');

-- 23. Search index: stale detection
INSERT INTO kms.embedding_models (id, provider, model, dimensions, is_active)
VALUES ('00000000-0000-0000-0000-0000000000ee', 'test', 'test-1024', 1024, true);
INSERT INTO kms.search_chunks (item_table, item_id, item_version, status, machine_kind, language, body, embedding, embedding_model_id, embedded_at)
SELECT 'sections', id, version, status, 'AUTOWRAP', 'id', body, array_fill(0.01::real, ARRAY[1024])::vector, '00000000-0000-0000-0000-0000000000ee', now()
FROM kms.sections WHERE slide_no = 34;
SELECT pg_temp.ok((SELECT count(*) = 0 FROM kms.search_chunks_stale), 'fresh chunk is not stale');
UPDATE kms.sections SET body = body || ' (edited)' WHERE slide_no = 34;
SELECT pg_temp.ok((SELECT reason = 'item_changed' FROM kms.search_chunks_stale), 'edited section shows up as stale');
SELECT pg_temp.ok((SELECT count(*) = 1 FROM kms.search_chunks WHERE tsv @@ to_tsquery('simple', 'dancer')), 'keyword search works');

-- 23b. Mill material numbers: one nomat per numbering system, many per part
INSERT INTO kms.part_numbers (part_id, model_id, nomat)
SELECT p.id, m.id, 'TEST-KNIFE-OK' FROM kms.parts p, kms.machine_models m WHERE p.code = 'AW-CUT-KNIFE' AND m.code = 'AW-OK';
INSERT INTO kms.part_numbers (part_id, model_id, nomat)
SELECT p.id, m.id, 'TEST-KNIFE-NEWOK' FROM kms.parts p, kms.machine_models m WHERE p.code = 'AW-CUT-KNIFE' AND m.code = 'AW-NEWOK';
SELECT pg_temp.expect_error($$
  INSERT INTO kms.part_numbers (part_id, nomat) SELECT id, 'test-knife-ok' FROM kms.parts WHERE code = 'AW-DANCER' $$, 'part_numbers_uq');
SELECT pg_temp.ok((SELECT p.code = 'AW-CUT-KNIFE' FROM kms.part_numbers n JOIN kms.parts p ON p.id = n.part_id
                   WHERE upper(n.nomat) = 'TEST-KNIFE-NEWOK'), 'nomat finds the part');

-- 24. Row level security is on everywhere
SELECT pg_temp.ok((SELECT bool_and(relrowsecurity) FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
                   WHERE n.nspname = 'kms' AND c.relkind = 'r'), 'RLS enabled on every kms table');

ROLLBACK;
\o
\echo PASS: all KMS schema checks
