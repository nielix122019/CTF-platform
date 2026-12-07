-- Run this ONCE if you already created the Phinma-coc-ctf database with the earlier schema.sql.
-- It adds the flags table and moves your existing submissions over to it.
-- (If you are starting from scratch, use the new schema.sql instead and skip this file.)
--
-- BEFORE RUNNING: back up first, for example
--   mysqldump -u root -p "Phinma-coc-ctf" > ctf-backup.sql
--
-- STEP 1 below inserts your three existing flags. The hashes shown belong to the SAMPLE flags.
-- If you replaced them in your old config.php, copy YOUR three 'hash' values from that file
-- and paste them over the sample hashes below.

USE `Phinma-coc-ctf`;

-- 1. Flags table, with your existing three flags
CREATE TABLE IF NOT EXISTS flags (
  id         INT UNSIGNED NOT NULL AUTO_INCREMENT,
  title      VARCHAR(80)  NOT NULL,
  difficulty ENUM('beginner', 'intermediate', 'advanced') NOT NULL,
  points     SMALLINT UNSIGNED NOT NULL,
  flag_hash  CHAR(64)     NOT NULL,
  sort_order INT          NOT NULL DEFAULT 0,
  is_active  TINYINT(1)   NOT NULL DEFAULT 1,
  created_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_flag_hash (flag_hash)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO flags (title, difficulty, points, flag_hash, sort_order) VALUES
  ('Beginner',     'beginner',     10, '24128258db72bd993675caa0c9e8e4a0230e081201db46bfc5c8ba24967737d7', 1),
  ('Intermediate', 'intermediate', 40, '4f0551ea702412d2bfaba705c0a3432eff1b0544803c10a89f542a9b847f0695', 1),
  ('Advanced',     'advanced',     50, '7c6012b4f94460cd7d16b6852b52be9607365555566ceea394b3e548130ef5fa', 1)
ON DUPLICATE KEY UPDATE title = VALUES(title);

-- 2. Link each old submission to its flag (old submissions stored the level name)
ALTER TABLE submissions ADD COLUMN flag_id INT UNSIGNED NULL AFTER team_id;

UPDATE submissions s
JOIN flags f ON f.difficulty = s.level
SET s.flag_id = f.id;

-- 3. Check: this must return 0 before you continue. If it does not, stop and
--    look at those rows (their level name did not match beginner/intermediate/advanced).
SELECT COUNT(*) AS unmatched_submissions FROM submissions WHERE flag_id IS NULL;

-- 4. Finish the switch (run these only when the check above returned 0)
ALTER TABLE submissions MODIFY flag_id INT UNSIGNED NOT NULL;
ALTER TABLE submissions ADD KEY idx_team_flag (team_id, flag_id);
ALTER TABLE submissions ADD CONSTRAINT fk_submissions_flag FOREIGN KEY (flag_id) REFERENCES flags (id);
ALTER TABLE submissions DROP INDEX idx_team_level;
ALTER TABLE submissions DROP COLUMN level;
