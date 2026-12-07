<?php
declare(strict_types=1);

$config   = require __DIR__ . '/config.php';
$maxTries = (int) $config['max_attempts'];

header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');
header('X-Content-Type-Options: nosniff');

// The session only remembers which team this browser belongs to.
// Attempts and points live in the database, so clearing cookies does not reset them.
session_set_cookie_params([
    'lifetime' => 60 * 60 * 24 * 7,
    'path'     => '/',
    'secure'   => !empty($_SERVER['HTTPS']),
    'httponly' => true,
    'samesite' => 'Lax',
]);
session_start();

function respond(int $code, array $body): void
{
    http_response_code($code);
    echo json_encode($body, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
    exit;
}

function connect(array $db): PDO
{
    $dsn = sprintf('mysql:host=%s;port=%d;dbname=%s;charset=utf8mb4', $db['host'], $db['port'], $db['name']);
    return new PDO($dsn, $db['user'], $db['pass'], [
        PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::ATTR_EMULATE_PREPARES   => false,
    ]);
}

// Clean up a free-text field: trim, collapse spaces, reject control characters.
function cleanText(mixed $value, int $maxLen): ?string
{
    if (!is_string($value)) {
        return null;
    }
    $value = trim(preg_replace('/\s+/u', ' ', $value) ?? '');
    if ($value === '' || mb_strlen($value) > $maxLen || preg_match('/[\x00-\x1F\x7F]/', $value)) {
        return null;
    }
    return $value;
}

// Everything the browser needs to draw the page for one team.
function snapshot(PDO $pdo, int $teamId, int $maxTries): array
{
    $team = $pdo->prepare('SELECT team_name, section FROM teams WHERE id = ?');
    $team->execute([$teamId]);
    $teamRow = $team->fetch();
    if (!$teamRow) {
        return ['team' => null];
    }

    $flags = $pdo->query(
        "SELECT id, title, difficulty, points FROM flags WHERE is_active = 1
         ORDER BY FIELD(difficulty, 'beginner', 'intermediate', 'advanced'), sort_order, id"
    )->fetchAll();

    $stats = $pdo->prepare(
        'SELECT flag_id, COUNT(*) AS attempts, MAX(is_correct) AS solved
         FROM submissions WHERE team_id = ? GROUP BY flag_id'
    );
    $stats->execute([$teamId]);
    $byFlag = [];
    foreach ($stats->fetchAll() as $row) {
        $byFlag[(int) $row['flag_id']] = $row;
    }

    $scoreQuery = $pdo->prepare('SELECT COALESCE(SUM(points_awarded), 0) FROM submissions WHERE team_id = ?');
    $scoreQuery->execute([$teamId]);
    $score = (int) $scoreQuery->fetchColumn();

    $out = [];
    $max = 0;
    foreach ($flags as $flag) {
        $row = $byFlag[(int) $flag['id']] ?? ['attempts' => 0, 'solved' => 0];
        $max += (int) $flag['points'];
        $out[] = [
            'id'           => (int) $flag['id'],
            'title'        => $flag['title'],
            'difficulty'   => $flag['difficulty'],
            'points'       => (int) $flag['points'],
            'solved'       => (bool) $row['solved'],
            'attemptsLeft' => max(0, $maxTries - (int) $row['attempts']),
        ];
    }

    return [
        'team'          => ['name' => $teamRow['team_name'], 'section' => $teamRow['section']],
        'maxAttempts'   => $maxTries,
        'flags'         => $out,
        'score'         => $score,
        'totalPossible' => $max,
    ];
}

try {
    $method = $_SERVER['REQUEST_METHOD'] ?? 'GET';
    $pdo    = connect($config['db']);
    $teamId = isset($_SESSION['team_id']) ? (int) $_SESSION['team_id'] : 0;

    // Page load: report who this browser is and where they stand.
    if ($method === 'GET') {
        $data = $teamId ? snapshot($pdo, $teamId, $maxTries) : ['team' => null];
        if ($teamId && $data['team'] === null) {
            unset($_SESSION['team_id']);
        }
        respond(200, $data);
    }

    if ($method !== 'POST') {
        respond(405, ['error' => 'Method not allowed.']);
    }

    // Only accept submissions sent from this same site.
    $origin = $_SERVER['HTTP_ORIGIN'] ?? '';
    if ($origin !== '' && parse_url($origin, PHP_URL_HOST) !== ($_SERVER['SERVER_NAME'] ?? '')) {
        respond(403, ['error' => 'Submission rejected.']);
    }

    $input  = json_decode((string) file_get_contents('php://input'), true);
    $action = is_array($input) ? ($input['action'] ?? null) : null;
    if (!is_array($input) || !is_string($action)) {
        respond(400, ['error' => 'Invalid request.']);
    }

    // ---- Join or resume a team ----
    if ($action === 'register') {
        $name    = cleanText($input['team_name'] ?? null, 60);
        $section = cleanText($input['section'] ?? null, 40);
        if ($name === null || $section === null) {
            respond(400, ['error' => 'Enter a team name (up to 60 characters) and a section (up to 40 characters).']);
        }

        // Same team name + section resumes that team, so members can join from other devices.
        $pdo->prepare(
            'INSERT INTO teams (team_name, section) VALUES (?, ?)
             ON DUPLICATE KEY UPDATE id = LAST_INSERT_ID(id)'
        )->execute([$name, $section]);
        $teamId = (int) $pdo->lastInsertId();

        session_regenerate_id(true);
        $_SESSION['team_id'] = $teamId;
        respond(200, snapshot($pdo, $teamId, $maxTries));
    }

    // ---- Leave the current team (to switch teams on a shared computer) ----
    if ($action === 'logout') {
        unset($_SESSION['team_id']);
        respond(200, ['team' => null]);
    }

    // ---- Submit a flag ----
    if ($action === 'submit') {
        if (!$teamId) {
            respond(401, ['error' => 'Enter your team name and section first.']);
        }

        $flagId = $input['flag_id'] ?? null;
        $flag   = $input['flag'] ?? null;
        if (!is_int($flagId) || !is_string($flag)) {
            respond(400, ['error' => 'Invalid submission.']);
        }
        $flag = trim($flag);
        if ($flag === '' || strlen($flag) > 200) {
            respond(400, ['error' => 'Enter a flag between 1 and 200 characters.']);
        }

        $pdo->beginTransaction();

        // Lock the team row so two quick submissions cannot both slip past the attempt limit.
        $lock = $pdo->prepare('SELECT id FROM teams WHERE id = ? FOR UPDATE');
        $lock->execute([$teamId]);
        if (!$lock->fetch()) {
            $pdo->rollBack();
            unset($_SESSION['team_id']);
            respond(401, ['error' => 'Team not found. Enter your team name and section again.']);
        }

        $target = $pdo->prepare('SELECT id, points, flag_hash FROM flags WHERE id = ? AND is_active = 1');
        $target->execute([$flagId]);
        $flagRow = $target->fetch();
        if (!$flagRow) {
            $pdo->rollBack();
            respond(404, ['error' => 'That flag is no longer available. Reload the page.']);
        }

        $count = $pdo->prepare(
            'SELECT COUNT(*) AS attempts, COALESCE(MAX(is_correct), 0) AS solved
             FROM submissions WHERE team_id = ? AND flag_id = ?'
        );
        $count->execute([$teamId, $flagId]);
        $row = $count->fetch();

        if ((int) $row['solved'] === 1) {
            $pdo->commit();
            respond(200, ['result' => 'already_solved'] + snapshot($pdo, $teamId, $maxTries));
        }
        if ((int) $row['attempts'] >= $maxTries) {
            $pdo->commit();
            respond(200, ['result' => 'locked'] + snapshot($pdo, $teamId, $maxTries));
        }

        // Every submission is recorded, whether or not it is correct.
        $correct = hash_equals(strtolower((string) $flagRow['flag_hash']), hash('sha256', $flag));
        $points  = $correct ? (int) $flagRow['points'] : 0;

        $pdo->prepare(
            'INSERT INTO submissions (team_id, flag_id, submitted_flag, is_correct, points_awarded, ip_address)
             VALUES (?, ?, ?, ?, ?, ?)'
        )->execute([$teamId, $flagId, $flag, $correct ? 1 : 0, $points, substr($_SERVER['REMOTE_ADDR'] ?? '', 0, 45)]);
        $pdo->commit();

        $attempts = (int) $row['attempts'] + 1;
        $result   = $correct ? 'correct' : ($attempts >= $maxTries ? 'locked' : 'wrong');
        respond(200, ['result' => $result, 'pointsAwarded' => $points] + snapshot($pdo, $teamId, $maxTries));
    }

    respond(400, ['error' => 'Unknown action.']);
} catch (Throwable $e) {
    if (isset($pdo) && $pdo instanceof PDO && $pdo->inTransaction()) {
        $pdo->rollBack();
    }
    error_log('CTF error: ' . $e->getMessage());
    respond(500, ['error' => 'Server error. Please tell your instructor.']);
}