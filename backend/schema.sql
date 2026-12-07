-- Fresh install (MySQL / MariaDB). Run once:
--   mysql -u root -p < schema.sql
-- or paste it into phpMyAdmin's SQL tab.
--
-- Already created the database with the old schema? Use migrate_to_flags_table.sql instead.
--
-- The database name contains hyphens, so always wrap it in backticks in SQL.

CREATE DATABASE IF NOT EXISTS `Phinma-coc-ctf`
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE `Phinma-coc-ctf`;

-- One row per team. Team name + section must be unique (case-insensitive).
CREATE TABLE IF NOT EXISTS teams (
  id         INT UNSIGNED NOT NULL AUTO_INCREMENT,
  team_name  VARCHAR(60)  NOT NULL,
  section    VARCHAR(40)  NOT NULL,
  created_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_team_section (team_name, section)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- One row per flag in the challenge. Add as many as you like.
--   title       what teams see on the page (for example "Beginner 2")
--   difficulty  beginner, intermediate, or advanced (used to order the page)
--   points      what the flag is worth
--   flag_hash   SHA-256 of the flag, never the flag itself
--   sort_order  order within the same difficulty (lower comes first)
--   is_active   1 = shown on the page, 0 = hidden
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

-- One row per flag submission, correct or not. This is the full record of the challenge.
CREATE TABLE IF NOT EXISTS submissions (
  id             BIGINT UNSIGNED   NOT NULL AUTO_INCREMENT,
  team_id        INT UNSIGNED      NOT NULL,
  flag_id        INT UNSIGNED      NOT NULL,
  submitted_flag VARCHAR(200)      NOT NULL,
  is_correct     TINYINT(1)        NOT NULL DEFAULT 0,
  points_awarded SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  ip_address     VARCHAR(45)       NOT NULL,
  submitted_at   TIMESTAMP         NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_team_flag (team_id, flag_id),
  CONSTRAINT fk_submissions_team FOREIGN KEY (team_id)
    REFERENCES teams (id) ON DELETE CASCADE,
  CONSTRAINT fk_submissions_flag FOREIGN KEY (flag_id)
    REFERENCES flags (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Sample flags. Delete or replace these before going live:
--   CTF{beginner_example}, CTF{intermediate_example}, CTF{advanced_example}
INSERT INTO flags (title, difficulty, points, flag_hash, sort_order) VALUES
  ('Beginner',     'beginner',     10, '24128258db72bd993675caa0c9e8e4a0230e081201db46bfc5c8ba24967737d7', 1),
  ('Intermediate', 'intermediate', 40, '4f0551ea702412d2bfaba705c0a3432eff1b0544803c10a89f542a9b847f0695', 1),
  ('Advanced',     'advanced',     50, '7c6012b4f94460cd7d16b6852b52be9607365555566ceea394b3e548130ef5fa', 1)
ON DUPLICATE KEY UPDATE title = VALUES(title);

-- Adding a flag -------------------------------------------------------------
-- MySQL can make the hash for you with SHA2(). Type the flag exactly as teams must enter it,
-- with no spaces before or after it (flags are case-sensitive):
--
-- INSERT INTO flags (title, difficulty, points, flag_hash, sort_order)
-- VALUES ('Beginner 2', 'beginner', 10, SHA2('CTF{your_new_flag}', 256), 2);
--
-- Hide a flag (keeps its history and any points already earned):
-- UPDATE flags SET is_active = 0 WHERE id = 4;
--
-- Change what a flag is worth (only affects teams that capture it from now on):
-- UPDATE flags SET points = 20 WHERE id = 4;
--
-- See all flags:
-- SELECT id, title, difficulty, points, is_active FROM flags ORDER BY difficulty, sort_order, id;

-- Useful queries ------------------------------------------------------------

-- Leaderboard (highest score first, earlier finish wins ties):
-- SELECT t.team_name, t.section,
--        SUM(s.points_awarded) AS score,
--        MAX(CASE WHEN s.is_correct = 1 THEN s.submitted_at END) AS last_correct_at
-- FROM teams t
-- LEFT JOIN submissions s ON s.team_id = t.id
-- GROUP BY t.id
-- ORDER BY score DESC, last_correct_at ASC;

-- Every submission with team and flag details:
-- SELECT s.submitted_at, t.team_name, t.section, f.title AS flag,
--        s.submitted_flag, s.is_correct, s.points_awarded, s.ip_address
-- FROM submissions s
-- JOIN teams t ON t.id = s.team_id
-- JOIN flags f ON f.id = s.flag_id
-- ORDER BY s.submitted_at;