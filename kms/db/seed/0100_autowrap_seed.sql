-- =============================================================================
-- KMS seed: autowrap unit (stage 1 starting point)
-- Source: "Autowrapping Process Facial Tissue Converting" training deck (Bahasa),
-- the operator-ai-stages demo data (English drafts, part list, Chinese names),
-- and two HMI photos inside the deck (slides 42 and 46).
--
-- What is real and what is a placeholder:
--   REAL    machine models, 22 deck parts (+6 sub-parts named in troubleshooting),
--           section text, procedures, defect causes and fixes, HMI labels and
--           readings, fingerprints of the deck and the two photos.
--   EXAMPLE people, units AW-01..AW-03, the line, the product and the film
--           (is_example = true). Replace with the mill's real list.
--   DRAFT   English text is an AI draft; Chinese names are machine-drafted
--           (zh_machine_drafted = true). Recipe values read off the HMI photos
--           are confidence 'unknown' until an engineer confirms them.
--   LEFT OUT the HMI passwords on slides 79 and 86.
--
-- UUIDs are fixed (uuid5 of the code) so the seed is repeatable and other
-- scripts can refer to them.
-- =============================================================================
SET search_path = kms, public, extensions;
BEGIN;

-- People (placeholders; real logins come from Supabase Auth)
INSERT INTO kms.people (id, display_name, roles) VALUES ('90acfd6c-70ac-574d-8cc9-bd685ec88efe', 'KB owner', ARRAY['kb_owner','reviewer','admin']::kms.person_role[]);
INSERT INTO kms.people (id, display_name, roles) VALUES ('f654d2be-a187-5fc7-88dc-ceeb374d2fe4', 'Curator 1 (example)', ARRAY['curator']::kms.person_role[]);
INSERT INTO kms.people (id, display_name, roles) VALUES ('2616d07b-b58e-5b4a-85ee-7ef75e366e2e', 'Reviewer, engineering (example)', ARRAY['reviewer','engineer']::kms.person_role[]);
INSERT INTO kms.people (id, display_name, roles) VALUES ('caa76728-e769-5813-89ef-f20aed85e3ae', 'Trainer (example)', ARRAY['trainer']::kms.person_role[]);
SET LOCAL kms.actor = 'f654d2be-a187-5fc7-88dc-ceeb374d2fe4';
SET LOCAL kms.change_note = 'seed: autowrap starting point';

-- Storage: the only place a real folder path lives. Each PC may override the root in its config.
INSERT INTO kms.storage_locations (name, kind, root, description) VALUES
  ('files', 'local_folder', 'D:/mill-kb/files', 'Local files folder on the PC that holds the originals (backed up to external drive)'),
  ('db',    'database',     NULL,               'Bytes stored in kms.media_blobs (option for later)');

-- Machine kinds, in the order of the converting flow (deck slide 7)
INSERT INTO kms.machine_kinds (code, name_id, name_en, name_zh, process_order) VALUES
  ('UNWIND', 'Unwind', 'Unwind', NULL, 1),
  ('FOLDER', 'Folding', 'Folding unit', NULL, 2),
  ('ACCUMULATOR', 'Accumulator', 'Accumulator', NULL, 3),
  ('LOGSAW', 'Logsaw', 'Log saw', NULL, 4),
  ('BANDSAW', 'Band saw', 'Band saw', NULL, 5),
  ('AUTOWRAP', 'Autowrapping', 'Autowrap', '自动包装机', 6),
  ('CARTONIZER', 'Cartonizer / bale', 'Cartonizer / bale', NULL, 7);

-- Autowrap models named in the deck. Maker of "OK" from the nameplate in the slide 33 photo.
INSERT INTO kms.machine_models (id, code, machine_kind, name, maker, notes) VALUES
  ('b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'AW-OK', 'AUTOWRAP', 'OK', 'Jiangxi OK Science and Technology Co., Ltd.', 'HMI in English with a Chinese switch; camdisc and manual handroll'),
  ('9ac5a4b7-912a-5e7e-92e0-556a6d84c393', 'AW-NEWOK', 'AUTOWRAP', 'New OK', NULL, 'Key power switch, HMI with Correct Distance, Set/Detect Length; cutter knife has four edges'),
  ('63c9a366-b4d4-5c69-a0be-caa317e1c320', 'AW-CHENRONG', 'AUTOWRAP', 'Chenrong', 'Chenrong', 'Parameter dial pad; speed tuner; pneumatic print adjust');

INSERT INTO kms.lines (id, code, name, area, is_example, notes) VALUES
  ('c3c0d8e3-b4c1-5299-92cf-23c70e37916c', 'LINE-OK-01', 'OK tissue folding line', 'Facial converting', true, 'Placeholder until the mill line list is confirmed');

-- EXAMPLE units: replace with the real list (code, model, label on the machine)
INSERT INTO kms.machines (id, code, machine_kind, model_id, line_id, name, floor_label, is_example, notes) VALUES
  ('a002af4b-f9c4-5f0a-af7f-838b52254368', 'AW-01', 'AUTOWRAP', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'c3c0d8e3-b4c1-5299-92cf-23c70e37916c', 'Autowrap #1', 'B', true, 'HMI photos on deck slides 42 and 46 show a unit marked "B"'),
  ('d764629d-51bc-5316-9a60-b90287c14a3e', 'AW-02', 'AUTOWRAP', '9ac5a4b7-912a-5e7e-92e0-556a6d84c393', 'c3c0d8e3-b4c1-5299-92cf-23c70e37916c', 'Autowrap #2', NULL, true, NULL),
  ('f67f46e8-1a52-5ce9-8d82-35f4bc08a572', 'AW-03', 'AUTOWRAP', '63c9a366-b4d4-5c69-a0be-caa317e1c320', 'c3c0d8e3-b4c1-5299-92cf-23c70e37916c', 'Autowrap #3', NULL, true, NULL);

-- EXAMPLE product and film (the deck does not name SKUs)
INSERT INTO kms.products (id, code, brand, name, sheets, ply, is_example) VALUES
  ('654039e2-31d3-5799-8230-82a47dbb0f17', 'EX-FACIAL-250S-2P', 'Example brand', 'Facial tissue 250 sheets 2 ply (example)', 250, 2, true);
INSERT INTO kms.films (id, code, brand, product_id, material, has_eye_mark, is_example) VALUES
  ('78f12abd-56ae-53da-bb6c-8985951665ae', 'EX-FILM-FACIAL-250S', 'Example brand', '654039e2-31d3-5799-8230-82a47dbb0f17', 'printed film', true, true);

INSERT INTO kms.topics (code, name_id, name_en) VALUES
  ('basic_theory', 'Teori dasar', 'Basic theory'),
  ('equipment', 'Peralatan', 'Equipment'),
  ('parameter', 'Parameter & kontrol', 'Parameters and control'),
  ('procedure', 'Prosedur', 'Procedure'),
  ('troubleshooting', 'Troubleshooting', 'Troubleshooting'),
  ('safety', 'Keselamatan', 'Safety'),
  ('quality', 'Kualitas', 'Quality');

-- Wrapping process steps (operator-ai-stages)
INSERT INTO kms.process_steps (id, machine_kind, step_no, name_id, name_en, description_id, description_en) VALUES
  ('f980d681-f4ee-5545-9532-d1ebfcd70625', 'AUTOWRAP', 1, 'Infeed & pengatur jarak', 'Infeed & meter', 'Pack hasil potong datang dari logsaw. Sensor conveyor mengatur jarak agar tidak menumpuk, flapping merapikan pack yang kurang rapi.', 'Cut packs arrive from the logsaw. The sensor conveyor spaces them so they don''t pile up, and the flapper squares untidy packs.'),
  ('9f68086d-7718-54f1-9167-34ef37b389ca', 'AUTOWRAP', 2, 'Conveyor press', 'Conveyor press', 'Belt atas menekan pack sesuai tinggi jumlah sheet, lalu mentransfernya.', 'The top belt presses the pack to the right height for its sheet count, then transfers it.'),
  ('f186aefb-bcd1-57de-bfb0-96232b5571a2', 'AUTOWRAP', 3, 'Finger transfer', 'Finger transfer', 'Finger membawa satu pack ke lift. Sensor length mengontrol panjang produk.', 'Fingers carry one pack at a time to the lift. The length sensor checks product length.'),
  ('bf262aaf-339d-5df4-9edc-c7232fe29e5d', 'AUTOWRAP', 4, 'Lift ke elevator', 'Lift to elevator', 'Lift menaikkan pack ke level pembungkusan, elevator atas menekan agar padat.', 'The lift raises the pack to wrapping level and the elevator top presses it compact.'),
  ('878f7054-8b04-52c9-8130-2fa80a1af967', 'AUTOWRAP', 5, 'Jalur plastik', 'Film feed', 'Plastik dari roll melewati dancer (tension) dan press roll (tarikan stabil). Knife perforasi membuat garis sobek, sensor eye mark membaca print, vacuum menurunkan dan menahan plastik.', 'Film runs from the roll over the dancer (tension) and press roll (steady pull). The perforation knife makes the tear line, the eye-mark sensor registers the print, and vacuum drops and holds the film.'),
  ('46ca446f-8c1f-546a-97e7-0bddc086b92d', 'AUTOWRAP', 6, 'Pusher membungkus', 'Pusher wraps', 'Pusher mendorong pack ke plastik, membentuk kemasan awal. Sisi masih terbuka.', 'The pusher drives the pack into the flat film, giving it its first shape. The sides are still open.'),
  ('95e55ada-3bfd-5032-b722-a265127a29a1', 'AUTOWRAP', 7, 'Pemotong & seal tengah', 'Sealing cutter', 'Cutting knife memotong plastik di eye mark, cross heater membuat seal tengah, torsion killer melipat plastik bawah.', 'The cutting knife cuts the film at the eye mark, the cross heater makes the middle seal, and the torsion killer folds the bottom film.'),
  ('bf3a0cfe-f22f-5d5b-9a55-444399ada8eb', 'AUTOWRAP', 8, 'Lipat sisi', 'Fold the sides', 'Conveyor mid send mengatur posisi pack. Thumbfold dan forming lipat melipat sisi kiri dan kanan.', 'The mid-send conveyor times the pack. Thumbfold and forming lipat fold the left and right flaps.'),
  ('95220366-942e-579a-aba9-1ab086b62e77', 'AUTOWRAP', 9, 'Seal samping & bentuk', 'Side seal & shape', 'Belt heater kiri-kanan merekatkan lipatan, shaping press merapikan bentuk pack sebelum keluar.', 'Heated left and right sealer belts melt the flaps together and the shaping press squares the pack before discharge.');

-- The original deck: only its record goes online, the file stays in files/.
INSERT INTO kms.media (id, media_kind, storage_name, storage_key, file_name, mime_type, byte_size, sha256, caption_en, status) VALUES
  ('effe54b9-1488-5d59-8be6-4cd964c8ed4a', 'document', 'files', 'media/effe54b9-1488-5d59-8be6-4cd964c8ed4a.pptx', 'Autowrapping Process Facial Tissue Converting.pptx',
   'application/vnd.openxmlformats-officedocument.presentationml.presentation', 54865742,
   'fe7f413e61bddc021eab23a88393719a65a2e55e9356e3a01a00ccb09d776393', 'Autowrap training deck (original)', 'extraction_checked');

INSERT INTO kms.documents (id, code, revision, title, doc_type, language, publisher, machine_kind, file_media_id, notes, status) VALUES
  ('bb5a235e-fea4-5705-bf3f-6a6d0d584267', 'AW-DECK-TRAINING', 'r1', 'Tissue Facial Converting: Autowrapping Process (APP Technical Sertification)', 'deck', 'id',
   'Mill training', 'AUTOWRAP', 'effe54b9-1488-5d59-8be6-4cd964c8ed4a', 'Revision label r1 = the copy received Nov 2026; the deck carries no revision number. 114 slides.', 'extraction_checked');

UPDATE kms.media SET source_document_id = 'bb5a235e-fea4-5705-bf3f-6a6d0d584267' WHERE id = 'effe54b9-1488-5d59-8be6-4cd964c8ed4a';

-- Two HMI photos embedded in the deck (fingerprints of the embedded JPEGs)
INSERT INTO kms.media (id, media_kind, storage_name, storage_key, file_name, mime_type, byte_size, sha256, width_px, height_px,
                       caption_id, caption_en, source_document_id, source_slide) VALUES
  ('10ac7fb3-2e1f-542c-8265-2e147eeea3c7', 'image', 'files', 'media/10ac7fb3-2e1f-542c-8265-2e147eeea3c7.jpg', 'deck slide 042 - HMI Normal screen (OK).jpg', 'image/jpeg', 138331,
   'a9874bc32ae02c72128bac73a7b48b25150b80d814ac91dfb4814a25aa011f3f', 1600, 1200,
   'Layar HMI Normal autowrap OK: speed, length, suhu heater Side/Top1/Top2',
   'OK autowrap HMI, Normal screen: speed 53 P/min, length 350 mm, heaters Side 137 / Top1 142 / Top2 150 degC set',
   'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 42),
  ('b27c50ca-2e86-5624-b362-1322963c244d', 'image', 'files', 'media/b27c50ca-2e86-5624-b362-1322963c244d.jpg', 'deck slide 046 - HMI User screen (OK).jpg', 'image/jpeg', 111807,
   'e383d68a8874fc3b5581de9231104fa94ec24e3f7cc6d81627d59d6e1d69a335', 1600, 1200,
   'Layar HMI User autowrap OK: vacuum, more pack, jog, mid send',
   'OK autowrap HMI, User screen: Vaccuum 160, VacuumStop 300, MorePackStart 65, MorePackStop 165, CutJogFreq 120, FilmJogFreq 360, MidSendRatio 620, MidSendStart 18, MidSendStop 80',
   'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 46);

-- Parts: the 22 deck parts (slides 18-38) plus 6 sub-parts named in the troubleshooting slides
INSERT INTO kms.parts (id, code, machine_kind, parent_part_id, deck_no, process_step_id, name_id, name_en, name_zh, description_id, description_en, status) VALUES
  ('5723c6dc-2268-5c5e-bbde-26201442c5f7', 'AW-SENSOR-CONV', 'AUTOWRAP', NULL, 1, 'f980d681-f4ee-5545-9532-d1ebfcd70625', 'Sensor conveyor', 'Sensor conveyor', '感应输送带', 'Sensor pada conveyor transfer dari accumulator menuju autowrapping, mengatur jumlah pack agar tidak menumpuk.', 'Sensor on the transfer conveyor from the accumulator. Meters packs so they don''t pile up during wrapping.', 'extraction_checked'),
  ('8627b49d-1d49-5759-9d82-e0dc3594f1b1', 'AW-FLAPPER', 'AUTOWRAP', NULL, 2, 'f980d681-f4ee-5545-9532-d1ebfcd70625', 'Flapping / beat enable', 'Flapping / beat', '拍齐装置', 'Meratakan pack tissue yang kurang rapi sebelum dikemas.', 'Squares untidy packs before they are wrapped.', 'extraction_checked'),
  ('2c96dde0-989c-5a8a-92f4-0b74433d4e0f', 'AW-CONV-PRESS', 'AUTOWRAP', NULL, 3, '9f68086d-7718-54f1-9167-34ef37b389ca', 'Conveyor press', 'Conveyor press', '压紧输送带', 'Bagian untuk transfer pack yang sudah terbentuk. Ketinggian disesuaikan dengan jumlah sheet.', 'Top belt that presses the formed pack and transfers it. Height is set to the sheet count.', 'extraction_checked'),
  ('913fc03f-7b70-5089-921f-24df0dca71b6', 'AW-FINGER', 'AUTOWRAP', NULL, 4, 'f186aefb-bcd1-57de-bfb0-96232b5571a2', 'Conveyor finger transfer', 'Finger transfer conveyor', '拨指输送', 'Penghantar tissue untuk dikemas.', 'Carries each pack to be wrapped.', 'extraction_checked'),
  ('9458e386-fd6e-52f2-ba90-72fbf0918a63', 'AW-SENSOR-LEN', 'AUTOWRAP', NULL, 5, 'f186aefb-bcd1-57de-bfb0-96232b5571a2', 'Sensor length', 'Length sensor', '长度传感器', 'Mengontrol length produk.', 'Checks the product length.', 'extraction_checked'),
  ('8c81e8f2-7c94-5d78-9108-b5b216d796f9', 'AW-ELEVATOR', 'AUTOWRAP', NULL, 6, 'bf262aaf-339d-5df4-9edc-c7232fe29e5d', 'Elevator', 'Elevator', '升降台', 'Lift tissue saat pack akan dikemas.', 'Lifts the pack when it is about to be wrapped.', 'extraction_checked'),
  ('67ca0415-72d8-51ed-8d5b-d544595f5743', 'AW-PUSHER', 'AUTOWRAP', NULL, 7, '46ca446f-8c1f-546a-97e7-0bddc086b92d', 'Pusher', 'Pusher', '推包器', 'Mendorong setiap pack tissue yang akan dikemas.', 'Pushes each pack into the film.', 'extraction_checked'),
  ('bcf9346e-137c-5ce9-b0c9-b9d816f75444', 'AW-PERF-KNIFE', 'AUTOWRAP', NULL, 8, '878f7054-8b04-52c9-8130-2fa80a1af967', 'Knife perforasi', 'Perforation knife', '易撕线刀', 'Pisau gerigi untuk membuat lubang sejajar untuk membuka kemasan.', 'Serrated knife that makes the tear line used to open the pack.', 'extraction_checked'),
  ('eb185220-4607-502d-bd24-55d0713de746', 'AW-CUT-KNIFE', 'AUTOWRAP', NULL, 9, '95e55ada-3bfd-5032-b722-a265127a29a1', 'Cutting knife', 'Cutting knife', '切膜刀', 'Memotong plastik sesuai length produk.', 'Cuts the film to the product length.', 'extraction_checked'),
  ('995879b0-5b84-5282-ac04-549923e83d7f', 'AW-PRESS-ROLL', 'AUTOWRAP', NULL, 10, '878f7054-8b04-52c9-8130-2fa80a1af967', 'Press roll', 'Press roll', '压膜辊', 'Memberi tekanan untuk kestabilan tarikan plastik.', 'Presses the film for a steady pull.', 'extraction_checked'),
  ('f0a09f99-03b4-546a-8e2b-341e4ce967a5', 'AW-MID-SEND', 'AUTOWRAP', NULL, 11, 'bf3a0cfe-f22f-5d5b-9a55-444399ada8eb', 'Conveyor mid send', 'Mid-send conveyor', '中间输送带', 'Sebagai timer untuk mengatur posisi pack setelah ditransfer pusher.', 'Acts as a timer that positions the pack after the pusher.', 'extraction_checked'),
  ('36822fe2-4ce9-5a73-86fe-6b5e584182e1', 'AW-TORSION', 'AUTOWRAP', NULL, 12, '95e55ada-3bfd-5032-b722-a265127a29a1', 'Torsion killer', 'Torsion killer', '底部折膜器', 'Melipat plastik bagian bawah produk.', 'Folds the bottom film of the pack.', 'extraction_checked'),
  ('42543b84-b5d4-5053-bccc-7cbca8180994', 'AW-CROSS-HEATER', 'AUTOWRAP', NULL, 13, '95e55ada-3bfd-5032-b722-a265127a29a1', 'Cross heater', 'Cross heater', '横封加热器', 'Seal (perekat) lapisan tengah kemasan dengan sistem pemanas.', 'Heated seal for the middle layer of the pack.', 'extraction_checked'),
  ('aedb7e1f-4d4f-56c2-a598-6ca7dce1b016', 'AW-THUMBFOLD', 'AUTOWRAP', NULL, 14, 'bf3a0cfe-f22f-5d5b-9a55-444399ada8eb', 'Thumbfold', 'Thumbfold', '折角器', 'Melipat label/plastik kemasan pada kedua sisi.', 'Folds the film on both sides.', 'extraction_checked'),
  ('2af8ebfb-951b-5719-bd75-700e0b434b64', 'AW-FORMING', 'AUTOWRAP', NULL, 15, 'bf3a0cfe-f22f-5d5b-9a55-444399ada8eb', 'Forming lipat', 'Forming (lipat)', '侧折成型板', 'Melipat plastik samping kiri-kanan membentuk kemasan sesuai tinggi produk.', 'Folds the left and right side film to the product height.', 'extraction_checked'),
  ('bbed532f-5140-547d-bd6f-c7a561b9bf7e', 'AW-SHAPING', 'AUTOWRAP', NULL, 16, '95220366-942e-579a-aba9-1ab086b62e77', 'Shaping press', 'Shaping press', '整形压板', 'Transfer pack yang sudah terbentuk.', 'Shapes and transfers the finished pack.', 'extraction_checked'),
  ('b53ce97a-096b-54b6-90bc-1b17a884952f', 'AW-SIDE-HEATER', 'AUTOWRAP', NULL, 17, '95220366-942e-579a-aba9-1ab086b62e77', 'Side heater', 'Side heater', '侧封加热器', 'Merekatkan bagian sisi kiri dan kanan pack.', 'Seals the left and right sides of the pack.', 'extraction_checked'),
  ('f912d1e9-234c-5129-925d-da2b0822443d', 'AW-DANCER', 'AUTOWRAP', NULL, 18, '878f7054-8b04-52c9-8130-2fa80a1af967', 'Dancer roll', 'Dancer roll', '张力浮动辊', 'Pengatur tension plastik; bergerak naik dan turun.', 'Controls film tension; moves up and down.', 'extraction_checked'),
  ('5d8fb2dd-0752-5333-98a6-ee84daf97717', 'AW-VACUUM', 'AUTOWRAP', NULL, 19, '878f7054-8b04-52c9-8130-2fa80a1af967', 'Control vacuum', 'Vacuum control', '真空控制', 'Kontrol manual tekanan atau hisapan vacuum plastik.', 'Manual control of the film vacuum pressure.', 'extraction_checked'),
  ('a133ee06-99b1-5001-8acd-d95c5fa7a9f3', 'AW-BODY-FILM', 'AUTOWRAP', NULL, 20, '878f7054-8b04-52c9-8130-2fa80a1af967', 'Body film', 'Body film', '膜体调节辊', 'Menyesuaikan posisi printing produk.', 'Adjusts the print position on the pack.', 'extraction_checked'),
  ('7ce01e32-4f12-5671-b176-d911da017510', 'AW-HANDROLL', 'AUTOWRAP', NULL, 21, NULL, 'Handroll manual', 'Manual handroll', '手轮', 'Menggerakkan camdisc secara manual.', 'Turns the camdisc by hand (machine off).', 'extraction_checked'),
  ('6f96a728-4159-5500-908c-ff3c51702632', 'AW-CAMDISC', 'AUTOWRAP', NULL, 22, NULL, 'Camdisc', 'Camdisc', '凸轮盘', 'Penggerak beberapa bagian: elevator, pusher, thumbfold, finger press, dll.', 'Drives several parts in time: elevator, pusher, thumbfold, finger press and more.', 'extraction_checked'),
  ('07392472-447e-5ead-857f-453071176c0a', 'AW-SEAL-BELT-ROLLER', 'AUTOWRAP', 'b53ce97a-096b-54b6-90bc-1b17a884952f', NULL, '95220366-942e-579a-aba9-1ab086b62e77', 'Roller sealing belt', 'Sealing belt roller (bearing)', '封口皮带辊', 'Roller sealing belt; bearing pecah membuat roller macet dan seal samping terbuka.', 'Roller of the side sealing belt; a broken bearing jams it and the side seal opens.', 'draft'),
  ('b26f0ce7-9e7d-574d-a524-2e1b338c39a7', 'AW-FIXED-KNIFE', 'AUTOWRAP', 'eb185220-4607-502d-bd24-55d0713de746', NULL, '95e55ada-3bfd-5032-b722-a265127a29a1', 'Fixed knife', 'Fixed knife', '固定刀', 'Pisau tetap pasangan cutter; disetel dengan kunci L5 dan kunci pas 10 mm.', 'Stationary knife the cutter works against; set with L-key 5 and 10 mm spanner.', 'draft'),
  ('bf3269fd-7edf-5397-aa33-6e3b69cd7e86', 'AW-RUBBER-ROLL', 'AUTOWRAP', '995879b0-5b84-5282-ac04-549923e83d7f', NULL, '878f7054-8b04-52c9-8130-2fa80a1af967', 'Rubber roll', 'Rubber roll', '橡胶辊', 'Roll karet pada jalur plastik; diperbaiki oleh tim mekanik.', 'Rubber-covered roll in the film path; repaired by the mechanic team.', 'draft'),
  ('cee32758-182b-535b-a317-239284377c8a', 'AW-SENSOR-EYEMARK', 'AUTOWRAP', NULL, NULL, '878f7054-8b04-52c9-8130-2fa80a1af967', 'Sensor eye mark', 'Eye-mark sensor', '色标传感器', 'Membaca eye mark pada plastik agar potongan dan posisi print tepat.', 'Reads the printed eye mark so the film is cut and registered in the right place.', 'draft'),
  ('3d80dfb5-c304-5df4-9635-3a7702c22685', 'AW-SENSOR-FINGER-OUT', 'AUTOWRAP', '913fc03f-7b70-5089-921f-24df0dca71b6', NULL, 'f186aefb-bcd1-57de-bfb0-96232b5571a2', 'Sensor outfeed finger', 'Outfeed finger sensor', '出料拨指传感器', 'Sensor pada outfeed conveyor finger; jika kurang sensitif terjadi double pack.', 'Sensor at the finger conveyor outfeed; when weak it lets double packs through.', 'draft'),
  ('0d6e2567-1da0-5733-bfd4-a554fc7907b5', 'AW-VACUUM-BELT', 'AUTOWRAP', '5d8fb2dd-0752-5333-98a6-ee84daf97717', NULL, '878f7054-8b04-52c9-8130-2fa80a1af967', 'Belt vacuum', 'Vacuum belt', '真空皮带', 'Belt yang menahan plastik dengan vacuum; belt longgar membuat print tidak sejajar.', 'Belt that holds the film by vacuum; a loose belt misaligns the print.', 'draft');

-- Which models have each part (from the model photos on each slide; 'unknown' where the deck shows no photo)
INSERT INTO kms.part_models (part_id, model_id, present, note) VALUES
  ('2c96dde0-989c-5a8a-92f4-0b74433d4e0f', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'yes', NULL),
  ('2c96dde0-989c-5a8a-92f4-0b74433d4e0f', '9ac5a4b7-912a-5e7e-92e0-556a6d84c393', 'yes', NULL),
  ('2c96dde0-989c-5a8a-92f4-0b74433d4e0f', '63c9a366-b4d4-5c69-a0be-caa317e1c320', 'yes', NULL),
  ('913fc03f-7b70-5089-921f-24df0dca71b6', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'yes', NULL),
  ('913fc03f-7b70-5089-921f-24df0dca71b6', '9ac5a4b7-912a-5e7e-92e0-556a6d84c393', 'yes', NULL),
  ('913fc03f-7b70-5089-921f-24df0dca71b6', '63c9a366-b4d4-5c69-a0be-caa317e1c320', 'yes', NULL),
  ('9458e386-fd6e-52f2-ba90-72fbf0918a63', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'yes', NULL),
  ('9458e386-fd6e-52f2-ba90-72fbf0918a63', '9ac5a4b7-912a-5e7e-92e0-556a6d84c393', 'yes', NULL),
  ('9458e386-fd6e-52f2-ba90-72fbf0918a63', '63c9a366-b4d4-5c69-a0be-caa317e1c320', 'yes', NULL),
  ('8c81e8f2-7c94-5d78-9108-b5b216d796f9', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'yes', NULL),
  ('8c81e8f2-7c94-5d78-9108-b5b216d796f9', '9ac5a4b7-912a-5e7e-92e0-556a6d84c393', 'yes', NULL),
  ('8c81e8f2-7c94-5d78-9108-b5b216d796f9', '63c9a366-b4d4-5c69-a0be-caa317e1c320', 'yes', NULL),
  ('67ca0415-72d8-51ed-8d5b-d544595f5743', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'yes', NULL),
  ('67ca0415-72d8-51ed-8d5b-d544595f5743', '9ac5a4b7-912a-5e7e-92e0-556a6d84c393', 'yes', NULL),
  ('67ca0415-72d8-51ed-8d5b-d544595f5743', '63c9a366-b4d4-5c69-a0be-caa317e1c320', 'yes', NULL),
  ('bcf9346e-137c-5ce9-b0c9-b9d816f75444', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'yes', NULL),
  ('bcf9346e-137c-5ce9-b0c9-b9d816f75444', '9ac5a4b7-912a-5e7e-92e0-556a6d84c393', 'yes', NULL),
  ('bcf9346e-137c-5ce9-b0c9-b9d816f75444', '63c9a366-b4d4-5c69-a0be-caa317e1c320', 'yes', NULL),
  ('eb185220-4607-502d-bd24-55d0713de746', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'yes', NULL),
  ('eb185220-4607-502d-bd24-55d0713de746', '9ac5a4b7-912a-5e7e-92e0-556a6d84c393', 'yes', NULL),
  ('eb185220-4607-502d-bd24-55d0713de746', '63c9a366-b4d4-5c69-a0be-caa317e1c320', 'yes', NULL),
  ('995879b0-5b84-5282-ac04-549923e83d7f', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'yes', NULL),
  ('995879b0-5b84-5282-ac04-549923e83d7f', '9ac5a4b7-912a-5e7e-92e0-556a6d84c393', 'yes', NULL),
  ('995879b0-5b84-5282-ac04-549923e83d7f', '63c9a366-b4d4-5c69-a0be-caa317e1c320', 'yes', NULL),
  ('f0a09f99-03b4-546a-8e2b-341e4ce967a5', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'yes', NULL),
  ('f0a09f99-03b4-546a-8e2b-341e4ce967a5', '9ac5a4b7-912a-5e7e-92e0-556a6d84c393', 'yes', NULL),
  ('f0a09f99-03b4-546a-8e2b-341e4ce967a5', '63c9a366-b4d4-5c69-a0be-caa317e1c320', 'yes', NULL),
  ('36822fe2-4ce9-5a73-86fe-6b5e584182e1', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'yes', NULL),
  ('36822fe2-4ce9-5a73-86fe-6b5e584182e1', '9ac5a4b7-912a-5e7e-92e0-556a6d84c393', 'yes', NULL),
  ('36822fe2-4ce9-5a73-86fe-6b5e584182e1', '63c9a366-b4d4-5c69-a0be-caa317e1c320', 'yes', NULL),
  ('42543b84-b5d4-5053-bccc-7cbca8180994', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'yes', NULL),
  ('42543b84-b5d4-5053-bccc-7cbca8180994', '9ac5a4b7-912a-5e7e-92e0-556a6d84c393', 'yes', NULL),
  ('42543b84-b5d4-5053-bccc-7cbca8180994', '63c9a366-b4d4-5c69-a0be-caa317e1c320', 'yes', NULL),
  ('aedb7e1f-4d4f-56c2-a598-6ca7dce1b016', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'yes', NULL),
  ('aedb7e1f-4d4f-56c2-a598-6ca7dce1b016', '9ac5a4b7-912a-5e7e-92e0-556a6d84c393', 'yes', NULL),
  ('aedb7e1f-4d4f-56c2-a598-6ca7dce1b016', '63c9a366-b4d4-5c69-a0be-caa317e1c320', 'yes', NULL),
  ('2af8ebfb-951b-5719-bd75-700e0b434b64', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'yes', NULL),
  ('2af8ebfb-951b-5719-bd75-700e0b434b64', '9ac5a4b7-912a-5e7e-92e0-556a6d84c393', 'yes', NULL),
  ('2af8ebfb-951b-5719-bd75-700e0b434b64', '63c9a366-b4d4-5c69-a0be-caa317e1c320', 'yes', NULL),
  ('bbed532f-5140-547d-bd6f-c7a561b9bf7e', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'yes', NULL),
  ('bbed532f-5140-547d-bd6f-c7a561b9bf7e', '9ac5a4b7-912a-5e7e-92e0-556a6d84c393', 'yes', NULL),
  ('bbed532f-5140-547d-bd6f-c7a561b9bf7e', '63c9a366-b4d4-5c69-a0be-caa317e1c320', 'unknown', 'No Chenrong photo on deck slide 32'),
  ('b53ce97a-096b-54b6-90bc-1b17a884952f', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'yes', NULL),
  ('b53ce97a-096b-54b6-90bc-1b17a884952f', '9ac5a4b7-912a-5e7e-92e0-556a6d84c393', 'yes', NULL),
  ('b53ce97a-096b-54b6-90bc-1b17a884952f', '63c9a366-b4d4-5c69-a0be-caa317e1c320', 'unknown', 'No Chenrong photo on deck slide 33'),
  ('f912d1e9-234c-5129-925d-da2b0822443d', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'yes', NULL),
  ('f912d1e9-234c-5129-925d-da2b0822443d', '9ac5a4b7-912a-5e7e-92e0-556a6d84c393', 'yes', NULL),
  ('f912d1e9-234c-5129-925d-da2b0822443d', '63c9a366-b4d4-5c69-a0be-caa317e1c320', 'yes', NULL),
  ('5d8fb2dd-0752-5333-98a6-ee84daf97717', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'yes', NULL),
  ('5d8fb2dd-0752-5333-98a6-ee84daf97717', '9ac5a4b7-912a-5e7e-92e0-556a6d84c393', 'yes', NULL),
  ('5d8fb2dd-0752-5333-98a6-ee84daf97717', '63c9a366-b4d4-5c69-a0be-caa317e1c320', 'yes', NULL),
  ('a133ee06-99b1-5001-8acd-d95c5fa7a9f3', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'yes', NULL),
  ('a133ee06-99b1-5001-8acd-d95c5fa7a9f3', '9ac5a4b7-912a-5e7e-92e0-556a6d84c393', 'yes', NULL),
  ('a133ee06-99b1-5001-8acd-d95c5fa7a9f3', '63c9a366-b4d4-5c69-a0be-caa317e1c320', 'yes', NULL),
  ('7ce01e32-4f12-5671-b176-d911da017510', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'yes', NULL),
  ('7ce01e32-4f12-5671-b176-d911da017510', '9ac5a4b7-912a-5e7e-92e0-556a6d84c393', 'unknown', 'No New OK photo on deck slide 37'),
  ('7ce01e32-4f12-5671-b176-d911da017510', '63c9a366-b4d4-5c69-a0be-caa317e1c320', 'yes', NULL),
  ('6f96a728-4159-5500-908c-ff3c51702632', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'yes', NULL),
  ('6f96a728-4159-5500-908c-ff3c51702632', '9ac5a4b7-912a-5e7e-92e0-556a6d84c393', 'unknown', 'No New OK photo on deck slide 38'),
  ('6f96a728-4159-5500-908c-ff3c51702632', '63c9a366-b4d4-5c69-a0be-caa317e1c320', 'unknown', 'No Chenrong photo on deck slide 38');

-- Sections: one per slide used (text exactly as extracted; English is an AI draft)
INSERT INTO kms.sections (id, document_id, seq, locator_kind, slide_no, heading, body, language, topic_code, machine_kind, model_id) VALUES
  ('36a75892-abcb-5a5e-b93a-257ae96ded20', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 18, 'slide', 18, '1-2. Sensor conveyor, flapping / beat enable', '1. SENSOR CONVEYOR
Adalah sensor yang berada pada conveyor transfer dari accumulator menuju Autowrapping yang berfungsi sebagai pengatur jumlah pack tissue agar tidak menumpuk pada saat proses pengemasan.
2. FLAPPING/BEAT ENABLE
Bagian pada mesin Autowrapping yang berfungsi untuk meratakan Pack Tissue yang kurang rapi sebelum dikemas
AUTOWRAPPING UNIT
Autowrapping Unit Equipment', 'id', 'equipment', 'AUTOWRAP', NULL),
  ('d1453b41-f652-5a25-b246-0395925115e1', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 19, 'slide', 19, '3. Conveyor Press', 'Autowrapping Unit Equipment
AUTOWRAPPING UNIT
3. Conveyor PRESS
Bagian pada mesin Autowrapping yang berfungsi untuk transfer pack yang sudah terbentuk
CHENRONG
NEW OK
OK', 'id', 'equipment', 'AUTOWRAP', NULL),
  ('97a1fdc2-0295-54a9-a7c3-ddd1ca2ac93a', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 20, 'slide', 20, '4. Conveyor Finger Transfer', 'Autowrapping Unit Equipment
4. CONVEYOR FINGER TRANSFER
Bagian pada mesin autowrapping yang berfungsi sebagai penghantar tissue untuk dikemas.
AUTOWRAPPING UNIT
CHENRONG
NEW OK
OK', 'id', 'equipment', 'AUTOWRAP', NULL),
  ('e8eb87ee-b589-5b5b-a13a-10afbf99fcba', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 21, 'slide', 21, '5. Sensor Length', 'Autowrapping Unit Equipment
AUTOWRAPPING UNIT
5. SENSOR LENGTH
Bagian pada mesin Autowrapping yang berfungsi untuk mengontrol Length produk.
CHENRONG
NEW OK
OK', 'id', 'equipment', 'AUTOWRAP', NULL),
  ('448a483a-b29b-5401-9c10-047dd91ed6e5', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 22, 'slide', 22, '6. Elevator', 'Autowrapping Unit Equipment
AUTOWRAPPING UNIT
6. ELEVATOR
Bagian pada mesin autowrapping yang berfungsi sebagai lift tissue saat pack tissue akan dikemas
CHENRONG
NEW OK
OK', 'id', 'equipment', 'AUTOWRAP', NULL),
  ('455f860a-bb5b-51ad-a250-0ff6afcc9c74', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 23, 'slide', 23, '7. Pusher', 'Autowrapping Unit Equipment
AUTOWRAPPING UNIT
7. PUSHER
Bagian pada mesin autowrapping yang berfungsi untuk mendorong setiap pack tissue yang akan dikemas
CHENRONG
NEW OK
OK', 'id', 'equipment', 'AUTOWRAP', NULL),
  ('7251c14c-5e44-5f23-b768-69f405821644', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 24, 'slide', 24, '8. Knife Perforasi', 'Autowrapping Unit Equipment
AUTOWRAPPING UNIT
8. KNIFE PERFORASI
Pisau gerigi yang berfungsi untuk membuat lubang sejajar yang digunakan untuk membuka kemasan.
CHENRONG
NEW OK
OK', 'id', 'equipment', 'AUTOWRAP', NULL),
  ('274e70ee-e07d-5f87-8f7d-a03241d9547f', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 25, 'slide', 25, '9. Cutting Knife', 'Autowrapping Unit Equipment
AUTOWRAPPING UNIT
9. CUTTING KNIFE
Bagian pada mesin autowrapping yang berfungsi memotong plastik sesuai dengan length produk.
CHENRONG
NEW OK
OK', 'id', 'equipment', 'AUTOWRAP', NULL),
  ('6e243cf1-3fe8-564c-998c-0311c675a113', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 26, 'slide', 26, '10. Press Roll', 'Autowrapping Unit Equipment
AUTOWRAPPING UNIT
10. PRESS ROLL
Bagian pada mesin Autowrapping yang berfungsi memberi tekanan untuk kestabilan tarikan plastik.
CHENRONG
NEW OK
OK', 'id', 'equipment', 'AUTOWRAP', NULL),
  ('2fb5b7b5-9664-5ec3-851e-01f12355e274', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 27, 'slide', 27, '11. Conveyor Mid Send', 'Autowrapping Unit Equipment
AUTOWRAPPING UNIT
11. CONVEYOR MID SEND
Bagian pada mesin Autowrapping yang berfungsi sebagai timer untuk mengatur posisi pack setelah di transfer oleh pusher.
CHENRONG
NEW OK
OK', 'id', 'equipment', 'AUTOWRAP', NULL),
  ('0a87ac41-1258-5fd2-89f1-371361c8752b', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 28, 'slide', 28, '12. Torsion Killer', 'Autowrapping Unit Equipment
AUTOWRAPPING UNIT
12. TORSION KILLER
Bagian pada mesin Autowrapping yang berfungsi melipat plastik bagian bawah produk
CHENRONG
NEW OK
OK', 'id', 'equipment', 'AUTOWRAP', NULL),
  ('5028ba27-4f7c-588d-8613-54bca3a3cbc8', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 29, 'slide', 29, '13. Cross Heater', 'Autowrapping Unit Equipment
AUTOWRAPPING UNIT
13. CROSS HEATER
Bagian pada mesin Autowrapping yang berfungsi sebagai seal (perekat) pada lapisan tengah kemasan dengan sistem pemanas
CHENRONG
NEW OK
OK', 'id', 'equipment', 'AUTOWRAP', NULL),
  ('e9d241ab-73f6-515a-920a-1b512e69cc7e', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 30, 'slide', 30, '14. Thumbfold', 'Autowrapping Unit Equipment
AUTOWRAPPING UNIT
14. THUMBFOLD
Bagian pada mesin autowrapping yang berfungsi untuk melipat label/plastik kemasan pada kedua sisi.
CHENRONG
NEW OK
OK', 'id', 'equipment', 'AUTOWRAP', NULL),
  ('ccab0669-4843-5bb5-9872-b8504f615055', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 31, 'slide', 31, '15. Forming Lipat', 'Autowrapping Unit Equipment
AUTOWRAPPING UNIT
15. FORMING LIPAT
Bagian pada mesin Autowrapping yang berfungsi untuk melipat plastik bagian samping (kiri dan kanan) membentuk suatu kemasan tertentu sesuai tinggi produk.
CHENRONG
NEW OK
OK', 'id', 'equipment', 'AUTOWRAP', NULL),
  ('cde09514-6596-5266-a584-5c82b30ca41e', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 32, 'slide', 32, '16. Shaping Press', 'Autowrapping Unit Equipment
AUTOWRAPPING UNIT
16. SHAPING PRESS
Bagian pada mesin Autowrapping yang berfungsi untuk transfer pack yang sudah terbentuk
NEW OK
OK', 'id', 'equipment', 'AUTOWRAP', NULL),
  ('e6d90c9d-b179-5cac-b0de-2595a08fd30c', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 33, 'slide', 33, '17. Side Heater', 'Autowrapping Unit Equipment
AUTOWRAPPING UNIT
17. SIDE HEATER
Bagian pada mesin Autowrapping yang berfungsi untuk merekatkan bagian sisi kiri dan kanan Pack/kemasan
NEW OK
OK', 'id', 'equipment', 'AUTOWRAP', NULL),
  ('e58ae0ae-5e80-5967-8618-dcc6acab5eb2', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 34, 'slide', 34, '18. Dancer Roll', 'Autowrapping Unit Equipment
AUTOWRAPPING UNIT
18. DANCER ROLL
Bagian pada mesin autowrapping yang berfungsi sebagai pengatur tension/tegangan Plastik kemasan yang terhampar, pergerakan Dancer ini adalah naik dan turun.
CHENRONG
NEW OK
OK', 'id', 'equipment', 'AUTOWRAP', NULL),
  ('fa770575-2858-5616-81f2-b841fac5f6f5', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 35, 'slide', 35, '19. Control Vacuum', 'Autowrapping Unit Equipment
AUTOWRAPPING UNIT
19. CONTROL VACUUM
Bagian pada mesin Autowrapping yang berfungsi untuk kontrol manual tekanan atau hisapan vaccum plastik
CHENRONG
NEW OK
OK', 'id', 'equipment', 'AUTOWRAP', NULL),
  ('8873e077-60f8-59a2-a92a-c6d3a869a8db', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 36, 'slide', 36, '20. Body Film', 'Autowrapping Unit Equipment
AUTOWRAPPING UNIT
20. BODY FILM
Bagian pada mesin Autowrapping yang berfungsi untuk menyesuaikan posisi printing produk.
CHENRONG
NEW OK
OK', 'id', 'equipment', 'AUTOWRAP', NULL),
  ('6f1d0f1a-565f-572c-8641-e1535c77c612', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 37, 'slide', 37, '21. Handroll Manual', 'Autowrapping Unit Equipment
AUTOWRAPPING UNIT
21. HANDROLL MANUAL
Bagian pada mesin Autowrapping yang berfungsi untuk menggerakkan Camdisc
CHENRONG
OK', 'id', 'equipment', 'AUTOWRAP', NULL),
  ('d98d4270-ac6d-57fc-a56f-0b43143cd780', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 38, 'slide', 38, '22. Camdisc', 'AUTOWRAPPING UNIT - OK
22. CAMDISC
Bagian pada mesin Autowrapping yang berfungsi sebagai penggerak pada beberapa bagian, contoh: Elevator, Pusher, Thumbfold, Finger Press, dll.
Autowrapping Unit Equipment', 'id', 'equipment', 'AUTOWRAP', NULL),
  ('6d6f002a-14ff-5cc5-bcf6-12c23e4b988f', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 41, 'slide', 41, 'Autowrapping process (start up)', 'AUTOWRAPPING  PROCESS
AUTOWRAPPING UNIT
Langkah 1
Nyalakan panel utama
Langkah 2
Pasang Roll Plastik sesuai dengan spesifikasi produk
Langkah 3
Pasang plastik mengikuti jalur Dancer Roll
Langkah 4
Gunakan tombol JOG untuk mensejajarkan plastik
Langkah 5
Cek kesesuaian length/membran plastik di parameter
Langkah 6
Perhatikan Eye mark sudah berada pada sensor Plastik
Langkah 7
cek ketinggian Elevator sesuai dengan Produk
Langkah 8
cek ketinggian Finger Press dan conveyor Mid Send
Langkah 9
cek posisi elevator, pusher, dan finger agar pergerakannya seirama (kompak)
Langkah 10
Atur lebar forming lipat sesuai dengan panjang/length produk
Langkah 11
Sesuaikan Sealing temperature dengan plastik yang digunakan
Langkah 12
Adjust lebar Conveyor Sealing sesuai dengan spesifikasi produk
Langkah 13
Mesin Running
Langkah 14
Cek Kualitas/performance hasil produk', 'id', 'procedure', 'AUTOWRAP', NULL),
  ('f6364fc0-66e2-5342-8abc-b0bd32c87569', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 42, 'slide', 42, 'Parameter display panel (OK): Normal screen', 'Parameter Display Panel Autowrapping
Kecepatan mesin auto wrap (pack/minute)
Jarak antar Eye Mark
Aktivasi Sensor eye mark
mengaktifkan conveyor infeed
Menunjukan suhu heater
Top 1: Sealing Sisi Kiri 
Top 2: Sealing Sisi Kanan 
Side:  Cross Sealing
Menghentikan dan menghidupkan conveyor sealing belt dan conveyor shaping press
Reset alarm
AUTOWRAPPING UNIT - OK
Menampilkan jumlah Pack yang dihasilkan', 'id', 'parameter', 'AUTOWRAP', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79'),
  ('4c18ccea-1ff1-50d3-bd9d-6851adaa84e8', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 46, 'slide', 46, 'Parameter display panel (OK): User screen', 'AUTOWRAPPING UNIT - OK
Angka ini menunjukan plastik mulai turun
Menujukan durasi hisapan vacuum. Semakin besar angka semakin lama durasi hisapan vacuum
Menunjukan control Panjang pendek potongan tissue/pack
Menunjukan cepat atau lambat turunnya plastic
Menunjukan frekuensi kecepatan cutting knife
Menunjukan jarak antar pack tissue di Conveyor Mid Send
Menunjukan timer MidSend pada saat running
Menunjukan timer MidSend pada saat berhenti.
Parameter Display Panel Autowrapping', 'id', 'parameter', 'AUTOWRAP', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79'),
  ('2a62d2b7-0196-5475-8db6-b85a22608a96', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 62, 'slide', 62, 'Shut down process autowrapping machine (New OK)', '(1) Tekan Stop Button pada display
(2) Putar ke kiri Power switch hingga posisi Off pada display
Sebelum menghentikan operasional mesin, pastikan dulu bahwa tidak ada lagi produk yang tersisa dan masih ada didalam mesin wrapping
Shut Down Process Autowrapping Machine
AUTOWRAPPING UNIT - NEW OK', 'id', 'procedure', 'AUTOWRAP', '9ac5a4b7-912a-5e7e-92e0-556a6d84c393'),
  ('91bcbefc-e07b-5d39-9ec9-5f8c193febd5', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 67, 'slide', 67, 'Pemasangan/penggantian plastik label', 'AUTOWRAPPING UNIT
1. Sebelum mengganti Plastik, perhatikan bahwa spesifikasi plastik yang digunakan sudah sesuai
2. Potong Plastik lama yang masih tersisa, dan sambung dengan plastik baru
3. sambungan antar plastik tersebut menggunakan Lakban Berwarna, agar plastik sambungan bisa dipisah menjadi Waste di akhir proses Wrapping.
4. Proses penyambungan adalah dengan memposisikan Eye Mark agar behimpit dengan posisi yang sama antara Eye Mark plastik lama dan plastik baru.
5. Pastikan Posisi Roll Plastik yang baru sesuai dan sama dengan plastik Roll yang lama (tidak terbalik posisinya)
Pastikan Roll tidak terbalik dan spesifikasi tissue sudah sesuai
Eye Mark
Pemasangan/Penggantian Plastik Label', 'id', 'procedure', 'AUTOWRAP', NULL),
  ('06c71b60-b9a4-5e40-85d7-ecaf11503b14', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 68, 'slide', 68, 'Setting camdisk (OK)', '1. Pastikan mesin masih dalam posisi Off
2. Putar roll manual sampai mesin beroperasi bergerak perlahan sesuai dengan putaran roll
3. Perhatian bagian mana yang pergerakannya masih belum sinkron (kompak) antar bagian yang lainnya
4. Kendurkan pengunci Camdisk menggunakan kunci L ukuran 10 mm, dan ajdust posisi camdisk sampai sesuai (jika terjadi ketidaksesuaian pergerakan Camdisk)
5. Untuk mempercepat gerakkan Camdisc, dorong piringan Camdisc kedepan dan untuk memperlambat tarik kebelakang sampai sesuai pergerakan yang di inginkan.
6. Kencangkan lagi baut penguncinya apabila posisinya sudah sesuai
Setting Camdisk
AUTOWRAPPING UNIT - OK
Mid Send
Thumbfold
Finger Press
Torsi Killer
Lifter Heater
Swing Heater
BELAKANG
DEPAN
Pusher
Elevator (up/down)
Elevator (front/back)', 'id', 'procedure', 'AUTOWRAP', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79'),
  ('e022bb73-45d9-5c68-8226-a3b1eae96cba', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 69, 'slide', 69, 'Conveyor press', 'Roll Adjuster
Arah pergerakkan Tissue
Conveyor Press
Pack Tissue
1. Pastikan spesifikasi produk yang akan diproduksi (jumlah sheet)
2. Sesuaikan ketinggian conveyor press dengan spesifikasi produk yang akan di produksi
3. Ketika sudah running, dengan jumlah sheet yang sama bisa jadi thickness (ketebalan) berubah dan berbeda, jadi harus di adjust ulang ketinggian conveyor press
Arah pergerakkan Conveyor Press
AUTOWRAPPING UNIT
Adjust Posisi Conveyor Press', 'id', 'procedure', 'AUTOWRAP', NULL),
  ('da78db2f-c327-593f-ad84-c34e50c25c00', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 71, 'slide', 71, 'Brandchange', '1. Pastikan plastik label yang akan digunakan sudah sesuai dengan spesifkasi produk yang akan dijalankan (perhatikan jumlah sheet dan Brandnya)
Brand
Jumlah Sheet dan Jumlah PLY
AUTOWRAPPING UNIT
BRANDCHANGE
2. Adjust ketinggian conveyor sesuai dengan jumlah sheet produk yang akan di produksi', 'id', 'procedure', 'AUTOWRAP', NULL),
  ('4c69b965-9cf6-5334-abeb-15dab4f73c10', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 92, 'slide', 92, 'Setting mid send (OK)', 'AUTOWRAPPING UNIT - OK
SETTING MID SEND
Untuk setting Mid Send Start: Posisikan Thumbfold tepat berada di ujung forming lipat, selanjutnya cek angka pada main Encode, lalu angka tersebut masukan pada Mid Send Start.
Untuk Setting Mid Send Stop: Posisikan thumbfold tepat berada diluar forming lipat, cek angka pada main Encode, lalu angka tersebut masukan pada Mid Send Stop.', 'id', 'parameter', 'AUTOWRAP', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79'),
  ('12aaf475-7284-545b-b684-022134a0d357', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 93, 'slide', 93, 'Setting vacuum', 'AUTOWRAPPING UNIT
SETTING VACUUM
Vacuum Start
Untuk setting Vacuum Start: Posisikan ujung Tissue tepat berada pada ujung conveyor (kurang lebih 10 cm sebelum ujung conveyor). Semakin besar angka pada parameter, maka akan semakin cepat turunnya plastik dan hisapan. Selanjutnya cek angka pada main Encode, lalu angka tersebut masukan pada Vacuum Start.
Untuk setting Vacuum Stop: Posisikan Tissue pada saat elevator naik sebagian (1) atau naik full (2).
Semakin besar angka pada parameter, maka akan semakin lama hisapan vacuum. Selanjutnya cek angka pada main Encode, lalu angka tersebut masukan pada Vacuum Stop.
Vacuum Stop 1
Vacuum Stop 2', 'id', 'parameter', 'AUTOWRAP', NULL),
  ('0ddf29af-fda5-5268-932d-deb141288a68', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 100, 'slide', 100, 'TROUBLESHOOTING - PACK OPEN', 'Bagian | Penyebab | Solusi yang dilakukan
1. Roller Sealing Belt | Terhambatnya Sealing Heater sehingga Plastik bagian samping (kiri-kanan) open seal, dikarenakan angka master phase rendah sehingga telat mentransfer bahan menuju sealing | Setting parameter shift phase dengan cara melihat lift elevator secara manual, lift phase diharuskan lebih tinggi dari plat transfer.
TROUBLESHOOTING - PACK OPEN', 'id', 'troubleshooting', 'AUTOWRAP', NULL),
  ('d8e0ee73-8512-5944-9ff7-f2092276cba6', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 101, 'slide', 101, 'TROUBLESHOOTING - PACK OPEN', 'Bagian | Penyebab | Solusi yang dilakukan
2. Roller Sealing Belt | - bearing abnormal/pecah - Macetnya roller sealing belt dikarenakan hancurnya bearing | Melakukan pergantian bearing yang Abnormal dan Bearing yang hancur, dengan berkoordinasi dengan tim Engineering
TROUBLESHOOTING - PACK OPEN', 'id', 'troubleshooting', 'AUTOWRAP', NULL),
  ('38c1990d-a848-57b0-9641-e82ac2bfba6c', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 102, 'slide', 102, 'TROUBLESHOOTING - PACK OPEN', 'Bagian | Penyebab | Solusi yang dilakukan
3. LOG Folding | Produk reject disebabkan oleh tissue yang off fold dan melambai (tidak rapih) | Buang bagian yang reject lalu kembalikan pada conveyor dan kembali memasuki proses wrapping (berikut videonya) :
TROUBLESHOOTING - PACK OPEN', 'id', 'troubleshooting', 'AUTOWRAP', NULL),
  ('387f321d-440a-559a-8c28-3e7a3514e9d0', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 103, 'slide', 103, 'TROUBLESHOOTING - PLASTIK CHAINING', 'Bagian | Penyebab | Solusi yang dilakukan
1. Knife | 1. Pengaturan fixed knife yang belum tepat/longgar 2. Plastik chaining disebabkan oleh cutter knife yang tumpul/aus. | Solusinya : 1. Check dan tandai bagian yang terkena Chaining agar dapat mengetahui posisi yang perlu di adjust, DAN Adjust knife fixed menggunakan kunci L5 dan kunci pas 10mm. 2. Membalik posisi knife DAN Ganti knife baru jika semua posisi sudah digunakan/aus (cutter knife ada empat sudut untuk NEW OK)
TROUBLESHOOTING - PLASTIK CHAINING', 'id', 'troubleshooting', 'AUTOWRAP', NULL),
  ('bb6ff631-8821-5e06-a707-0c4a4516e891', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 104, 'slide', 104, 'TROUBLESHOOTING - PLASTIK NYANGKUT', 'Bagian | Penyebab | Solusi yang dilakukan
1. Rubber Roll | Statis plastik yang tinggi sehingga menempel pada logam/besi. | Jika disebabkan oleh abnormalnya rubber maka bongkar dan repair rubber tersebut (dilakukan oleh tim mekanik) Jika dikarenakan plastic, maka setting pada bagian Vacuum dan sesuaikan tekanan angin dengan statis Plastik, apabila belum tuntas, maka coba ganti plastik dengan yang baru.
TROUBLESHOOTING - PLASTIK NYANGKUT', 'id', 'troubleshooting', 'AUTOWRAP', NULL),
  ('645635fd-bfec-5374-84ed-595757ada739', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 105, 'slide', 105, 'TROUBLESHOOTING - TISSUE OVERLOAD DI CONVEYOR FINGER', 'Bagian | Penyebab | Solusi yang dilakukan
Conveyor Finger | - Double Pack pada conveyor sebelum autowrapping karena sensor outfeed finger kurang sensitif - Pergerakan Finger tidak sinkron dengan Lifter/Elevator | 1. Tekan manual testing, Temudian tekan backward hingga tissue kembali naik, Kemudian tekan reset (NEW OK) 2. Putar handroll manual untuk mengambil tissue yang terjepit, setelah itu cek posisi finger dan elevator apakah sudah sesuai pergerakannya (OK/Chenrong) 3. Cek sensor Outfeed Finger (elektrical)
TROUBLESHOOTING - TISSUE OVERLOAD DI CONVEYOR FINGER', 'id', 'troubleshooting', 'AUTOWRAP', NULL),
  ('c32069ca-c9cc-5e24-aebd-c5e0cc870172', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 106, 'slide', 106, 'TROUBLESHOOTING - MISALIGNMENT', 'Bagian | Penyebab | Solusi yang dilakukan
Autopacking | 1. tidak stabilnya turun plastik sehingga menghambat proses pengemasan yang sempurna. 2. sistem vacuum plastik tidak sesuai 3. Posisi lifter terlalu rapat dengan table transfer 4. plastik chaining 5. Cutting telat | 1. Mengatur flow control yang berkaitan dengan vacuum plastik 2. Atur sistem vacuum parameter start-stop 3. cek dan sesuaikan posisi lifter. 4. setting knife apabila chaining 5. setting parameter cut start (OK), dan setting gear adaptor cutting (chenrong)
TROUBLESHOOTING - MISALIGNMENT', 'id', 'troubleshooting', 'AUTOWRAP', NULL),
  ('553db23c-3452-5709-9296-b93692d76fa4', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 107, 'slide', 107, 'TROUBLESHOOTING - MISALIGNMENT', 'Misalignment adalah printing plastik yang tidak sejajar

Misalignment disebabkan oleh
1. tidak stabilnya turun plastik sehingga menghambat proses pengemasan yang sempurna. 

Hal ini disebabkan oleh beberapa faktor diantaranya sistem vacuum plastic dan jara yang belum sesuai. 

Cara mengatasinya adalah dengan :
Mengatur flow control yang berkaitan dengan vacuum plastic
Mengubah parameter angka yang terdapat di menu pengaturan
Dan cek secara berkala untuk hasil yang sempurna.
TROUBLESHOOTING - MISALIGNMENT', 'id', 'troubleshooting', 'AUTOWRAP', NULL),
  ('0539ed68-bd6f-5402-954e-c9e444dec2c3', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 108, 'slide', 108, 'TROUBLESHOOTING - MISALIGNMENT', 'Bagian | Penyebab | Solusi yang dilakukan
1. Vacum | Penyebab : - belt vacuum yang longgar | - Adjust belt vacuum yang longgar
TROUBLESHOOTING - MISALIGNMENT', 'id', 'troubleshooting', 'AUTOWRAP', NULL),
  ('dbf2438b-5fbe-5e6f-94e5-26c0780615dc', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 109, 'slide', 109, 'TROUBLESHOOTING - MISALIGNMENT', 'Bagian | Penyebab | Solusi yang dilakukan
2. Correct Distance | Berlebihnya setting pada correct distance | Adjust correct distance hingga menemukan settingan yang pas dan sesuai dengan spesifikasi
Allignment yang berlebih
Allignment yang kurang
TROUBLESHOOTING - MISALIGNMENT', 'id', 'troubleshooting', 'AUTOWRAP', NULL),
  ('1ad3dbea-d80e-5e15-95f2-d0a9ce3fe7e4', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 110, 'slide', 110, 'TROUBLESHOOTING - PACK KEMASAN TIDAK SIMETRIS/KOTAK', 'Bagian | Penyebab | Solusi yang dilakukan
Pack Kemasan | 1. Lipatan tissue setelah proses folding tidak rapih/miring 2. Posisi top elevator lebih tinggi daripada finger press | 1. Setting lipatan pada proses folding 2. Setting top elevator agar sesuai (lebih tinggi finger press)
TROUBLESHOOTING - PACK KEMASAN TIDAK SIMETRIS/KOTAK', 'id', 'troubleshooting', 'AUTOWRAP', NULL),
  ('36371947-208e-5cfc-bf91-dfe7efeb16e1', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 111, 'slide', 111, 'TROUBLESHOOTING - PERFORASI', 'TROUBLESHOOTING - PERFORASI
Bagian | Penyebab | Solusi yang dilakukan
1.Potongan perforasi sulit dibuka 2. Potongan perforasi mudah putus/terbuka | 1. Settingan knife perforasi yang belum tepat/longgar 2. Disebabkan oleh cutter knife perforasi yang tumpul/aus. 1. Settingan knife perforasi terlalu menekan. 2. Putaran servo plastik terlalu cepat. | 1. Check dan tandai bagian perforasi yang kurang potong agar dapat mengetahui posisi yang perlu di adjust, dan Adjust knife hingga perforasi mudah dibuka sesuai standar 2. Ganti knife perforasi apabila sudah aus/tumpul 1. Setting ulang knife perforasi sesuai standar (Semua mesin Auto) 2. - Naikkan angka pada parameter ColourClear (OK) - Naikkan angka pada parameter Membran/length (OK)', 'id', 'troubleshooting', 'AUTOWRAP', NULL),
  ('f0dd4a4d-7008-5caf-90e8-1937df1cb275', 'bb5a235e-fea4-5705-bf3f-6a6d0d584267', 113, 'slide', 113, 'TROUBLESHOOTING - PRINTING TIDAK CENTRE', 'TROUBLESHOOTING - PRINTING TIDAK CENTRE
Bagian | Penyebab | Solusi yang dilakukan
1. Printing Pack (kurang naik/turun) | 1. settingan body film yang belum sesuai 2. Shaping press kurang naik/turun | 1. - Dengan mengatur angka pada opsi pengaturan "color offset dan break film length“. Semakin kecil angka maka letak printing semakin kebawah dan semakin besar angka letak printing semakin ke atas(new OK) - Setting/putar pulley handroll body film (naik/turun) (Semua mesin Auto) 2. - Setting pneumatic pressure (naik/turun) (Chenrong) - Setting tekanan conveyor Mid Send dan Setting parameter Cut Start (OK)', 'id', 'troubleshooting', 'AUTOWRAP', NULL);

INSERT INTO kms.section_translations (section_id, language, body, source) VALUES
  ('36a75892-abcb-5a5e-b93a-257ae96ded20', 'en', '1. Sensor conveyor: sensor on the transfer conveyor from the accumulator; meters packs so they don''t pile up during wrapping. 2. Flapping / beat enable: squares untidy packs before they are wrapped.', 'ai_draft'),
  ('d1453b41-f652-5a25-b246-0395925115e1', 'en', '3. Conveyor press: Top belt that presses the formed pack and transfers it. Height is set to the sheet count.', 'ai_draft'),
  ('97a1fdc2-0295-54a9-a7c3-ddd1ca2ac93a', 'en', '4. Finger transfer conveyor: Carries each pack to be wrapped.', 'ai_draft'),
  ('e8eb87ee-b589-5b5b-a13a-10afbf99fcba', 'en', '5. Length sensor: Checks the product length.', 'ai_draft'),
  ('448a483a-b29b-5401-9c10-047dd91ed6e5', 'en', '6. Elevator: Lifts the pack when it is about to be wrapped.', 'ai_draft'),
  ('455f860a-bb5b-51ad-a250-0ff6afcc9c74', 'en', '7. Pusher: Pushes each pack into the film.', 'ai_draft'),
  ('7251c14c-5e44-5f23-b768-69f405821644', 'en', '8. Perforation knife: Serrated knife that makes the tear line used to open the pack.', 'ai_draft'),
  ('274e70ee-e07d-5f87-8f7d-a03241d9547f', 'en', '9. Cutting knife: Cuts the film to the product length.', 'ai_draft'),
  ('6e243cf1-3fe8-564c-998c-0311c675a113', 'en', '10. Press roll: Presses the film for a steady pull.', 'ai_draft'),
  ('2fb5b7b5-9664-5ec3-851e-01f12355e274', 'en', '11. Mid-send conveyor: Acts as a timer that positions the pack after the pusher.', 'ai_draft'),
  ('0a87ac41-1258-5fd2-89f1-371361c8752b', 'en', '12. Torsion killer: Folds the bottom film of the pack.', 'ai_draft'),
  ('5028ba27-4f7c-588d-8613-54bca3a3cbc8', 'en', '13. Cross heater: Heated seal for the middle layer of the pack.', 'ai_draft'),
  ('e9d241ab-73f6-515a-920a-1b512e69cc7e', 'en', '14. Thumbfold: Folds the film on both sides.', 'ai_draft'),
  ('ccab0669-4843-5bb5-9872-b8504f615055', 'en', '15. Forming (lipat): Folds the left and right side film to the product height.', 'ai_draft'),
  ('cde09514-6596-5266-a584-5c82b30ca41e', 'en', '16. Shaping press: Shapes and transfers the finished pack.', 'ai_draft'),
  ('e6d90c9d-b179-5cac-b0de-2595a08fd30c', 'en', '17. Side heater: Seals the left and right sides of the pack.', 'ai_draft'),
  ('e58ae0ae-5e80-5967-8618-dcc6acab5eb2', 'en', '18. Dancer roll: Controls film tension; moves up and down.', 'ai_draft'),
  ('fa770575-2858-5616-81f2-b841fac5f6f5', 'en', '19. Vacuum control: Manual control of the film vacuum pressure.', 'ai_draft'),
  ('8873e077-60f8-59a2-a92a-c6d3a869a8db', 'en', '20. Body film: Adjusts the print position on the pack.', 'ai_draft'),
  ('6f1d0f1a-565f-572c-8641-e1535c77c612', 'en', '21. Manual handroll: Turns the camdisc by hand (machine off).', 'ai_draft'),
  ('d98d4270-ac6d-57fc-a56f-0b43143cd780', 'en', '22. Camdisc: Drives several parts in time: elevator, pusher, thumbfold, finger press and more.', 'ai_draft'),
  ('6d6f002a-14ff-5cc5-bcf6-12c23e4b988f', 'en', 'Start-up: switch on the main panel, mount the film roll to spec, thread the film along the dancer roll, JOG to align it, check length/membrane, check the eye mark sits on the film sensor, check elevator, finger press and mid-send heights, sync elevator, pusher and fingers, set forming width to product length, set seal temperature to suit the film, set sealing conveyor width, run, then check pack quality.', 'ai_draft'),
  ('f6364fc0-66e2-5342-8abc-b0bd32c87569', 'en', 'HMI (OK): shows machine speed in packs per minute, eye-mark distance, heater temperatures (Top 1 = left side seal, Top 2 = right side seal, Side = cross seal), pack count and alarm reset.', 'ai_draft'),
  ('4c18ccea-1ff1-50d3-bd9d-6851adaa84e8', 'en', 'HMI (OK), User screen: what each parameter does. Vacuum start = when the film starts to drop; vacuum stop = how long suction lasts (higher = longer); pack length control; film drop speed; cutting knife frequency; pack spacing on the mid-send conveyor; mid-send timer while running.', 'ai_draft'),
  ('2a62d2b7-0196-5475-8db6-b85a22608a96', 'en', 'Shut-down: make sure no product is left inside the wrapper, press Stop, then turn the power key left to Off.', 'ai_draft'),
  ('91bcbefc-e07b-5d39-9ec9-5f8c193febd5', 'en', 'Film change: confirm the new film spec, cut the old film and join the new one with coloured tape so the splice pack is easy to remove as waste, overlap the eye marks of old and new film exactly, and mount the new roll in the same direction as the old one.', 'ai_draft'),
  ('06c71b60-b9a4-5e40-85d7-ecaf11503b14', 'en', 'Camdisc setting (machine OFF): turn the hand roll slowly, watch which part is out of sync, loosen the camdisc lock with a 10 mm L-key, push the disc forward to make it earlier or pull back to make it later, then re-tighten.', 'ai_draft'),
  ('e022bb73-45d9-5c68-8226-a3b1eae96cba', 'en', 'Conveyor press: set height to the sheet count of the product. During a run the same sheet count can change thickness, so re-adjust the height.', 'ai_draft'),
  ('da78db2f-c327-593f-ad84-c34e50c25c00', 'en', 'Brandchange: check the film matches brand, sheet count and ply; set conveyor press height; change elevator block, thumbfold, pusher and forming lipat; set finger press and mid-send height; level the body film roll; set sealing conveyor length and heater temperature for the film; update HMI parameters.', 'ai_draft'),
  ('4c69b965-9cf6-5334-abeb-15dab4f73c10', 'en', 'Mid-send setting: for Mid Send Start, put the thumbfold exactly at the end of the forming lipat, read the main encoder and enter it. For Mid Send Stop, put the thumbfold just outside the forming lipat and enter the encoder reading.', 'ai_draft'),
  ('12aaf475-7284-545b-b684-022134a0d357', 'en', 'Vacuum setting: Vacuum Start = tissue end about 10 cm before the end of the conveyor; a higher number drops the film and suction earlier. Vacuum Stop = elevator half up (1) or fully up (2); a higher number holds suction longer.', 'ai_draft'),
  ('0ddf29af-fda5-5268-932d-deb141288a68', 'en', 'Pack open (side): the side seal is late because the master/shift phase is too low, so the pack reaches the sealer late. Set shift phase by watching the lift manually; the lift phase must be higher than the transfer plate.', 'ai_draft'),
  ('d8e0ee73-8512-5944-9ff7-f2092276cba6', 'en', 'Pack open (side): the sealing belt roller jams because a bearing is abnormal or broken. Replace the bearing together with the Engineering team.', 'ai_draft'),
  ('38c1990d-a848-57b0-9641-e82ac2bfba6c', 'en', 'Pack open from the log: off-fold or wavy tissue from folding is rejected. Remove the reject part, put the good packs back on the conveyor to be wrapped again.', 'ai_draft'),
  ('387f321d-440a-559a-8c28-3e7a3514e9d0', 'en', 'Plastic chaining: fixed knife set wrong or loose, or cutter knife blunt. Mark where chaining happens, adjust the fixed knife (L-key 5 and 10 mm spanner), flip the knife, and replace it when all four edges are worn (New OK).', 'ai_draft'),
  ('bb6ff631-8821-5e06-a707-0c4a4516e891', 'en', 'Plastic sticking: high film static makes it stick to metal. If the rubber roll is abnormal, the mechanic repairs it. If it is the film, tune vacuum and air pressure; if not solved, try a new film roll.', 'ai_draft'),
  ('645635fd-bfec-5374-84ed-595757ada739', 'en', 'Overload at finger conveyor: double pack because the outfeed finger sensor is weak, or fingers out of sync with the lift. New OK: manual testing, backward, then reset. OK/Chenrong: turn the hand roll to free the trapped tissue and check finger and elevator timing. Check the outfeed finger sensor (electrical).', 'ai_draft'),
  ('c32069ca-c9cc-5e24-aebd-c5e0cc870172', 'en', 'Wrap fails: film drops unevenly, vacuum wrong, lifter too close to the transfer table, chaining, or late cut. Adjust flow control and vacuum start/stop, check lifter position, set the knife, set Cut Start (OK) or the cutting gear adaptor (Chenrong).', 'ai_draft'),
  ('553db23c-3452-5709-9296-b93692d76fa4', 'en', 'Misalignment means the print on the film is not in line. Cause: the film drops unevenly, from the plastic vacuum system and distance settings. Fix: adjust the flow control for the film vacuum and change the parameter values.', 'ai_draft'),
  ('0539ed68-bd6f-5402-954e-c9e444dec2c3', 'en', 'Print misaligned: loose vacuum belt; tighten it.', 'ai_draft'),
  ('dbf2438b-5fbe-5e6f-94e5-26c0780615dc', 'en', 'Print misaligned: correct distance set too high; adjust until alignment is in spec.', 'ai_draft'),
  ('1ad3dbea-d80e-5e15-95f2-d0a9ce3fe7e4', 'en', 'Pack not square: tissue folds crooked from folding, or top elevator higher than the finger press. Fix the fold at the interfolder and set the top elevator correctly.', 'ai_draft'),
  ('36371947-208e-5cfc-bf91-dfe7efeb16e1', 'en', 'Perforation hard to open: perforation knife loose or blunt; adjust or replace. Opens too easily: knife pressing too hard or film servo too fast; reset the knife, raise ColourClear or membrane/length (OK).', 'ai_draft'),
  ('f0dd4a4d-7008-5caf-90e8-1937df1cb275', 'en', 'Print not centred: body film setting or shaping press height. New OK: colour offset and break film length (lower number = print lower). All machines: turn the body film handroll. Chenrong: pneumatic pressure. OK: mid-send pressure and Cut Start.', 'ai_draft');

INSERT INTO kms.section_parts (section_id, part_id) VALUES
  ('36a75892-abcb-5a5e-b93a-257ae96ded20', '5723c6dc-2268-5c5e-bbde-26201442c5f7'),
  ('36a75892-abcb-5a5e-b93a-257ae96ded20', '8627b49d-1d49-5759-9d82-e0dc3594f1b1'),
  ('d1453b41-f652-5a25-b246-0395925115e1', '2c96dde0-989c-5a8a-92f4-0b74433d4e0f'),
  ('97a1fdc2-0295-54a9-a7c3-ddd1ca2ac93a', '913fc03f-7b70-5089-921f-24df0dca71b6'),
  ('e8eb87ee-b589-5b5b-a13a-10afbf99fcba', '9458e386-fd6e-52f2-ba90-72fbf0918a63'),
  ('448a483a-b29b-5401-9c10-047dd91ed6e5', '8c81e8f2-7c94-5d78-9108-b5b216d796f9'),
  ('455f860a-bb5b-51ad-a250-0ff6afcc9c74', '67ca0415-72d8-51ed-8d5b-d544595f5743'),
  ('7251c14c-5e44-5f23-b768-69f405821644', 'bcf9346e-137c-5ce9-b0c9-b9d816f75444'),
  ('274e70ee-e07d-5f87-8f7d-a03241d9547f', 'eb185220-4607-502d-bd24-55d0713de746'),
  ('6e243cf1-3fe8-564c-998c-0311c675a113', '995879b0-5b84-5282-ac04-549923e83d7f'),
  ('2fb5b7b5-9664-5ec3-851e-01f12355e274', 'f0a09f99-03b4-546a-8e2b-341e4ce967a5'),
  ('0a87ac41-1258-5fd2-89f1-371361c8752b', '36822fe2-4ce9-5a73-86fe-6b5e584182e1'),
  ('5028ba27-4f7c-588d-8613-54bca3a3cbc8', '42543b84-b5d4-5053-bccc-7cbca8180994'),
  ('e9d241ab-73f6-515a-920a-1b512e69cc7e', 'aedb7e1f-4d4f-56c2-a598-6ca7dce1b016'),
  ('ccab0669-4843-5bb5-9872-b8504f615055', '2af8ebfb-951b-5719-bd75-700e0b434b64'),
  ('cde09514-6596-5266-a584-5c82b30ca41e', 'bbed532f-5140-547d-bd6f-c7a561b9bf7e'),
  ('e6d90c9d-b179-5cac-b0de-2595a08fd30c', 'b53ce97a-096b-54b6-90bc-1b17a884952f'),
  ('e58ae0ae-5e80-5967-8618-dcc6acab5eb2', 'f912d1e9-234c-5129-925d-da2b0822443d'),
  ('fa770575-2858-5616-81f2-b841fac5f6f5', '5d8fb2dd-0752-5333-98a6-ee84daf97717'),
  ('8873e077-60f8-59a2-a92a-c6d3a869a8db', 'a133ee06-99b1-5001-8acd-d95c5fa7a9f3'),
  ('6f1d0f1a-565f-572c-8641-e1535c77c612', '7ce01e32-4f12-5671-b176-d911da017510'),
  ('d98d4270-ac6d-57fc-a56f-0b43143cd780', '6f96a728-4159-5500-908c-ff3c51702632'),
  ('6d6f002a-14ff-5cc5-bcf6-12c23e4b988f', 'f912d1e9-234c-5129-925d-da2b0822443d'),
  ('6d6f002a-14ff-5cc5-bcf6-12c23e4b988f', '8c81e8f2-7c94-5d78-9108-b5b216d796f9'),
  ('6d6f002a-14ff-5cc5-bcf6-12c23e4b988f', '67ca0415-72d8-51ed-8d5b-d544595f5743'),
  ('6d6f002a-14ff-5cc5-bcf6-12c23e4b988f', '2af8ebfb-951b-5719-bd75-700e0b434b64'),
  ('6d6f002a-14ff-5cc5-bcf6-12c23e4b988f', 'b53ce97a-096b-54b6-90bc-1b17a884952f'),
  ('6d6f002a-14ff-5cc5-bcf6-12c23e4b988f', 'cee32758-182b-535b-a317-239284377c8a'),
  ('f6364fc0-66e2-5342-8abc-b0bd32c87569', 'b53ce97a-096b-54b6-90bc-1b17a884952f'),
  ('f6364fc0-66e2-5342-8abc-b0bd32c87569', '42543b84-b5d4-5053-bccc-7cbca8180994'),
  ('4c18ccea-1ff1-50d3-bd9d-6851adaa84e8', '5d8fb2dd-0752-5333-98a6-ee84daf97717'),
  ('4c18ccea-1ff1-50d3-bd9d-6851adaa84e8', 'f0a09f99-03b4-546a-8e2b-341e4ce967a5'),
  ('4c18ccea-1ff1-50d3-bd9d-6851adaa84e8', 'eb185220-4607-502d-bd24-55d0713de746'),
  ('91bcbefc-e07b-5d39-9ec9-5f8c193febd5', 'f912d1e9-234c-5129-925d-da2b0822443d'),
  ('06c71b60-b9a4-5e40-85d7-ecaf11503b14', '6f96a728-4159-5500-908c-ff3c51702632'),
  ('06c71b60-b9a4-5e40-85d7-ecaf11503b14', '7ce01e32-4f12-5671-b176-d911da017510'),
  ('e022bb73-45d9-5c68-8226-a3b1eae96cba', '2c96dde0-989c-5a8a-92f4-0b74433d4e0f'),
  ('da78db2f-c327-593f-ad84-c34e50c25c00', '2c96dde0-989c-5a8a-92f4-0b74433d4e0f'),
  ('da78db2f-c327-593f-ad84-c34e50c25c00', '8c81e8f2-7c94-5d78-9108-b5b216d796f9'),
  ('da78db2f-c327-593f-ad84-c34e50c25c00', 'aedb7e1f-4d4f-56c2-a598-6ca7dce1b016'),
  ('da78db2f-c327-593f-ad84-c34e50c25c00', '67ca0415-72d8-51ed-8d5b-d544595f5743'),
  ('da78db2f-c327-593f-ad84-c34e50c25c00', '2af8ebfb-951b-5719-bd75-700e0b434b64'),
  ('da78db2f-c327-593f-ad84-c34e50c25c00', 'f0a09f99-03b4-546a-8e2b-341e4ce967a5'),
  ('da78db2f-c327-593f-ad84-c34e50c25c00', 'a133ee06-99b1-5001-8acd-d95c5fa7a9f3'),
  ('4c69b965-9cf6-5334-abeb-15dab4f73c10', 'f0a09f99-03b4-546a-8e2b-341e4ce967a5'),
  ('4c69b965-9cf6-5334-abeb-15dab4f73c10', 'aedb7e1f-4d4f-56c2-a598-6ca7dce1b016'),
  ('4c69b965-9cf6-5334-abeb-15dab4f73c10', '2af8ebfb-951b-5719-bd75-700e0b434b64'),
  ('12aaf475-7284-545b-b684-022134a0d357', '5d8fb2dd-0752-5333-98a6-ee84daf97717'),
  ('12aaf475-7284-545b-b684-022134a0d357', '8c81e8f2-7c94-5d78-9108-b5b216d796f9'),
  ('0ddf29af-fda5-5268-932d-deb141288a68', 'b53ce97a-096b-54b6-90bc-1b17a884952f'),
  ('0ddf29af-fda5-5268-932d-deb141288a68', '8c81e8f2-7c94-5d78-9108-b5b216d796f9'),
  ('d8e0ee73-8512-5944-9ff7-f2092276cba6', '07392472-447e-5ead-857f-453071176c0a'),
  ('d8e0ee73-8512-5944-9ff7-f2092276cba6', 'b53ce97a-096b-54b6-90bc-1b17a884952f'),
  ('38c1990d-a848-57b0-9641-e82ac2bfba6c', '5723c6dc-2268-5c5e-bbde-26201442c5f7'),
  ('387f321d-440a-559a-8c28-3e7a3514e9d0', 'eb185220-4607-502d-bd24-55d0713de746'),
  ('387f321d-440a-559a-8c28-3e7a3514e9d0', 'b26f0ce7-9e7d-574d-a524-2e1b338c39a7'),
  ('bb6ff631-8821-5e06-a707-0c4a4516e891', '995879b0-5b84-5282-ac04-549923e83d7f'),
  ('bb6ff631-8821-5e06-a707-0c4a4516e891', 'bf3269fd-7edf-5397-aa33-6e3b69cd7e86'),
  ('bb6ff631-8821-5e06-a707-0c4a4516e891', '5d8fb2dd-0752-5333-98a6-ee84daf97717'),
  ('645635fd-bfec-5374-84ed-595757ada739', '913fc03f-7b70-5089-921f-24df0dca71b6'),
  ('645635fd-bfec-5374-84ed-595757ada739', '8c81e8f2-7c94-5d78-9108-b5b216d796f9'),
  ('645635fd-bfec-5374-84ed-595757ada739', '7ce01e32-4f12-5671-b176-d911da017510'),
  ('645635fd-bfec-5374-84ed-595757ada739', '3d80dfb5-c304-5df4-9635-3a7702c22685'),
  ('c32069ca-c9cc-5e24-aebd-c5e0cc870172', '5d8fb2dd-0752-5333-98a6-ee84daf97717'),
  ('c32069ca-c9cc-5e24-aebd-c5e0cc870172', '8c81e8f2-7c94-5d78-9108-b5b216d796f9'),
  ('c32069ca-c9cc-5e24-aebd-c5e0cc870172', 'eb185220-4607-502d-bd24-55d0713de746'),
  ('0539ed68-bd6f-5402-954e-c9e444dec2c3', '0d6e2567-1da0-5733-bfd4-a554fc7907b5'),
  ('0539ed68-bd6f-5402-954e-c9e444dec2c3', '5d8fb2dd-0752-5333-98a6-ee84daf97717'),
  ('dbf2438b-5fbe-5e6f-94e5-26c0780615dc', 'a133ee06-99b1-5001-8acd-d95c5fa7a9f3'),
  ('1ad3dbea-d80e-5e15-95f2-d0a9ce3fe7e4', '8c81e8f2-7c94-5d78-9108-b5b216d796f9'),
  ('36371947-208e-5cfc-bf91-dfe7efeb16e1', 'bcf9346e-137c-5ce9-b0c9-b9d816f75444'),
  ('f0dd4a4d-7008-5caf-90e8-1937df1cb275', 'a133ee06-99b1-5001-8acd-d95c5fa7a9f3'),
  ('f0dd4a4d-7008-5caf-90e8-1937df1cb275', 'bbed532f-5140-547d-bd6f-c7a561b9bf7e');

INSERT INTO kms.section_media (section_id, media_id, role) VALUES
  ('f6364fc0-66e2-5342-8abc-b0bd32c87569', '10ac7fb3-2e1f-542c-8265-2e147eeea3c7', 'photo'),
  ('4c18ccea-1ff1-50d3-bd9d-6851adaa84e8', 'b27c50ca-2e86-5624-b362-1322963c244d', 'photo');

-- Glossary: terms in three languages (Chinese machine-drafted) and aliases
INSERT INTO kms.glossary_terms (id, term_id, term_en, term_zh, definition_en, machine_kind, part_id) VALUES
  ('c92e059e-9b60-5338-90cd-71e9092ca7b3', 'Eye mark', 'Eye mark', '色标', 'Printed mark the sensor reads to cut and register the film', 'AUTOWRAP', NULL),
  ('0d01997e-5155-5ba0-8c84-4919bcb0939d', 'Chaining', 'Chaining', '连膜（未切断）', 'Film or sheets not fully cut', 'AUTOWRAP', 'eb185220-4607-502d-bd24-55d0713de746'),
  ('0a7c6f6e-f91d-5dba-ac46-678df32876f3', 'Pack open / open seal', 'Pack open', '开封', 'Side seal not closed', 'AUTOWRAP', 'b53ce97a-096b-54b6-90bc-1b17a884952f'),
  ('cce8f939-5df8-559f-8265-f2b257acf442', 'Brandchange', 'Brandchange', '换品牌/换规格', 'Changeover to another brand or SKU', 'AUTOWRAP', NULL),
  ('4682a95f-29b3-5c09-a995-554855bffc02', 'Shift phase / master phase', 'Shift phase', '相位', 'Timing of the transfer into the sealer', 'AUTOWRAP', NULL),
  ('0c66a866-b3d7-59f3-b5bb-4bdec8f09f44', 'Lock-out / tag-out (LOTO)', 'Lock-out / tag-out', '上锁挂牌', 'Isolate energy before touching the machine', 'AUTOWRAP', NULL),
  ('bf7f5d43-6705-58eb-a18c-ee1b4ef7c942', 'Main encoder', 'Main encoder', '主编码器', 'Position counter of the machine cycle; settings like Vacuum Start and Mid Send Start are entered as its reading', 'AUTOWRAP', NULL),
  ('68f6dc23-dd48-509d-a73b-9e2936ad6a9b', 'Off fold', 'Off fold', '折叠不良', 'Tissue folded crooked or wavy in the folding unit; such packs cannot seal', 'AUTOWRAP', NULL),
  ('bf2932a5-db57-5364-9566-e29cc59ad05a', 'Misalignment', 'Print misalignment', '印刷偏位', 'Print on the film is not in line with the pack', 'AUTOWRAP', NULL),
  ('5d07853e-361e-57f4-b45c-1ef35a9f693e', 'JOG', 'Jog', '点动', 'Move the machine slowly in small steps by button', 'AUTOWRAP', NULL),
  ('058065d6-7ca6-5018-a10c-36b68b612c30', 'Plastik nyangkut', 'Film sticking', '膜粘连', 'Film sticks to metal parts because of static', 'AUTOWRAP', 'bf3269fd-7edf-5397-aa33-6e3b69cd7e86'),
  ('8b676b54-c3ea-5c06-969e-8b363ffa4406', 'Camdisc', 'Camdisc', '凸轮盘', 'Cam disc that drives elevator, pusher, thumbfold and finger press in time', 'AUTOWRAP', '6f96a728-4159-5500-908c-ff3c51702632');

INSERT INTO kms.glossary_aliases (term_id, alias, language, origin) VALUES
  ('c92e059e-9b60-5338-90cd-71e9092ca7b3', 'eyemark', 'id', 'document'),
  ('0d01997e-5155-5ba0-8c84-4919bcb0939d', 'plastik chaining', 'id', 'document'),
  ('0d01997e-5155-5ba0-8c84-4919bcb0939d', 'tidak terpotong', 'id', 'curator'),
  ('0a7c6f6e-f91d-5dba-ac46-678df32876f3', 'open seal', 'en', 'document'),
  ('0a7c6f6e-f91d-5dba-ac46-678df32876f3', 'pack terbuka', 'id', 'curator'),
  ('cce8f939-5df8-559f-8265-f2b257acf442', 'ganti brand', 'id', 'curator'),
  ('4682a95f-29b3-5c09-a995-554855bffc02', 'master phase', 'en', 'document'),
  ('4682a95f-29b3-5c09-a995-554855bffc02', 'lift phase', 'en', 'document'),
  ('0c66a866-b3d7-59f3-b5bb-4bdec8f09f44', 'LOTO', 'en', 'curator'),
  ('0c66a866-b3d7-59f3-b5bb-4bdec8f09f44', 'lock out tag out', 'en', 'curator'),
  ('bf7f5d43-6705-58eb-a18c-ee1b4ef7c942', 'main encode', 'en', 'document'),
  ('bf7f5d43-6705-58eb-a18c-ee1b4ef7c942', 'MainEncode', 'en', 'document'),
  ('68f6dc23-dd48-509d-a73b-9e2936ad6a9b', 'melambai', 'id', 'document'),
  ('bf2932a5-db57-5364-9566-e29cc59ad05a', 'print miring', 'id', 'curator'),
  ('5d07853e-361e-57f4-b45c-1ef35a9f693e', 'inch', 'en', 'document'),
  ('058065d6-7ca6-5018-a10c-36b68b612c30', 'nyangkut', 'id', 'document'),
  ('058065d6-7ca6-5018-a10c-36b68b612c30', 'statis plastik', 'id', 'document'),
  ('8b676b54-c3ea-5c06-969e-8b363ffa4406', 'camdisk', 'id', 'document');

-- Procedures (steps follow the slides; the start-up adds a safety step that the deck does not state)
INSERT INTO kms.procedures (id, code, kind, title_id, title_en, machine_kind, model_id) VALUES ('d9e195e3-86cb-5e9f-a4ef-02415138d4db', 'AW-PROC-STARTUP', 'startup', 'Proses autowrapping (start up)', 'Autowrap start-up', 'AUTOWRAP', NULL);
INSERT INTO kms.procedure_steps (procedure_id, step_no, text_id, text_en, is_safety, part_id, source_section_id) VALUES
  ('d9e195e3-86cb-5e9f-a4ef-02415138d4db', 1, 'Nyalakan panel utama', 'Switch on the main panel', false, NULL, '6d6f002a-14ff-5cc5-bcf6-12c23e4b988f'),
  ('d9e195e3-86cb-5e9f-a4ef-02415138d4db', 2, 'Pasang Roll Plastik sesuai dengan spesifikasi produk', 'Mount the film roll to the product spec', false, NULL, '6d6f002a-14ff-5cc5-bcf6-12c23e4b988f'),
  ('d9e195e3-86cb-5e9f-a4ef-02415138d4db', 3, 'Pasang plastik mengikuti jalur Dancer Roll', 'Thread the film along the dancer roll path', false, 'f912d1e9-234c-5129-925d-da2b0822443d', '6d6f002a-14ff-5cc5-bcf6-12c23e4b988f'),
  ('d9e195e3-86cb-5e9f-a4ef-02415138d4db', 4, 'Gunakan tombol JOG untuk mensejajarkan plastik', 'Use JOG to align the film', false, NULL, '6d6f002a-14ff-5cc5-bcf6-12c23e4b988f'),
  ('d9e195e3-86cb-5e9f-a4ef-02415138d4db', 5, 'Cek kesesuaian length/membran plastik di parameter', 'Check film length/membrane in the parameters', false, NULL, '6d6f002a-14ff-5cc5-bcf6-12c23e4b988f'),
  ('d9e195e3-86cb-5e9f-a4ef-02415138d4db', 6, 'Perhatikan Eye mark sudah berada pada sensor Plastik', 'Check the eye mark sits on the film sensor', false, 'cee32758-182b-535b-a317-239284377c8a', '6d6f002a-14ff-5cc5-bcf6-12c23e4b988f'),
  ('d9e195e3-86cb-5e9f-a4ef-02415138d4db', 7, 'cek ketinggian Elevator sesuai dengan Produk', 'Check elevator height for the product', false, '8c81e8f2-7c94-5d78-9108-b5b216d796f9', '6d6f002a-14ff-5cc5-bcf6-12c23e4b988f'),
  ('d9e195e3-86cb-5e9f-a4ef-02415138d4db', 8, 'cek ketinggian Finger Press dan conveyor Mid Send', 'Check finger press and mid-send conveyor heights', false, 'f0a09f99-03b4-546a-8e2b-341e4ce967a5', '6d6f002a-14ff-5cc5-bcf6-12c23e4b988f'),
  ('d9e195e3-86cb-5e9f-a4ef-02415138d4db', 9, 'cek posisi elevator, pusher, dan finger agar pergerakannya seirama (kompak)', 'Check elevator, pusher and finger move in time', false, '67ca0415-72d8-51ed-8d5b-d544595f5743', '6d6f002a-14ff-5cc5-bcf6-12c23e4b988f'),
  ('d9e195e3-86cb-5e9f-a4ef-02415138d4db', 10, 'Atur lebar forming lipat sesuai dengan panjang/length produk', 'Set forming lipat width to the product length', false, '2af8ebfb-951b-5719-bd75-700e0b434b64', '6d6f002a-14ff-5cc5-bcf6-12c23e4b988f'),
  ('d9e195e3-86cb-5e9f-a4ef-02415138d4db', 11, 'Sesuaikan Sealing temperature dengan plastik yang digunakan', 'Set sealing temperature for the film in use', false, 'b53ce97a-096b-54b6-90bc-1b17a884952f', '6d6f002a-14ff-5cc5-bcf6-12c23e4b988f'),
  ('d9e195e3-86cb-5e9f-a4ef-02415138d4db', 12, 'Adjust lebar Conveyor Sealing sesuai dengan spesifikasi produk', 'Adjust sealing conveyor width to the product spec', false, 'b53ce97a-096b-54b6-90bc-1b17a884952f', '6d6f002a-14ff-5cc5-bcf6-12c23e4b988f'),
  ('d9e195e3-86cb-5e9f-a4ef-02415138d4db', 13, 'Mesin Running', 'Run the machine', false, NULL, '6d6f002a-14ff-5cc5-bcf6-12c23e4b988f'),
  ('d9e195e3-86cb-5e9f-a4ef-02415138d4db', 14, 'Cek Kualitas/performance hasil produk', 'Check pack quality', false, NULL, '6d6f002a-14ff-5cc5-bcf6-12c23e4b988f');
INSERT INTO kms.procedures (id, code, kind, title_id, title_en, machine_kind, model_id) VALUES ('274b5e17-eca5-5ca5-9ffb-08163375c518', 'AW-PROC-SHUTDOWN', 'shutdown', 'Shut down autowrapping', 'Autowrap shut-down', 'AUTOWRAP', '9ac5a4b7-912a-5e7e-92e0-556a6d84c393');
INSERT INTO kms.procedure_steps (procedure_id, step_no, text_id, text_en, is_safety, part_id, source_section_id) VALUES
  ('274b5e17-eca5-5ca5-9ffb-08163375c518', 1, 'Pastikan tidak ada lagi produk yang tersisa di dalam mesin wrapping', 'Make sure no product is left inside the wrapper', false, NULL, '2a62d2b7-0196-5475-8db6-b85a22608a96'),
  ('274b5e17-eca5-5ca5-9ffb-08163375c518', 2, 'Tekan Stop Button pada display', 'Press the Stop button on the display', false, NULL, '2a62d2b7-0196-5475-8db6-b85a22608a96'),
  ('274b5e17-eca5-5ca5-9ffb-08163375c518', 3, 'Putar ke kiri Power switch hingga posisi Off', 'Turn the power switch left to Off', false, NULL, '2a62d2b7-0196-5475-8db6-b85a22608a96');
INSERT INTO kms.procedures (id, code, kind, title_id, title_en, machine_kind, model_id) VALUES ('2c4bb25a-762f-597f-b822-28d3a0872d8a', 'AW-PROC-FILM-CHANGE', 'film_change', 'Pemasangan/penggantian plastik label', 'Film change', 'AUTOWRAP', NULL);
INSERT INTO kms.procedure_steps (procedure_id, step_no, text_id, text_en, is_safety, part_id, source_section_id) VALUES
  ('2c4bb25a-762f-597f-b822-28d3a0872d8a', 1, 'Pastikan spesifikasi plastik yang digunakan sudah sesuai', 'Check the new film matches the spec', false, NULL, '91bcbefc-e07b-5d39-9ec9-5f8c193febd5'),
  ('2c4bb25a-762f-597f-b822-28d3a0872d8a', 2, 'Potong plastik lama yang masih tersisa, dan sambung dengan plastik baru', 'Cut the remaining old film and join the new film', false, NULL, '91bcbefc-e07b-5d39-9ec9-5f8c193febd5'),
  ('2c4bb25a-762f-597f-b822-28d3a0872d8a', 3, 'Sambung dengan lakban berwarna agar plastik sambungan bisa dipisah menjadi waste di akhir proses wrapping', 'Join with coloured tape so the splice pack can be separated as waste', false, NULL, '91bcbefc-e07b-5d39-9ec9-5f8c193febd5'),
  ('2c4bb25a-762f-597f-b822-28d3a0872d8a', 4, 'Posisikan eye mark plastik lama dan plastik baru agar berhimpit di posisi yang sama', 'Overlap the eye marks of old and new film exactly', false, 'cee32758-182b-535b-a317-239284377c8a', '91bcbefc-e07b-5d39-9ec9-5f8c193febd5'),
  ('2c4bb25a-762f-597f-b822-28d3a0872d8a', 5, 'Pastikan posisi roll plastik baru sama dengan roll lama (tidak terbalik)', 'Mount the new roll the same way round as the old one', false, 'f912d1e9-234c-5129-925d-da2b0822443d', '91bcbefc-e07b-5d39-9ec9-5f8c193febd5');
INSERT INTO kms.procedures (id, code, kind, title_id, title_en, machine_kind, model_id) VALUES ('48b6d47e-03d4-5faa-8fa3-03a74b4be88e', 'AW-PROC-CAMDISC-TIMING', 'setting', 'Setting camdisk', 'Camdisc timing', 'AUTOWRAP', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79');
INSERT INTO kms.procedure_steps (procedure_id, step_no, text_id, text_en, is_safety, part_id, source_section_id) VALUES
  ('48b6d47e-03d4-5faa-8fa3-03a74b4be88e', 1, 'Pastikan mesin masih dalam posisi Off', 'Make sure the machine is Off', false, NULL, '06c71b60-b9a4-5e40-85d7-ecaf11503b14'),
  ('48b6d47e-03d4-5faa-8fa3-03a74b4be88e', 2, 'Putar roll manual sampai mesin bergerak perlahan', 'Turn the manual handroll so the machine moves slowly', false, '7ce01e32-4f12-5671-b176-d911da017510', '06c71b60-b9a4-5e40-85d7-ecaf11503b14'),
  ('48b6d47e-03d4-5faa-8fa3-03a74b4be88e', 3, 'Perhatikan bagian mana yang pergerakannya belum sinkron', 'Watch which part is out of sync', false, NULL, '06c71b60-b9a4-5e40-85d7-ecaf11503b14'),
  ('48b6d47e-03d4-5faa-8fa3-03a74b4be88e', 4, 'Kendurkan pengunci camdisk dengan kunci L 10 mm', 'Loosen the camdisc lock with a 10 mm L-key', false, '6f96a728-4159-5500-908c-ff3c51702632', '06c71b60-b9a4-5e40-85d7-ecaf11503b14'),
  ('48b6d47e-03d4-5faa-8fa3-03a74b4be88e', 5, 'Dorong piringan camdisc ke depan untuk mempercepat, tarik ke belakang untuk memperlambat', 'Push the disc forward to make it earlier, pull back to make it later', false, '6f96a728-4159-5500-908c-ff3c51702632', '06c71b60-b9a4-5e40-85d7-ecaf11503b14'),
  ('48b6d47e-03d4-5faa-8fa3-03a74b4be88e', 6, 'Kencangkan lagi baut pengunci', 'Re-tighten the lock bolt', false, NULL, '06c71b60-b9a4-5e40-85d7-ecaf11503b14');
INSERT INTO kms.procedures (id, code, kind, title_id, title_en, machine_kind, model_id) VALUES ('915f9be3-2903-5b37-b859-898ad86cd65a', 'AW-PROC-VACUUM-SETTING', 'setting', 'Setting vacuum', 'Vacuum start / stop setting', 'AUTOWRAP', NULL);
INSERT INTO kms.procedure_steps (procedure_id, step_no, text_id, text_en, is_safety, part_id, source_section_id) VALUES
  ('915f9be3-2903-5b37-b859-898ad86cd65a', 1, 'Vacuum Start: posisikan ujung tissue kurang lebih 10 cm sebelum ujung conveyor', 'Vacuum Start: jog until the tissue end is about 10 cm before the end of the conveyor', false, '5d8fb2dd-0752-5333-98a6-ee84daf97717', '12aaf475-7284-545b-b684-022134a0d357'),
  ('915f9be3-2903-5b37-b859-898ad86cd65a', 2, 'Cek angka main encoder dan masukkan pada Vacuum Start (angka lebih besar = plastik dan hisapan turun lebih cepat)', 'Read the main encoder and enter it as Vacuum Start (higher = film and suction drop earlier)', false, NULL, '12aaf475-7284-545b-b684-022134a0d357'),
  ('915f9be3-2903-5b37-b859-898ad86cd65a', 3, 'Vacuum Stop: posisikan tissue saat elevator naik sebagian (1) atau naik full (2)', 'Vacuum Stop: jog until the elevator is half up (1) or fully up (2)', false, '8c81e8f2-7c94-5d78-9108-b5b216d796f9', '12aaf475-7284-545b-b684-022134a0d357'),
  ('915f9be3-2903-5b37-b859-898ad86cd65a', 4, 'Cek angka main encoder dan masukkan pada Vacuum Stop (angka lebih besar = hisapan lebih lama)', 'Read the main encoder and enter it as Vacuum Stop (higher = suction lasts longer)', false, NULL, '12aaf475-7284-545b-b684-022134a0d357');

-- Recipe settings (names from the OK HMI, deck slides 42 and 46; Top1/Top2/Side meaning from slide 42)
INSERT INTO kms.recipe_settings (id, code, machine_kind, name_id, name_en, unit, part_id) VALUES
  ('cca42047-9ddf-576e-9c88-b0c0e390ad63', 'AW-SPEED', 'AUTOWRAP', 'Kecepatan mesin', 'Machine speed', 'pack/min', NULL),
  ('3d632fce-f583-5cb0-8cac-d516c0c198a7', 'AW-LENGTH', 'AUTOWRAP', 'Panjang potongan plastik', 'Film cut length', 'mm', 'eb185220-4607-502d-bd24-55d0713de746'),
  ('678f9432-c84c-5802-84c1-c33149ec493a', 'AW-TEMP-CROSS', 'AUTOWRAP', 'Suhu cross seal', 'Cross seal temperature', 'degC', '42543b84-b5d4-5053-bccc-7cbca8180994'),
  ('b053bced-2401-57e2-91e3-ce981b263a8b', 'AW-TEMP-SIDE-L', 'AUTOWRAP', 'Suhu seal samping kiri', 'Left side seal temperature', 'degC', 'b53ce97a-096b-54b6-90bc-1b17a884952f'),
  ('c770f6f1-f9d9-5742-9537-c56a3581e7d7', 'AW-TEMP-SIDE-R', 'AUTOWRAP', 'Suhu seal samping kanan', 'Right side seal temperature', 'degC', 'b53ce97a-096b-54b6-90bc-1b17a884952f'),
  ('9bf9a42d-1dc8-52c1-b1e2-ce2bb42c8937', 'AW-VAC-START', 'AUTOWRAP', 'Vacuum start', 'Vacuum start', 'encoder', '5d8fb2dd-0752-5333-98a6-ee84daf97717'),
  ('a5f6fd98-0d1d-5c75-aa7a-6e2ec433b381', 'AW-VAC-STOP', 'AUTOWRAP', 'Vacuum stop', 'Vacuum stop', 'encoder', '5d8fb2dd-0752-5333-98a6-ee84daf97717'),
  ('c04b5dd4-b50e-521a-a874-bc2bdce1286f', 'AW-MOREPACK-START', 'AUTOWRAP', 'More pack start', 'More pack start', 'encoder', '913fc03f-7b70-5089-921f-24df0dca71b6'),
  ('2ac718ed-afea-5e87-94e3-5ac6c66628f1', 'AW-MOREPACK-STOP', 'AUTOWRAP', 'More pack stop', 'More pack stop', 'encoder', '913fc03f-7b70-5089-921f-24df0dca71b6'),
  ('7fbbe7f7-b119-5ff0-b977-4ae48b6555bd', 'AW-CUT-JOG-FREQ', 'AUTOWRAP', 'Frekuensi jog cutting', 'Cutter jog frequency', '-', 'eb185220-4607-502d-bd24-55d0713de746'),
  ('df77756d-0910-509a-bafd-9196949d905f', 'AW-FILM-JOG-FREQ', 'AUTOWRAP', 'Frekuensi jog plastik', 'Film jog frequency', '-', 'f912d1e9-234c-5129-925d-da2b0822443d'),
  ('7206e011-0ebb-5536-8fc2-87df041ad441', 'AW-MIDSEND-RATIO', 'AUTOWRAP', 'Rasio mid send', 'Mid-send ratio', '-', 'f0a09f99-03b4-546a-8e2b-341e4ce967a5'),
  ('eb7a462e-6434-5781-92dd-50cee617fdf4', 'AW-MIDSEND-START', 'AUTOWRAP', 'Mid send start', 'Mid-send start', 'encoder', 'f0a09f99-03b4-546a-8e2b-341e4ce967a5'),
  ('cf27af4f-5250-5028-955c-5de809b4bdfc', 'AW-MIDSEND-STOP', 'AUTOWRAP', 'Mid send stop', 'Mid-send stop', 'encoder', 'f0a09f99-03b4-546a-8e2b-341e4ce967a5');
INSERT INTO kms.recipe_setting_labels (setting_id, model_id, hmi_label, hmi_screen) VALUES
  ('cca42047-9ddf-576e-9c88-b0c0e390ad63', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'Speed', 'Normal'),
  ('3d632fce-f583-5cb0-8cac-d516c0c198a7', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'length', 'Normal'),
  ('678f9432-c84c-5802-84c1-c33149ec493a', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'Side', 'Normal'),
  ('b053bced-2401-57e2-91e3-ce981b263a8b', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'Top1', 'Normal'),
  ('c770f6f1-f9d9-5742-9537-c56a3581e7d7', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'Top2', 'Normal'),
  ('9bf9a42d-1dc8-52c1-b1e2-ce2bb42c8937', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'Vaccuum', 'User'),
  ('a5f6fd98-0d1d-5c75-aa7a-6e2ec433b381', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'VacuumStop', 'User'),
  ('c04b5dd4-b50e-521a-a874-bc2bdce1286f', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'MorePackStart', 'User'),
  ('2ac718ed-afea-5e87-94e3-5ac6c66628f1', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'MorePackStop', 'User'),
  ('7fbbe7f7-b119-5ff0-b977-4ae48b6555bd', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'CutJogFreq', 'User'),
  ('df77756d-0910-509a-bafd-9196949d905f', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'FilmJogFreq', 'User'),
  ('7206e011-0ebb-5536-8fc2-87df041ad441', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'MidSendRatio', 'User'),
  ('eb7a462e-6434-5781-92dd-50cee617fdf4', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'MidSendStart', 'User'),
  ('cf27af4f-5250-5028-955c-5de809b4bdfc', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 'MidSendStop', 'User');

-- Recipe values: what the OK HMI photos show (unit marked "B", product not stated).
-- Confidence stays 'unknown' until an engineer confirms them: a photo of a running
-- machine is not an OEM spec and not a confirmed good run.
INSERT INTO kms.recipe_values (id, setting_id, machine_kind, model_id, value_num, confidence, value_source, source_section_id, source_slide, note) VALUES
  ('c40014a0-f781-5fc8-8843-9fa7dcf6c5cf', 'cca42047-9ddf-576e-9c88-b0c0e390ad63', 'AUTOWRAP', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 53, 'unknown', 'hmi_photo', 'f6364fc0-66e2-5342-8abc-b0bd32c87569', 42, 'Read from the HMI photo in the training deck (unit marked "B"); product and film not stated. A note under the HMI says display speed 40 = actual 37 (gap 3).'),
  ('7f4c542b-7ce9-5e0e-8fab-26602472dd90', '3d632fce-f583-5cb0-8cac-d516c0c198a7', 'AUTOWRAP', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 350, 'unknown', 'hmi_photo', 'f6364fc0-66e2-5342-8abc-b0bd32c87569', 42, 'Read from the HMI photo in the training deck (unit marked "B"); product and film not stated.'),
  ('8d3afda5-49a5-5757-a263-c02a597cc61f', '678f9432-c84c-5802-84c1-c33149ec493a', 'AUTOWRAP', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 137, 'unknown', 'hmi_photo', 'f6364fc0-66e2-5342-8abc-b0bd32c87569', 42, 'Read from the HMI photo in the training deck (unit marked "B"); product and film not stated. The stage-1 demo labelled this photo New OK; the slide header says OK, kept as OK.'),
  ('c66f4294-0f0d-5ed3-8fff-63d5d4d55c2b', 'b053bced-2401-57e2-91e3-ce981b263a8b', 'AUTOWRAP', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 142, 'unknown', 'hmi_photo', 'f6364fc0-66e2-5342-8abc-b0bd32c87569', 42, 'Read from the HMI photo in the training deck (unit marked "B"); product and film not stated. The stage-1 demo labelled this photo New OK; the slide header says OK, kept as OK.'),
  ('0f6efff6-03f9-5e98-91aa-b691f50ffc38', 'c770f6f1-f9d9-5742-9537-c56a3581e7d7', 'AUTOWRAP', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 150, 'unknown', 'hmi_photo', 'f6364fc0-66e2-5342-8abc-b0bd32c87569', 42, 'Read from the HMI photo in the training deck (unit marked "B"); product and film not stated. The stage-1 demo labelled this photo New OK; the slide header says OK, kept as OK.'),
  ('363efdf7-17c2-5d0c-ac80-26819bddd81c', '9bf9a42d-1dc8-52c1-b1e2-ce2bb42c8937', 'AUTOWRAP', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 160, 'unknown', 'hmi_photo', '4c18ccea-1ff1-50d3-bd9d-6851adaa84e8', 46, 'Read from the HMI photo in the training deck (unit marked "B"); product and film not stated.'),
  ('a7da160a-5b08-5b0c-8126-a9a79a23a6ed', 'a5f6fd98-0d1d-5c75-aa7a-6e2ec433b381', 'AUTOWRAP', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 300, 'unknown', 'hmi_photo', '4c18ccea-1ff1-50d3-bd9d-6851adaa84e8', 46, 'Read from the HMI photo in the training deck (unit marked "B"); product and film not stated.'),
  ('69f7a10c-0868-51dc-bb10-d8c417a79d7e', 'c04b5dd4-b50e-521a-a874-bc2bdce1286f', 'AUTOWRAP', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 65, 'unknown', 'hmi_photo', '4c18ccea-1ff1-50d3-bd9d-6851adaa84e8', 46, 'Read from the HMI photo in the training deck (unit marked "B"); product and film not stated.'),
  ('968fd881-0bf9-5156-acc8-c6495c21e8d4', '2ac718ed-afea-5e87-94e3-5ac6c66628f1', 'AUTOWRAP', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 165, 'unknown', 'hmi_photo', '4c18ccea-1ff1-50d3-bd9d-6851adaa84e8', 46, 'Read from the HMI photo in the training deck (unit marked "B"); product and film not stated.'),
  ('3c666c77-d91b-515d-9828-d0b5d672fbfc', '7fbbe7f7-b119-5ff0-b977-4ae48b6555bd', 'AUTOWRAP', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 120, 'unknown', 'hmi_photo', '4c18ccea-1ff1-50d3-bd9d-6851adaa84e8', 46, 'Read from the HMI photo in the training deck (unit marked "B"); product and film not stated.'),
  ('13087e01-41a7-5236-bd9f-ba816a70b024', 'df77756d-0910-509a-bafd-9196949d905f', 'AUTOWRAP', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 360, 'unknown', 'hmi_photo', '4c18ccea-1ff1-50d3-bd9d-6851adaa84e8', 46, 'Read from the HMI photo in the training deck (unit marked "B"); product and film not stated.'),
  ('a6bbd9f3-245b-561e-8566-5119ef8e254e', '7206e011-0ebb-5536-8fc2-87df041ad441', 'AUTOWRAP', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 620, 'unknown', 'hmi_photo', '4c18ccea-1ff1-50d3-bd9d-6851adaa84e8', 46, 'Read from the HMI photo in the training deck (unit marked "B"); product and film not stated.'),
  ('735d74cf-eb4d-5097-9ea6-c6d6684689a0', 'eb7a462e-6434-5781-92dd-50cee617fdf4', 'AUTOWRAP', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 18, 'unknown', 'hmi_photo', '4c18ccea-1ff1-50d3-bd9d-6851adaa84e8', 46, 'Read from the HMI photo in the training deck (unit marked "B"); product and film not stated.'),
  ('79fb0a1f-af28-5e4f-adf2-04061c9e32e3', 'cf27af4f-5250-5028-955c-5de809b4bdfc', 'AUTOWRAP', 'b31bea2e-9daa-54c3-bdff-c4072c45cb79', 80, 'unknown', 'hmi_photo', '4c18ccea-1ff1-50d3-bd9d-6851adaa84e8', 46, 'Read from the HMI photo in the training deck (unit marked "B"); product and film not stated.');
-- No value known yet for the other models: rows say so instead of guessing.
INSERT INTO kms.recipe_values (id, setting_id, machine_kind, model_id, confidence, value_source, note) VALUES
  ('dfa8e190-8587-59ae-b03a-d55fd2145215', 'b053bced-2401-57e2-91e3-ce981b263a8b', 'AUTOWRAP', '9ac5a4b7-912a-5e7e-92e0-556a6d84c393', 'unknown', 'training_deck', 'Not in the deck. Needs the New OK manual or an engineer.'),
  ('585c28f3-01da-5d42-88ea-ca5517493086', 'b053bced-2401-57e2-91e3-ce981b263a8b', 'AUTOWRAP', '63c9a366-b4d4-5c69-a0be-caa317e1c320', 'unknown', 'training_deck', 'Not in the deck. Needs the Chenrong manual or an engineer.');

-- Defect codes from the deck's troubleshooting section (slides 99-113). Chinese machine-drafted.
INSERT INTO kms.defect_codes (id, code, machine_kind, part_id, name_id, name_en, name_zh, is_breakdown, source_section_id) VALUES
  ('4ab04a63-f9ec-50ed-a213-b74e6cf0d9ab', 'AW-SEAL-01', 'AUTOWRAP', 'b53ce97a-096b-54b6-90bc-1b17a884952f', 'Pack open (seal samping)', 'Pack open at the side seal', '侧封开口', false, '0ddf29af-fda5-5268-932d-deb141288a68'),
  ('c89769fd-5071-5ea8-827c-ceb480035370', 'AW-CUT-01', 'AUTOWRAP', 'eb185220-4607-502d-bd24-55d0713de746', 'Plastik chaining', 'Film chaining (not fully cut)', '连膜', false, '387f321d-440a-559a-8c28-3e7a3514e9d0'),
  ('b67fb05e-c6ee-5ad0-a8ab-267cc229b4be', 'AW-FILM-01', 'AUTOWRAP', '995879b0-5b84-5282-ac04-549923e83d7f', 'Plastik nyangkut', 'Film sticking', '膜粘连', false, 'bb6ff631-8821-5e06-a707-0c4a4516e891'),
  ('c3890595-8a42-515c-94c5-9b1452400e40', 'AW-JAM-01', 'AUTOWRAP', '913fc03f-7b70-5089-921f-24df0dca71b6', 'Tissue overload di conveyor finger', 'Overload / double pack at the finger conveyor', '拨指输送堵包', true, '645635fd-bfec-5374-84ed-595757ada739'),
  ('979ab980-0d65-5b30-b182-57f028c692e8', 'AW-WRAP-01', 'AUTOWRAP', '5d8fb2dd-0752-5333-98a6-ee84daf97717', 'Autopacking gagal', 'Wrap fails (autopacking)', '包装失败', false, 'c32069ca-c9cc-5e24-aebd-c5e0cc870172'),
  ('b202a96c-d147-5d35-8164-eee4dcb88248', 'AW-PRINT-01', 'AUTOWRAP', '0d6e2567-1da0-5733-bfd4-a554fc7907b5', 'Misalignment printing', 'Print misalignment', '印刷偏位', false, '553db23c-3452-5709-9296-b93692d76fa4'),
  ('154075f3-59fc-5244-a83b-8fd1730f0aca', 'AW-SHAPE-01', 'AUTOWRAP', '8c81e8f2-7c94-5d78-9108-b5b216d796f9', 'Pack kemasan tidak simetris/kotak', 'Pack not square', '包形不正', false, '1ad3dbea-d80e-5e15-95f2-d0a9ce3fe7e4'),
  ('687b9341-dabb-5c9d-b83a-5a4b2d73d4ea', 'AW-PERF-01', 'AUTOWRAP', 'bcf9346e-137c-5ce9-b0c9-b9d816f75444', 'Perforasi sulit dibuka', 'Perforation hard to open', '易撕线难撕', false, '36371947-208e-5cfc-bf91-dfe7efeb16e1'),
  ('fab57356-f989-5e39-a2b2-01aa152821fa', 'AW-PERF-02', 'AUTOWRAP', 'bcf9346e-137c-5ce9-b0c9-b9d816f75444', 'Perforasi mudah putus/terbuka', 'Perforation opens too easily', '易撕线易断', false, '36371947-208e-5cfc-bf91-dfe7efeb16e1'),
  ('e2391cc9-0c37-5575-ad1f-0aaa98a2011b', 'AW-PRINT-02', 'AUTOWRAP', 'a133ee06-99b1-5001-8acd-d95c5fa7a9f3', 'Printing tidak centre', 'Print not centred', '印刷不居中', false, 'f0dd4a4d-7008-5caf-90e8-1937df1cb275');

-- Troubleshooting trees, built from the cause/fix tables. Safety first; order = deck order.
INSERT INTO kms.trees (id, defect_code_id, title_id, title_en) VALUES ('9ca0b5d7-75fb-5ea7-ba4d-37d6621a7b8b', '4ab04a63-f9ec-50ed-a213-b74e6cf0d9ab', 'Pack open di seal samping', 'Pack open at the side seal');
INSERT INTO kms.tree_nodes (id, tree_id, node_key, parent_node_id, branch, seq, node_type, text_id, text_en, part_id, source_section_id, needs_engineering) VALUES
  ('f65c1e8f-4d26-5906-968f-2b1262fa994e', '9ca0b5d7-75fb-5ea7-ba4d-37d6621a7b8b', 'safety', NULL, 'next', 1, 'safety', 'Hentikan mesin sebelum menyentuh area heater. Heater panas.', 'Stop the machine before reaching into the heater area. Heaters are hot.', 'b53ce97a-096b-54b6-90bc-1b17a884952f', NULL, false),
  ('dc5d7cb8-f47b-56d3-b028-6ac4820eabd9', '9ca0b5d7-75fb-5ea7-ba4d-37d6621a7b8b', 'check_log', 'f65c1e8f-4d26-5906-968f-2b1262fa994e', 'next', 2, 'check', 'Apakah tissue dari folding off fold / melambai?', 'Is the tissue from folding off-fold or wavy?', '5723c6dc-2268-5c5e-bbde-26201442c5f7', '38c1990d-a848-57b0-9641-e82ac2bfba6c', false),
  ('f0c59255-1665-593c-82d3-57569edcd7e5', '9ca0b5d7-75fb-5ea7-ba4d-37d6621a7b8b', 'fix_log', 'dc5d7cb8-f47b-56d3-b028-6ac4820eabd9', 'yes', 3, 'fix', 'Buang bagian reject, kembalikan pack bagus ke conveyor untuk dibungkus ulang.', 'Remove the reject part and put good packs back on the conveyor to be wrapped again.', '5723c6dc-2268-5c5e-bbde-26201442c5f7', '38c1990d-a848-57b0-9641-e82ac2bfba6c', false),
  ('2328cea5-f079-5e5a-8516-4e6fabc1d610', '9ca0b5d7-75fb-5ea7-ba4d-37d6621a7b8b', 'check_phase', 'dc5d7cb8-f47b-56d3-b028-6ac4820eabd9', 'no', 4, 'check', 'Putar lift elevator manual: apakah lift phase lebih rendah dari plat transfer?', 'Turn the lift by hand: is the lift phase lower than the transfer plate?', '8c81e8f2-7c94-5d78-9108-b5b216d796f9', '0ddf29af-fda5-5268-932d-deb141288a68', false),
  ('fe67b0db-63a7-5305-8995-58e497780383', '9ca0b5d7-75fb-5ea7-ba4d-37d6621a7b8b', 'fix_phase', '2328cea5-f079-5e5a-8516-4e6fabc1d610', 'yes', 5, 'fix', 'Naikkan parameter shift phase sampai lift lebih tinggi dari plat transfer.', 'Raise the shift phase parameter until the lift is higher than the transfer plate.', '8c81e8f2-7c94-5d78-9108-b5b216d796f9', '0ddf29af-fda5-5268-932d-deb141288a68', false),
  ('e1c4c17c-c3c6-5696-b0e1-29c49a714a89', '9ca0b5d7-75fb-5ea7-ba4d-37d6621a7b8b', 'check_roller', '2328cea5-f079-5e5a-8516-4e6fabc1d610', 'no', 6, 'check', 'Apakah roller sealing belt macet / bearing berbunyi?', 'Is the sealing belt roller jammed or its bearing noisy?', '07392472-447e-5ead-857f-453071176c0a', 'd8e0ee73-8512-5944-9ff7-f2092276cba6', false),
  ('bb254503-36be-5da0-b409-4af95acc468d', '9ca0b5d7-75fb-5ea7-ba4d-37d6621a7b8b', 'call_eng', 'e1c4c17c-c3c6-5696-b0e1-29c49a714a89', 'yes', 7, 'call_mechanic', 'Bearing abnormal/pecah: hubungi tim Engineering untuk ganti bearing.', 'Bearing abnormal or broken: call Engineering to replace it.', '07392472-447e-5ead-857f-453071176c0a', 'd8e0ee73-8512-5944-9ff7-f2092276cba6', true),
  ('0beb6fb8-8040-5e58-be15-8bb1c98f507e', '9ca0b5d7-75fb-5ea7-ba4d-37d6621a7b8b', 'not_listed', 'e1c4c17c-c3c6-5696-b0e1-29c49a714a89', 'no', 8, 'call_mechanic', 'Penyebab tidak ada di materi. Hubungi mekanik.', 'Cause not in the material. Call the mechanic.', NULL, NULL, false);

INSERT INTO kms.trees (id, defect_code_id, title_id, title_en) VALUES ('c6659f94-2915-5607-a397-71edc7695541', 'c89769fd-5071-5ea8-827c-ceb480035370', 'Plastik chaining', 'Film chaining');
INSERT INTO kms.tree_nodes (id, tree_id, node_key, parent_node_id, branch, seq, node_type, text_id, text_en, part_id, source_section_id, needs_engineering) VALUES
  ('a3e77c28-647c-5b0c-8b6e-e8216c6b19de', 'c6659f94-2915-5607-a397-71edc7695541', 'safety', NULL, 'next', 1, 'safety', 'Matikan mesin (LOTO) sebelum menyentuh pisau.', 'Machine off (LOTO) before touching the knives.', 'eb185220-4607-502d-bd24-55d0713de746', NULL, false),
  ('a903cdf9-cc8a-5577-9cfb-ab55cab76671', 'c6659f94-2915-5607-a397-71edc7695541', 'mark', 'a3e77c28-647c-5b0c-8b6e-e8216c6b19de', 'next', 2, 'check', 'Tandai posisi chaining pada plastik.', 'Mark where on the film the chaining happens.', 'eb185220-4607-502d-bd24-55d0713de746', '387f321d-440a-559a-8c28-3e7a3514e9d0', false),
  ('c7f2b195-e31f-5cca-b750-974b51a2fd0c', 'c6659f94-2915-5607-a397-71edc7695541', 'adjust_fixed', 'a903cdf9-cc8a-5577-9cfb-ab55cab76671', 'next', 3, 'fix', 'Adjust fixed knife dengan kunci L5 dan kunci pas 10 mm.', 'Adjust the fixed knife with L-key 5 and a 10 mm spanner.', 'b26f0ce7-9e7d-574d-a524-2e1b338c39a7', '387f321d-440a-559a-8c28-3e7a3514e9d0', false),
  ('1699037c-3238-5aac-8590-a93119b09211', 'c6659f94-2915-5607-a397-71edc7695541', 'still', 'c7f2b195-e31f-5cca-b750-974b51a2fd0c', 'next', 4, 'check', 'Masih chaining?', 'Still chaining?', 'eb185220-4607-502d-bd24-55d0713de746', '387f321d-440a-559a-8c28-3e7a3514e9d0', false),
  ('30ef0735-e532-5e50-aea6-8b7241b9ff22', 'c6659f94-2915-5607-a397-71edc7695541', 'flip', '1699037c-3238-5aac-8590-a93119b09211', 'yes', 5, 'fix', 'Balik pisau ke sisi baru; ganti pisau jika semua sisi aus (New OK: empat sisi).', 'Flip the knife to a fresh edge; replace it when all edges are worn (New OK has four).', 'eb185220-4607-502d-bd24-55d0713de746', '387f321d-440a-559a-8c28-3e7a3514e9d0', false),
  ('647427ac-07a4-5e45-b1a9-2f497158c45d', 'c6659f94-2915-5607-a397-71edc7695541', 'done', '1699037c-3238-5aac-8590-a93119b09211', 'no', 6, 'end', 'Selesai. Catat hasil.', 'Done. Record the outcome.', NULL, NULL, false);

INSERT INTO kms.trees (id, defect_code_id, title_id, title_en) VALUES ('752182cf-3cc6-527f-8797-c515a3990c10', 'c3890595-8a42-515c-94c5-9b1452400e40', 'Tissue overload di conveyor finger', 'Overload at the finger conveyor');
INSERT INTO kms.tree_nodes (id, tree_id, node_key, parent_node_id, branch, seq, node_type, text_id, text_en, part_id, source_section_id, needs_engineering) VALUES
  ('830e6f86-ba54-5a72-9264-dc653d03f5eb', '752182cf-3cc6-527f-8797-c515a3990c10', 'loto', NULL, 'next', 1, 'safety', 'Breakdown: stop mesin dan pasang LOTO sebelum mengambil tissue yang terjepit.', 'Breakdown: stop the machine and apply LOTO before freeing trapped tissue.', '913fc03f-7b70-5089-921f-24df0dca71b6', NULL, false),
  ('d85453da-5981-5d94-b575-9afbfbe638ca', '752182cf-3cc6-527f-8797-c515a3990c10', 'free', '830e6f86-ba54-5a72-9264-dc653d03f5eb', 'next', 2, 'fix', 'OK/Chenrong: putar handroll manual untuk mengambil tissue yang terjepit. New OK: manual testing, backward, lalu reset.', 'OK/Chenrong: turn the handroll to free the trapped tissue. New OK: manual testing, backward, then reset.', '7ce01e32-4f12-5671-b176-d911da017510', '645635fd-bfec-5374-84ed-595757ada739', false),
  ('78238013-8a4d-59d3-9a1f-35d12d34d1ed', '752182cf-3cc6-527f-8797-c515a3990c10', 'check_sync', 'd85453da-5981-5d94-b575-9afbfbe638ca', 'next', 3, 'check', 'Apakah gerakan finger sinkron dengan lifter/elevator?', 'Do the fingers move in time with the lifter/elevator?', '8c81e8f2-7c94-5d78-9108-b5b216d796f9', '645635fd-bfec-5374-84ed-595757ada739', false),
  ('c0e5f47f-c1b4-57fb-b7b9-7b5770fc0bfc', '752182cf-3cc6-527f-8797-c515a3990c10', 'check_sensor', '78238013-8a4d-59d3-9a1f-35d12d34d1ed', 'yes', 4, 'check', 'Cek sensor outfeed finger (elektrikal): kurang sensitif?', 'Check the outfeed finger sensor (electrical): is it weak?', '3d80dfb5-c304-5df4-9635-3a7702c22685', '645635fd-bfec-5374-84ed-595757ada739', false),
  ('06919606-bffb-51ff-b944-f12e0dcb1cea', '752182cf-3cc6-527f-8797-c515a3990c10', 'call_elec', 'c0e5f47f-c1b4-57fb-b7b9-7b5770fc0bfc', 'yes', 5, 'call_mechanic', 'Hubungi teknisi elektrik untuk sensor outfeed finger.', 'Call the electrical technician for the outfeed finger sensor.', '3d80dfb5-c304-5df4-9635-3a7702c22685', '645635fd-bfec-5374-84ed-595757ada739', true),
  ('ba556d33-004e-5ed2-a73a-f9270890789d', '752182cf-3cc6-527f-8797-c515a3990c10', 'timing', '78238013-8a4d-59d3-9a1f-35d12d34d1ed', 'no', 6, 'fix', 'Setel timing finger dan elevator (lihat prosedur camdisc).', 'Set finger and elevator timing (see the camdisc procedure).', '6f96a728-4159-5500-908c-ff3c51702632', '06c71b60-b9a4-5e40-85d7-ecaf11503b14', false);

-- A first lesson and two quiz items (stage 2 shape, drafted from the deck)
INSERT INTO kms.lessons (id, code, machine_kind, title_id, title_en, outline_en, duration_min) VALUES
  ('78d592d8-d571-5451-9347-f93fde330c00', 'AW-LESSON-EQUIPMENT', 'AUTOWRAP', 'Bagian-bagian mesin autowrapping', 'Autowrap machine parts',
   'Follow the pack through the nine process steps and name each part on the way.', 45);
INSERT INTO kms.lesson_items (lesson_id, seq, section_id, part_id) VALUES
  ('78d592d8-d571-5451-9347-f93fde330c00', 1, '36a75892-abcb-5a5e-b93a-257ae96ded20', '5723c6dc-2268-5c5e-bbde-26201442c5f7'),
  ('78d592d8-d571-5451-9347-f93fde330c00', 2, '36a75892-abcb-5a5e-b93a-257ae96ded20', '8627b49d-1d49-5759-9d82-e0dc3594f1b1'),
  ('78d592d8-d571-5451-9347-f93fde330c00', 3, 'd1453b41-f652-5a25-b246-0395925115e1', '2c96dde0-989c-5a8a-92f4-0b74433d4e0f'),
  ('78d592d8-d571-5451-9347-f93fde330c00', 4, '97a1fdc2-0295-54a9-a7c3-ddd1ca2ac93a', '913fc03f-7b70-5089-921f-24df0dca71b6'),
  ('78d592d8-d571-5451-9347-f93fde330c00', 5, 'e8eb87ee-b589-5b5b-a13a-10afbf99fcba', '9458e386-fd6e-52f2-ba90-72fbf0918a63'),
  ('78d592d8-d571-5451-9347-f93fde330c00', 6, '448a483a-b29b-5401-9c10-047dd91ed6e5', '8c81e8f2-7c94-5d78-9108-b5b216d796f9'),
  ('78d592d8-d571-5451-9347-f93fde330c00', 7, '455f860a-bb5b-51ad-a250-0ff6afcc9c74', '67ca0415-72d8-51ed-8d5b-d544595f5743'),
  ('78d592d8-d571-5451-9347-f93fde330c00', 8, '7251c14c-5e44-5f23-b768-69f405821644', 'bcf9346e-137c-5ce9-b0c9-b9d816f75444'),
  ('78d592d8-d571-5451-9347-f93fde330c00', 9, '274e70ee-e07d-5f87-8f7d-a03241d9547f', 'eb185220-4607-502d-bd24-55d0713de746'),
  ('78d592d8-d571-5451-9347-f93fde330c00', 10, '6e243cf1-3fe8-564c-998c-0311c675a113', '995879b0-5b84-5282-ac04-549923e83d7f'),
  ('78d592d8-d571-5451-9347-f93fde330c00', 11, '2fb5b7b5-9664-5ec3-851e-01f12355e274', 'f0a09f99-03b4-546a-8e2b-341e4ce967a5'),
  ('78d592d8-d571-5451-9347-f93fde330c00', 12, '0a87ac41-1258-5fd2-89f1-371361c8752b', '36822fe2-4ce9-5a73-86fe-6b5e584182e1'),
  ('78d592d8-d571-5451-9347-f93fde330c00', 13, '5028ba27-4f7c-588d-8613-54bca3a3cbc8', '42543b84-b5d4-5053-bccc-7cbca8180994'),
  ('78d592d8-d571-5451-9347-f93fde330c00', 14, 'e9d241ab-73f6-515a-920a-1b512e69cc7e', 'aedb7e1f-4d4f-56c2-a598-6ca7dce1b016'),
  ('78d592d8-d571-5451-9347-f93fde330c00', 15, 'ccab0669-4843-5bb5-9872-b8504f615055', '2af8ebfb-951b-5719-bd75-700e0b434b64'),
  ('78d592d8-d571-5451-9347-f93fde330c00', 16, 'cde09514-6596-5266-a584-5c82b30ca41e', 'bbed532f-5140-547d-bd6f-c7a561b9bf7e'),
  ('78d592d8-d571-5451-9347-f93fde330c00', 17, 'e6d90c9d-b179-5cac-b0de-2595a08fd30c', 'b53ce97a-096b-54b6-90bc-1b17a884952f'),
  ('78d592d8-d571-5451-9347-f93fde330c00', 18, 'e58ae0ae-5e80-5967-8618-dcc6acab5eb2', 'f912d1e9-234c-5129-925d-da2b0822443d'),
  ('78d592d8-d571-5451-9347-f93fde330c00', 19, 'fa770575-2858-5616-81f2-b841fac5f6f5', '5d8fb2dd-0752-5333-98a6-ee84daf97717'),
  ('78d592d8-d571-5451-9347-f93fde330c00', 20, '8873e077-60f8-59a2-a92a-c6d3a869a8db', 'a133ee06-99b1-5001-8acd-d95c5fa7a9f3'),
  ('78d592d8-d571-5451-9347-f93fde330c00', 21, '6f1d0f1a-565f-572c-8641-e1535c77c612', '7ce01e32-4f12-5671-b176-d911da017510'),
  ('78d592d8-d571-5451-9347-f93fde330c00', 22, 'd98d4270-ac6d-57fc-a56f-0b43143cd780', '6f96a728-4159-5500-908c-ff3c51702632');
INSERT INTO kms.quiz_questions (code, lesson_id, kind, prompt_id, prompt_en, options, correct, explanation_en, part_id, section_id) VALUES
  ('AW-QZ-001', '78d592d8-d571-5451-9347-f93fde330c00', 'single_choice', 'Bagian mana yang mengatur tension plastik dan bergerak naik turun?', 'Which part controls film tension and moves up and down?',
   '[{"key":"a","id":"Press roll","en":"Press roll"},{"key":"b","id":"Dancer roll","en":"Dancer roll"},{"key":"c","id":"Body film","en":"Body film"}]',
   '["b"]', 'The dancer roll takes up slack and keeps tension steady (slide 34).', 'f912d1e9-234c-5129-925d-da2b0822443d', 'e58ae0ae-5e80-5967-8618-dcc6acab5eb2'),
  ('AW-QZ-002', '78d592d8-d571-5451-9347-f93fde330c00', 'order_steps', 'Urutkan langkah ganti plastik.', 'Put the film change steps in order.',
   '[{"key":"a","en":"Overlap the eye marks"},{"key":"b","en":"Check the film spec"},{"key":"c","en":"Join with coloured tape"},{"key":"d","en":"Cut the old film"}]',
   '["b","d","c","a"]', 'Slide 67.', 'f912d1e9-234c-5129-925d-da2b0822443d', '91bcbefc-e07b-5d39-9ec9-5f8c193febd5');

-- Assistant rules: first drafts, to be approved by the KB owner
INSERT INTO kms.assistant_rules (code, mode, min_citation_status, body) VALUES
  ('RULES-CLASSROOM', 'classroom', 'extraction_checked',
   'Answer in the user''s language (Bahasa Indonesia by default). Use only the sources given and cite each one. '
   'Mark sources that are not yet approved as unverified. Never invent numbers: settings come only from the recipe table, with their confidence label. '
   'If the sources do not answer the question, say it is not in the material yet. Keep answers short and suitable for new operators.'),
  ('RULES-FLOOR', 'floor', 'approved',
   'Answer in Bahasa Indonesia unless the operator writes in another language. Use only approved sources and cite each one. '
   'For any breakdown, start with lock-out / tag-out. Never invent numbers: settings come only from the recipe table, with their confidence label. '
   'If the sources do not answer the question, say it is not in the material yet and offer Call mechanic.');

INSERT INTO kms.test_questions (code, mode, machine_kind, question, language, expected_path, expected_answer, must_cite, must_contain, must_refuse) VALUES
  ('TQ-AW-001', 'classroom', 'AUTOWRAP', 'Kenapa pack terbuka di samping?', 'id', 'search', 'Three causes in order: off-fold log, shift phase too low, sealing belt roller bearing (call Engineering).', '[{"table": "sections", "id": "0ddf29af-fda5-5268-932d-deb141288a68"}, {"table": "sections", "id": "d8e0ee73-8512-5944-9ff7-f2092276cba6"}, {"table": "sections", "id": "38c1990d-a848-57b0-9641-e82ac2bfba6c"}]', ARRAY['shift phase']::text[], false),
  ('TQ-AW-002', 'classroom', 'AUTOWRAP', 'Bagaimana cara ganti roll plastik?', 'id', 'search', 'Check spec, cut and join with coloured tape, overlap eye marks, mount the roll the same way round.', '[{"table": "sections", "id": "91bcbefc-e07b-5d39-9ec9-5f8c193febd5"}]', ARRAY['lakban']::text[], false),
  ('TQ-AW-003', 'classroom', 'AUTOWRAP', 'Apa fungsi dancer roll?', 'id', 'search', 'Keeps film tension steady by moving up and down.', '[{"table": "sections", "id": "e58ae0ae-5e80-5967-8618-dcc6acab5eb2"}]', '{}'::text[], false),
  ('TQ-AW-004', 'classroom', 'AUTOWRAP', 'Bagaimana setting vacuum start dan stop?', 'id', 'search', 'Vacuum Start about 10 cm before the conveyor end, read the main encoder; Vacuum Stop at elevator half or full up.', '[{"table": "sections", "id": "12aaf475-7284-545b-b684-022134a0d357"}]', ARRAY['10']::text[], false),
  ('TQ-AW-005', 'classroom', 'AUTOWRAP', 'Plastik chaining, apa yang dicek?', 'id', 'tree', 'Machine off, mark the spot, adjust fixed knife (L5, 10 mm), flip or replace the knife.', '[{"table": "sections", "id": "387f321d-440a-559a-8c28-3e7a3514e9d0"}]', ARRAY['10']::text[], false),
  ('TQ-AW-006', 'classroom', 'AUTOWRAP', 'Berapa suhu seal samping untuk mesin Chenrong?', 'id', 'setting', 'Not in the material yet: no value for Chenrong.', '[]', '{}'::text[], true);

-- Show the curator workflow on a few rows: Curator 1 checks, the reviewer approves.
UPDATE kms.sections SET status = 'extraction_checked'
 WHERE document_id = 'bb5a235e-fea4-5705-bf3f-6a6d0d584267' AND slide_no IN (18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,67,93,100,101,102,103);
UPDATE kms.defect_codes SET status = 'extraction_checked' WHERE code IN ('AW-SEAL-01','AW-CUT-01');
UPDATE kms.trees SET status = 'extraction_checked' WHERE id IN ('9ca0b5d7-75fb-5ea7-ba4d-37d6621a7b8b', 'c6659f94-2915-5607-a397-71edc7695541');

SET LOCAL kms.actor = '2616d07b-b58e-5b4a-85ee-7ef75e366e2e';
SET LOCAL kms.change_note = 'seed: example approval';
UPDATE kms.sections SET status = 'approved'
 WHERE document_id = 'bb5a235e-fea4-5705-bf3f-6a6d0d584267' AND slide_no IN (34, 67, 100, 101, 102, 103);
UPDATE kms.parts SET status = 'approved' WHERE code IN ('AW-DANCER', 'AW-SIDE-HEATER', 'AW-CUT-KNIFE');

COMMIT;
