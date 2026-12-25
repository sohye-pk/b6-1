-- SQLite 전용: 연결마다, 트랜잭션 시작 전에 FK 검사를 켠다.
PRAGMA foreign_keys = ON;
BEGIN;
CREATE TABLE players (
    player_id INTEGER PRIMARY KEY,
    nickname TEXT NOT NULL UNIQUE CHECK(length(trim(nickname)) > 0)
);
CREATE TABLE matches (
    match_id INTEGER PRIMARY KEY,
    played_at TEXT NOT NULL,
    match_type TEXT NOT NULL CHECK(match_type IN ('singles', 'doubles'))
);
CREATE TABLE match_sides (
    side_id INTEGER PRIMARY KEY,
    match_id INTEGER NOT NULL REFERENCES matches(match_id),
    side_label TEXT NOT NULL CHECK(side_label IN ('A', 'B')),
    score INTEGER NOT NULL CHECK(typeof(score) = 'integer' AND score >= 0),
    UNIQUE(match_id, side_label)
);
CREATE TABLE appearances (
    appearance_id INTEGER PRIMARY KEY,
    side_id INTEGER NOT NULL REFERENCES match_sides(side_id),
    player_id INTEGER NOT NULL REFERENCES players(player_id),
    UNIQUE(side_id, player_id)
);
COMMIT;
