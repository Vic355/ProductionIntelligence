# KMS database schema

The database for the operator AI helper's Knowledge Management System (workstream 1 of the architecture doc, *Operator AI: Knowledge Management System and Assistant Architecture*, Draft 3, section 4.3). PostgreSQL 17 + pgvector, written for Supabase (Singapore) and also runs on plain PostgreSQL, so moving to a mill server stays a dump and restore.

Schema only: no services yet. The KMS API (workstream 3) will be the only thing that reads and writes it.

## Files

| Path | What it is |
|---|---|
| `migrations/0001_foundation.sql` | Extensions, `kms` schema, enums, people, storage locations, change history, the triggers that version, guard and log rows |
| `migrations/0002_core_knowledge.sql` | Machines, products and films, media, documents, sections, parts, glossary, procedures, recipe table, conflicts |
| `migrations/0003_stage2_teacher.sql` | Defect codes, troubleshooting trees, lessons, quizzes |
| `migrations/0004_usage_and_floor.sql` | Sessions, questions, answers and citations, quiz attempts, outcomes, feedback, setting observations, escalations, proposals |
| `migrations/0005_assistant_and_search.sql` | Assistant rules, gateway log, test set and runs, embedding models, search index |
| `migrations/0006_access.sql` | Row level security on every table, append-only history |
| `seed/0100_autowrap_seed.sql` | Autowrap starting data from the training deck (see below) |
| `tests/schema_test.sql` | 24 checks of the rules below; runs in a transaction and rolls back |
| `apply.sh`, `test.sh` | Apply migrations (and seed); build + seed + test an empty database |

## Run it

```bash
docker run -d --name kmsdb -e POSTGRES_PASSWORD=pw -p 5432:5432 pgvector/pgvector:pg17
DATABASE_URL=postgres://postgres:pw@localhost/postgres ./test.sh
```

On Supabase: `DATABASE_URL=<the project's direct connection string> ./apply.sh --seed`. Everything lives in the `kms` schema, which is not exposed through the Supabase REST API, and RLS blocks the `anon` and `authenticated` roles anyway.

## How the pieces fit

```mermaid
erDiagram
  machine_kinds ||--o{ machine_models : has
  machine_models ||--o{ machines : "units"
  machine_kinds ||--o{ parts : has
  parts ||--o{ part_models : "present on model"
  documents ||--o{ sections : "slide / page"
  sections }o--o{ parts : section_parts
  sections }o--o{ media : section_media
  parts }o--o{ media : part_media
  media ||--o{ media_hotspots : "3D / image"
  media }o--|| storage_locations : "storage_name"
  glossary_terms ||--o{ glossary_aliases : slang
  procedures ||--o{ procedure_steps : steps
  recipe_settings ||--o{ recipe_values : "per scope + conditions"
  defect_codes ||--o{ trees : "one live per model"
  trees ||--o{ tree_nodes : "yes / no / next"
  assist_sessions ||--o{ questions : asks
  questions ||--o{ answers : gets
  answers ||--o{ answer_citations : "item @ version"
  outcomes }o--|| defect_codes : "repair log"
  proposals ||--o{ proposal_evidence : evidence
```

Every table links by UUID. Part and machine IDs are the backbone: sections, media, hotspots, tree nodes, defects, recipe values, outcomes and observations all point at `parts.id` and `machines.id` / `machine_models.id`.

## Conventions

### IDs

- **Links are UUIDs.** People and screens use the readable **code**: `AW-01` (unit), `AW-OK` (model), `AW-DANCER` (part), `AW-SEAL-01` (defect), `AW-TEMP-CROSS` (setting), `AW-PROC-FILM-CHANGE` (procedure). A code can be renamed without breaking any link.
- Codes are upper case letters and digits in dash-separated groups (`kms.code` domain). They double as 3D mesh names in the glTF files.
- **Mill material numbers (nomat)** live in `part_numbers`, never in place of the UUID: one part can have several (per model, per supplier, old and new), and assemblies may have none. Look a part up by nomat, link it by UUID.

### Scope

Sections, procedures, recipe values, documents and defect codes say what they apply to with three columns:

| Column | Meaning |
|---|---|
| `machine_kind` | Required, e.g. `AUTOWRAP` |
| `model_id` | NULL = every model of that kind |
| `machine_id` | NULL = every unit of that model |

Composite foreign keys stop a unit being paired with the wrong model.

### Status, versions and approval (content tables)

Content tables get the same columns from `kms.make_content_table()`: `status`, `version`, `owner_id`, `status_note`, `created_*`, `updated_*`, `checked_*`, `approved_*`.

```
draft ──Curator 1──▶ extraction_checked ──Curator 2──▶ approved ──▶ outdated
  ▲                         │                             │
  └──── Recheck source (status_note required) ◀───────────┘
```

Rules enforced by triggers, not by the API:

- New rows start as `draft` or `extraction_checked`. Nothing is born approved, and `draft` cannot jump to `approved`.
- Only people with the `reviewer` or `kb_owner` role approve. Only the `kb_owner` approves assistant rules.
- A content edit makes a new **version**. Editing an approved row drops it back to `extraction_checked` unless the same update re-approves it (that is how accepting a proposal works).
- Status-only changes keep the version, so a citation "section X @ v3" stays valid through approval.
- Changing a **child row** (procedure step, tree node, translation, alias, part label, hotspot) counts as an edit of its parent: new version, re-approval needed.
- Edits made in the same transaction that created a row still belong to version 1 (a section and its translations are saved together).
- `outdated` rows are frozen. Old citations still resolve through the history.
- Interview sections need a second person (`second_confirmed_by`) before they leave draft.
- Sections flagged `contains_secret` (like the HMI passwords on deck slides 79 and 86) must never be embedded or sent to a model; the API enforces this when it builds the search index.

The API says who is acting once per transaction:

```sql
BEGIN;
SET LOCAL kms.actor = '<people.id>';
SET LOCAL kms.change_note = 'Curator 2: confirmed with engineering';   -- optional
UPDATE kms.sections SET status = 'approved' WHERE id = '...';
COMMIT;
```

### Change history

`change_history` gets a row for every insert, edit, status change and delete of a tracked table: item, version, from and to status, the whole row before and after, who, when, note. It is append-only. `kms.item_at_version('sections', id, 3)` rebuilds any version, which is how a screen shows exactly what an old answer cited.

### Media and files (agreed convention, doc 4.5)

- **The media ID is the only handle** anything outside the KMS API sees (`GET /media/{id}`).
- A media row stores `storage_name` + `storage_key`. The key is `media/<id>.<ext>`, lower case, forward slashes only. A check constraint rejects anything else (drive letters, backslashes, folders, upper case).
- `file_name` keeps the readable name for people. `sha256` is the fingerprint checked after every move.
- `storage_locations` is the only table allowed an absolute path or URL. Moving files to a mill server, object store or video server changes one row there. Storage kind `database` keeps the bytes in `media_blobs` under the same media ID.
- Original decks and manuals are media rows of kind `document`: the record goes online, the bytes stay in the local `files/` folder.

### Recipe table

- One row per setting + scope + conditions (product, film, speed band; NULL = any). One live row per exact set of conditions.
- Every value has a **confidence** (`oem_spec`, `observed_good`, `tested`, `unknown`) and a **source** (`oem_manual`, `training_deck`, `hmi_photo`, `engineer`, `floor_observation`, `trial`).
- A row without a value must say `unknown`: ranges are never invented.
- `kms.get_recipe_value('AW-01', 'AW-TEMP-CROSS', product, film, speed, 'approved')` returns the most specific matching row: unit, then film, then product, then model, then speed band. The floor passes `'approved'`; the classroom can pass `'extraction_checked'`.

### Records vs content

Usage tables (sessions, questions, answers, outcomes, feedback, observations, escalations, quiz attempts, gateway log, test runs) are records: no status or versions. Anything that points at knowledge stores `item_table` + `item_id` + `item_version`, so it stays meaningful after the knowledge changes. `kms.citable_tables()` lists which tables can be cited.

### Proposals

Written by the floor feedback collector or by people, never applied automatically. `evidence_key` is a stable hash of the evidence set, and a unique index stops the same evidence proposing the same change twice, including after a rejection (which must carry a reason).

### Search

`search_chunks` is a derived index the KMS API keeps: text, a keyword vector (`simple` config, good for codes and mixed Bahasa/English), a trigram index for fuzzy names, and a `vector(1024)` embedding with the model that made it. `search_chunks_stale` lists what needs re-embedding (item edited, status changed, model switched). The dimension 1024 is a placeholder for workstream 4's model choice; a model of another size means one migration of that column.

## Mapping to the doc's table list (4.3)

All tables in 4.3 exist with the same names, except `sessions`, which is `assist_sessions` (clearer next to Supabase's own auth sessions).

Added because the rules in the doc need them:

| Added | Why |
|---|---|
| `people` | Owner, checker, approver, operator on every row; roles enforce who approves |
| `machine_kinds`, `machine_models`, `lines` | Machines table split into kind → model → unit, so knowledge can apply to a whole model |
| `products`, `films` | Conditions for recipe values, sessions and observations |
| `topics`, `process_steps` | Section labels and the nine-step wrapping flow parts belong to |
| `part_models`, `part_media`, `part_numbers` | Which models have a part (the deck shows some parts only on some models); part photos per model; mill material numbers (nomat) |
| `section_translations`, `section_parts`, `section_media` | Draft English, part labels and pictures per section |
| `media_blobs`, `media_segments`, `media_hotspots` | Bytes-in-database option, video time ranges, image and 3D hotspots |
| `recipe_settings`, `recipe_setting_labels` | The list of settings and what each model's HMI calls them |
| `defect_parts`, `lesson_items` | Many-to-many links |
| `answer_citations` | Cited rows and recipe values, each pinned to a version |
| `test_results`, `embedding_models`, `search_chunks` | Per-question test results; search index with its model |

## What the seed contains

From the autowrap training deck (*Autowrapping Process Facial Tissue Converting*, 114 slides) and the stage 1 demo data:

| Real (from the sources) | Example placeholders (`is_example`) |
|---|---|
| 3 models: OK (maker from the slide 33 nameplate), New OK, Chenrong | 3 units AW-01 to AW-03, one per model |
| 22 deck parts + 6 sub-parts named in the troubleshooting slides, ID/EN/ZH names, which models have them | One line, one product, one film |
| 44 sections (equipment, procedures, HMI, troubleshooting) with the Bahasa text as extracted and draft English | 4 people (KB owner, curator, reviewer, trainer) |
| 12 glossary terms with 18 aliases | |
| 5 procedures (start-up, shut-down, film change, camdisc timing, vacuum setting) | |
| 14 settings named as on the OK HMI, and their readings from the two HMI photos (slides 42, 46) | |
| 10 defect codes and 3 troubleshooting trees | |
| Fingerprints of the deck and of the two HMI photos | |

Labelled honestly:

- English is an AI draft (`source = 'ai_draft'`), Chinese names are machine-drafted (`zh_machine_drafted`).
- HMI readings are `confidence = 'unknown'`, `source = 'hmi_photo'`, status draft: a photo of a running machine is neither an OEM spec nor a confirmed good run. So `get_recipe_value(..., 'approved')` returns nothing yet, which is what the floor should see.
- New OK and Chenrong side seal temperatures are rows with no value and `unknown`, rather than guesses.
- A few rows are checked or approved to show the workflow; everything else is draft.
- The deck's HMI passwords (slides 79 and 86) are not in the seed.

## Open questions

1. **Mill nomat list** for the autowrap parts, to fill `part_numbers`.
2. **Real autowrap units**: which units exist, their model, and what is written on each (the HMI photos show a unit marked "B").
3. **Embedding model**: fixes the vector size (1024 assumed).
4. **Deck revision**: the deck has no revision number; it is stored as `r1`.
