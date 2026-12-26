-- 보너스 실습 | 초기 시드가 들어 있는 bonus.db에서 한 문제씩 선택 실행한다.
-- 결과와 비교 내용은 results/bonus.md에 기록한다.

-- B01 | 같은 질문을 JOIN과 서브쿼리로 풀기
-- 한 번도 출전하지 않은 선수의 player_id, nickname을 ID 오름차순으로 조회한다.
-- 두 풀이에서 열, 행, 순서가 같은지 확인하고 미출전 여부를 판별하는 방법을 비교한다.

-- B01-A | LEFT JOIN을 사용한다. Q07에서 미출전 선수의 출전 ID를 확인해 보자.
SELECT p.player_id, nickname FROM players p LEFT JOIN appearances a ON p.player_id = a.player_id GROUP BY p.player_id HAVING count(appearance_id) = 0 ORDER BY p.player_id;

-- B01-B | 서브쿼리를 사용한다. Q12 풀이를 재사용해도 된다.
SELECT player_id, nickname FROM players p WHERE NOT EXISTS (SELECT 1 FROM appearances a WHERE a.player_id = p.player_id) ORDER BY player_id;

-- B02 | 존재하지 않는 선수를 출전시키면 어떻게 될까?
-- 1. 같은 연결에서 아래 설정과 확인 쿼리를 실행한다. 결과가 1일 때만 진행한다.
PRAGMA foreign_keys = ON;
PRAGMA foreign_keys;

-- 2. side_id 1은 존재하고 player_id 999는 없는지 확인한다.
SELECT * FROM match_sides WHERE side_id = 1;
SELECT * FROM players WHERE player_id = 999;

-- 3. appearances에 side_id 1, player_id 999를 넣는 INSERT를 작성한다.
--    appearance_id는 생략한다. 아래 PRAGMA와 INSERT를 함께 선택해 실행한다.
PRAGMA foreign_keys = ON;
INSERT INTO appearances(side_id, player_id) values (1, 999);

-- 4. 아래 조회로 실패한 입력이 남지 않았는지 확인한다.
SELECT * FROM appearances WHERE player_id = 999;

-- 5. 실제로 출전한 선수의 ID를 잘못 입력했다고 가정하고 올바른 처리 방법을 설명한다.
--    수정 방법은 결과 문서에 적는다. 기존 경기 명단은 변경하지 않는다.
-- 이미 등록된 선수인지 확인한다. 오류가 난 INSERT는 수정할 행을 남기지 않는다.
SELECT * FROM appearances WHERE side_id = 1 AND player_id = 1;

-- B03 | 학원 운영자를 위한 미니 리포트
-- 아래 세 지표는 제안이다. 직접 정한 지표로 바꿔도 된다.
-- 각 지표에 대해 정의, SQL, 실제 결과, 결과에서 알 수 있는 점 한 줄을 남긴다.

-- B03-A | 전체 등록 선수 중 한 번 이상 출전한 선수의 비율(%)을 한 행으로 출력한다.
-- 여러 번 출전해도 한 명으로 세고, 소수점 첫째 자리까지 표시한다.
SELECT (round(count(DISTINCT player_id) * 100.0 / (SELECT count(*) FROM players), 1)) || '%' AS participation_rate FROM appearances;

-- B03-B | 단식과 복식 각각의 경기 수를 유형별로 한 행씩 출력한다.
SELECT match_type, count(*) FROM matches GROUP BY match_type;

-- B03-C | 점수 차가 2점 이하인 접전의 수를 한 행으로 출력한다.
-- 한 경기의 높은 점수와 낮은 점수를 비교한다. 복식도 한 경기로 센다.
SELECT count(*) FROM (SELECT match_id FROM match_sides GROUP BY match_id HAVING max(score) - min(score) <= 2);
