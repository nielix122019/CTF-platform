<?php
// CTF settings. The flags themselves, their points, and their hashes now live in the
// `flags` table of the database (see schema.sql for how to add more).

return [
    // MySQL / MariaDB connection. Create the database first with schema.sql.
    'db' => [
        'host' => 'localhost',
        'port' => 3306,
        'name' => 'Phinma-coc-ctf',
        'user' => 'root',      // change this ctf_user
        'pass' => '',     // change this
    ],

    // Leaderboard access. Leave empty ('') so anyone with the link can view it,
    // or set a password so only people who know it can open leaderboard.html.
    'leaderboard_password' => 'Testing',

    // Attempts allowed per flag, per team.
    'max_attempts' => 3,
];