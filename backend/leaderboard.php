<?php
declare(strict_types=1);

$config   = require __DIR__ . '/config.php';
$password = (string) ($config['leaderboard_password'] ?? '');

header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');
header('X-Content-Type-Options: nosniff');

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

try {
    $method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

    // ---- Password gate: the leaderboard is always locked ----
    // With no password configured, nobody can view it.
    if ($password === '') {
        respond(403, ['locked' => true, 'notSet' => true]);
    }
    if ($password !== '') {
        if ($method === 'POST') {
            $origin = $_SERVER['HTTP_ORIGIN'] ?? '';
            if ($origin !== '' && parse_url($origin, PHP_URL_HOST) !== ($_SERVER['SERVER_NAME'] ?? '')) {
                respond(403, ['error' => 'Request rejected.']);
            }
            $input = json_decode((string) file_get_contents('php://input'), true);
            if (is_array($input) && ($input['action'] ?? '') === 'logout') {
                unset($_SESSION['leaderboard_ok']);
                respond(200, ['locked' => true]);
            }
            $given = is_array($input) && is_string($input['password'] ?? null) ? $input['password'] : '';
            if (!hash_equals($password, $given)) {
                respond(401, ['locked' => true, 'error' => 'Incorrect password.']);
            }
            session_regenerate_id(true);
            $_SESSION['leaderboard_ok'] = true;
        }
        if (empty($_SESSION['leaderboard_ok'])) {
            respond(401, ['locked' => true]);
        }
    }

    $db  = $config['db'];
    $pdo = new PDO(
        sprintf('mysql:host=%s;port=%d;dbname=%s;charset=utf8mb4', $db['host'], $db['port'], $db['name']),
        $db['user'],
        $db['pass'],
        [
            PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES   => false,
        ]
    );

    // Active flags, in the same order teams see them.
    $flags = $pdo->query(
        "SELECT id, title, points FROM flags WHERE is_active = 1
         ORDER BY FIELD(difficulty, 'beginner', 'intermediate', 'advanced'), sort_order, id"
    )->fetchAll();

    // Highest score first; on a tie, the team that earned its last points earlier ranks higher.
    $rows = $pdo->query(
        'SELECT t.id, t.team_name, t.section,
                COALESCE(SUM(s.points_awarded), 0) AS score,
                MAX(CASE WHEN s.is_correct = 1 THEN s.submitted_at END) AS last_correct
         FROM teams t
         LEFT JOIN submissions s ON s.team_id = t.id
         GROUP BY t.id, t.team_name, t.section
         ORDER BY score DESC,
                  (MAX(CASE WHEN s.is_correct = 1 THEN s.submitted_at END) IS NULL) ASC,
                  last_correct ASC,
                  t.team_name ASC'
    )->fetchAll();

    // Which flags each team has captured (never exposes submitted flag text).
    $solved = [];
    foreach ($pdo->query('SELECT DISTINCT team_id, flag_id FROM submissions WHERE is_correct = 1')->fetchAll() as $r) {
        $solved[(int) $r['team_id']][(int) $r['flag_id']] = true;
    }

    $teams    = [];
    $rank     = 0;
    $position = 0;
    $prev     = null;
    foreach ($rows as $row) {
        $position++;
        $key = $row['score'] . '|' . ($row['last_correct'] ?? '');
        if ($key !== $prev) {
            $rank = $position;   // teams with the same score and finish time share a rank
            $prev = $key;
        }
        $mine = [];
        foreach ($flags as $flag) {
            $mine[(string) $flag['id']] = isset($solved[(int) $row['id']][(int) $flag['id']]);
        }
        $teams[] = [
            'rank'    => $rank,
            'name'    => $row['team_name'],
            'section' => $row['section'],
            'score'   => (int) $row['score'],
            'solved'  => $mine,
        ];
    }

    $flagInfo = [];
    $total    = 0;
    foreach ($flags as $flag) {
        $flagInfo[] = ['id' => (int) $flag['id'], 'title' => $flag['title'], 'points' => (int) $flag['points']];
        $total += (int) $flag['points'];
    }

    respond(200, [
        'teams'         => $teams,
        'flags'         => $flagInfo,
        'totalPossible' => $total,
        'protected'     => true,
        'updatedAt'     => gmdate('c'),
    ]);
} catch (Throwable $e) {
    error_log('CTF leaderboard error: ' . $e->getMessage());
    respond(500, ['error' => 'Server error. Please tell your instructor.']);
}