-- 학원 탁구 경기 기록 DB · 핵심 SQL 15문제
-- Q01~Q12는 초기 데이터 기준입니다. Q13~Q15는 이후 순서대로 실행하세요.
-- SQLite 연결마다 PRAGMA foreign_keys = ON; 을 별도로 실행하세요.

-- Q01 [기본 조회]
-- 조건: 모든 선수의 ID와 닉네임을 선수 ID 오름차순으로 출력한다.
SELECT * from players ORDER BY player_id;

-- Q02 [기본 조회]
-- 조건: 단식 경기만 경기 ID, 일시, 경기 유형을 출력한다. 경기 ID 오름차순으로 정렬한다. WHERE를 사용한다.
SELECT * FROM matches WHERE match_type == 'singles' ORDER BY match_id;

-- Q03 [기본 조회]
-- 조건: 2026-12-15 00:00:00 이상, 2026-12-20 00:00:00 미만의 경기를 조회한다. 일시 오름차순, 동률이면 경기 ID 오름차순으로 정렬한다.
SELECT * FROM matches WHERE played_at BETWEEN '2026-12-15 00:00:00' AND '2026-12-19 23:59:59' ORDER BY played_at, match_id;

-- Q04 [기본 조회]
-- 조건: 가장 최근 경기 3건의 ID와 일시를 출력한다. 일시 내림차순, 동률이면 경기 ID 내림차순으로 정렬하고 LIMIT을 사용한다.
SELECT match_id, played_at FROM matches ORDER BY played_at DESC, match_id DESC LIMIT 3;

-- Q05 [INNER JOIN]
-- 조건: 출전 기록에 선수 닉네임을 붙인다. 출전 ID, 선수 ID, 닉네임, 경기 편 ID를 출전 ID 순서로 출력한다.
SELECT appearance_id, p.player_id, nickname, side_id FROM appearances a JOIN players p ON a.player_id = p.player_id ORDER BY appearance_id;

-- Q06 [INNER JOIN]
-- 조건: 경기별 각 편의 정보를 조회한다. 경기 ID, 일시, 유형, A/B 구분, 점수를 경기 ID와 A/B 순서로 출력한다. 편 하나당 한 행이다.
SELECT m.match_id, played_at, match_type, side_label, score FROM matches m JOIN match_sides ms ON m.match_id = ms.match_id ORDER BY m.match_id, side_label;

-- Q07 [LEFT JOIN]
-- 조건: 출전한 적 없는 선수도 포함해 모든 선수의 ID, 닉네임, 출전 ID를 출력한다. 미출전 선수의 출전 ID는 NULL로 남긴다. 선수 ID, 출전 ID 순으로 정렬한다.
SELECT p.player_id, nickname, appearance_id FROM players p LEFT JOIN appearances a ON p.player_id = a.player_id ORDER BY p.player_id, appearance_id;

-- Q08 [JOIN]
-- 조건: 복식 경기의 출전 명단을 조회한다. 경기 ID, 일시, A/B 구분, 닉네임, 해당 편 점수를 출력한다. 경기 ID, A/B, 선수 ID 순으로 정렬한다. 선수 하나당 한 행이다.
SELECT m.match_id, played_at, side_label, nickname, score FROM matches m JOIN match_sides ms ON m.match_id = ms.match_id JOIN appearances a ON ms.side_id = a.side_id JOIN players p ON p.player_id = a.player_id WHERE match_type = 'doubles' ORDER BY m.match_id, side_label, p.player_id;

-- Q09 [집계 COUNT]
-- 조건: 선수별 출전 횟수를 구한다. 미출전 선수도 0으로 포함한다. 선수 ID, 닉네임, 출전 횟수를 출력하고 횟수 내림차순, 선수 ID 오름차순으로 정렬한다. GROUP BY와 COUNT를 사용한다.
SELECT p.player_id, nickname, count(appearance_id) FROM players p LEFT JOIN appearances a ON p.player_id = a.player_id GROUP BY p.player_id ORDER BY count(appearance_id) DESC, p.player_id;

-- Q10 [집계 SUM]
-- 조건: 경기별 양쪽 점수의 합을 구한다. 경기 ID와 합산 점수를 경기 ID 순서로 출력한다. 복식이어도 각 편 점수는 한 번만 더한다. GROUP BY와 SUM을 사용한다.
SELECT m.match_id, sum(score) FROM matches m JOIN match_sides ms ON m.match_id = ms.match_id GROUP BY m.match_id ORDER BY m.match_id;

-- Q11 [집계 AVG]
-- 조건: 단식과 복식 각각의 편당 평균 점수를 구한다. 경기 유형과 평균 점수를 유형 오름차순으로 출력한다. 선수당 평균이나 경기 합산 평균이 아니다. GROUP BY와 AVG를 사용한다.
SELECT match_type, avg(score) FROM matches m JOIN match_sides ms ON m.match_id = ms.match_id GROUP BY match_type ORDER BY match_type, avg(score);

-- Q12 [서브쿼리]
-- 조건: 한 번도 출전하지 않은 선수의 ID와 닉네임을 ID 순서로 조회한다. 서브쿼리를 반드시 사용한다.
SELECT player_id, nickname FROM players WHERE player_id NOT IN (SELECT player_id FROM appearances GROUP BY player_id) ORDER BY player_id;

-- Q13 [UPDATE]
-- 조건: player_id=1의 닉네임을 연습선수01로 변경한다. 정확히 한 행만 바뀌었는지 변경 전후를 확인한다.
UPDATE players SET nickname = '연습선수01' WHERE player_id = 1;

-- Q14 [DELETE]
-- 조건: 출전 기록이 없는 player_id=12 선수만 삭제한다. ID 조건과 미출전 조건을 모두 확인하고 다른 선수는 보존한다. 삭제 전후를 기록한다.
DELETE FROM players WHERE player_id = 12 AND player_id NOT IN (SELECT player_id FROM appearances GROUP BY player_id);

-- Q15 [인덱스]
-- 조건: 경기 일시 범위 검색을 위한 인덱스를 직접 생성한다. 대상은 matches.played_at이며 이름은 idx_matches_played_at으로 한다. 적용 이유 한 줄과 생성 여부 증빙을 남긴다. 선택: 동일 기간 조회의 EXPLAIN QUERY PLAN을 생성 전후 비교한다. 12행의 실행 시간으로 성능 향상을 단정하지 않는다.
CREATE INDEX idx_matches_played_at ON matches(played_at);
