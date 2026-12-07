-- phpMyAdmin SQL Dump
-- version 5.2.0
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1
-- Generation Time: Dec 07, 2026 at 01:47 PM
-- Server version: 10.4.27-MariaDB
-- PHP Version: 8.1.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `phinma-coc-ctf`
--

-- --------------------------------------------------------

--
-- Table structure for table `flags`
--

CREATE TABLE `flags` (
  `id` int(10) UNSIGNED NOT NULL,
  `title` varchar(80) NOT NULL,
  `difficulty` enum('beginner','intermediate','advanced') NOT NULL,
  `points` smallint(5) UNSIGNED NOT NULL,
  `flag_hash` char(64) NOT NULL,
  `sort_order` int(11) NOT NULL DEFAULT 0,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `flags`
--

INSERT INTO `flags` (`id`, `title`, `difficulty`, `points`, `flag_hash`, `sort_order`, `is_active`, `created_at`) VALUES
(1, 'Beginner', 'beginner', 10, '24128258db72bd993675caa0c9e8e4a0230e081201db46bfc5c8ba24967737d7', 1, 1, '2026-12-07 11:41:44'),
(2, 'Intermediate', 'intermediate', 40, '4f0551ea702412d2bfaba705c0a3432eff1b0544803c10a89f542a9b847f0695', 1, 1, '2026-12-07 11:41:44'),
(3, 'Advanced', 'advanced', 50, '7c6012b4f94460cd7d16b6852b52be9607365555566ceea394b3e548130ef5fa', 1, 1, '2026-12-07 11:41:44');

-- --------------------------------------------------------

--
-- Table structure for table `submissions`
--

CREATE TABLE `submissions` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `team_id` int(10) UNSIGNED NOT NULL,
  `flag_id` int(10) UNSIGNED NOT NULL,
  `submitted_flag` varchar(200) NOT NULL,
  `is_correct` tinyint(1) NOT NULL DEFAULT 0,
  `points_awarded` smallint(5) UNSIGNED NOT NULL DEFAULT 0,
  `ip_address` varchar(45) NOT NULL,
  `submitted_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `submissions`
--

INSERT INTO `submissions` (`id`, `team_id`, `flag_id`, `submitted_flag`, `is_correct`, `points_awarded`, `ip_address`, `submitted_at`) VALUES
(1, 1, 1, 'CTF{beginner_example}', 1, 10, '::1', '2026-12-07 10:51:34'),
(2, 1, 2, 'CTF{beginner_exampl}', 0, 0, '::1', '2026-12-07 10:51:38'),
(3, 1, 2, 'CTF{beginner_exampls}', 0, 0, '::1', '2026-12-07 10:51:43'),
(4, 1, 2, 'CTF{beginner_exampl}', 0, 0, '::1', '2026-12-07 10:51:46'),
(5, 1, 3, 'CTF{advanced_example}', 1, 50, '::1', '2026-12-07 10:51:55'),
(6, 3, 1, 'CTF{beginner_example}', 1, 10, '::1', '2026-12-07 10:59:46'),
(7, 3, 2, 'CTF{intermediate_example}', 1, 40, '::1', '2026-12-07 10:59:55'),
(8, 3, 3, 'CTF{advanced_example}', 1, 50, '::1', '2026-12-07 11:00:03'),
(9, 4, 3, 'CTF{advanced_example}', 1, 50, '::1', '2026-12-07 11:00:23'),
(10, 4, 2, 'CTF{intermediate_example}', 1, 40, '::1', '2026-12-07 11:00:30'),
(11, 4, 1, 'CTF{intermediate_example}', 0, 0, '::1', '2026-12-07 11:00:32'),
(12, 4, 1, 'CTF{intermediate_example}', 0, 0, '::1', '2026-12-07 11:00:32'),
(13, 4, 1, 'CTF{intermediate_example}', 0, 0, '::1', '2026-12-07 11:00:33'),
(14, 6, 1, 'CTF{beginner_example}', 1, 10, '::1', '2026-12-07 11:19:07'),
(15, 6, 2, 'CTF{intermediate_example}', 1, 40, '::1', '2026-12-07 11:19:14'),
(16, 6, 3, 'CTF{advanced_example}', 1, 50, '::1', '2026-12-07 11:19:21'),
(17, 13, 3, 'CTF{advanced_example}', 1, 50, '::1', '2026-12-07 12:29:54'),
(18, 13, 2, 'CTF{intermediate_example}', 1, 40, '::1', '2026-12-07 12:29:55'),
(19, 13, 1, 'CTF{beginner_example}', 1, 10, '::1', '2026-12-07 12:29:56');

-- --------------------------------------------------------

--
-- Table structure for table `teams`
--

CREATE TABLE `teams` (
  `id` int(10) UNSIGNED NOT NULL,
  `team_name` varchar(60) NOT NULL,
  `section` varchar(40) NOT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `teams`
--

INSERT INTO `teams` (`id`, `team_name`, `section`, `created_at`) VALUES
(1, 'Blood Sec', 'BSIT 3A', '2026-12-07 10:51:10'),
(2, 'Aswang grou[', 'BSIT 2A', '2026-12-07 10:55:40'),
(3, 'Team 1', 'BSIT 1A', '2026-12-07 10:59:28'),
(4, 'Team 2', 'BSIT 1A', '2026-12-07 11:00:21'),
(5, 'teadsa', 'BSIT 3B', '2026-12-07 11:02:57'),
(6, 'test', 'teasd', '2026-12-07 11:09:05'),
(7, 'Team 3', 'BSIT 3B', '2026-12-07 11:26:09'),
(8, 'Test', '12312', '2026-12-07 11:29:36'),
(9, 'Testing123', 'asdas', '2026-12-07 11:46:41'),
(10, 'test', 'test', '2026-12-07 11:57:40'),
(13, 'Team Thailand', 'BSIT 3A', '2026-12-07 12:29:34'),
(14, 'Team Thailand', 'BSIT 3B', '2026-12-07 12:31:55');

--
-- Indexes for dumped tables
--

--
-- Indexes for table `flags`
--
ALTER TABLE `flags`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_flag_hash` (`flag_hash`);

--
-- Indexes for table `submissions`
--
ALTER TABLE `submissions`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_team_flag` (`team_id`,`flag_id`),
  ADD KEY `fk_submissions_flag` (`flag_id`);

--
-- Indexes for table `teams`
--
ALTER TABLE `teams`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_team_section` (`team_name`,`section`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `flags`
--
ALTER TABLE `flags`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT for table `submissions`
--
ALTER TABLE `submissions`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=20;

--
-- AUTO_INCREMENT for table `teams`
--
ALTER TABLE `teams`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=17;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `submissions`
--
ALTER TABLE `submissions`
  ADD CONSTRAINT `fk_submissions_flag` FOREIGN KEY (`flag_id`) REFERENCES `flags` (`id`),
  ADD CONSTRAINT `fk_submissions_team` FOREIGN KEY (`team_id`) REFERENCES `teams` (`id`) ON DELETE CASCADE;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
