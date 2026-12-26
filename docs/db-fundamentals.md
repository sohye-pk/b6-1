# 탁구 기록으로 이해하는 DB 기본 원리

[구두 평가 답변](oral-review.md)을 공부한 뒤, 쿼리를 조금 바꾸면 결과가 왜 달라지는지 직접 확인하는 실습이다. 예제는 [초기 데이터](../seed.sql) 기준이다. Q13과 Q14를 실행했다면 프로젝트 루트에서 `python scripts/setup_db.py concepts.db`로 새 DB를 만들어 사용한다.

**먼저 해 볼 것** — 1절에서 JOIN 결과가 몇 행인지 예상하고, 3절에서 조건의 위치를 바꿔 본다. 7절에서는 변경한 값이 언제 원래대로 돌아오는지 확인한다.

## 1. JOIN을 하면 왜 합계가 두 배가 될까?

SQL을 쓰기 전에 결과 한 행이 **경기 한 건인지, 한 편인지, 선수 한 명의 출전인지** 정한다. 이 단위를 데이터의 입도라고 한다.

```sql
SELECT s.side_label, s.score, p.nickname
FROM match_sides AS s
JOIN appearances AS a ON a.side_id = s.side_id
JOIN players AS p ON p.player_id = a.player_id
WHERE s.match_id = 11
ORDER BY s.side_label, p.player_id;
```

| 편 | 점수 | 선수 |
| --- | ---: | --- |
| A | 11 | 김도윤 |
| A | 11 | 이서진 |
| B | 7 | 박하준 |
| B | 7 | 최수빈 |

11번 경기의 두 편에 선수가 두 명씩 연결되므로 네 행이 나온다. 이 상태에서 점수를 더하면 36점이다. 실제 양쪽 점수 합계는 18점이므로 편 단위로 저장한 테이블에서 계산한다.

```sql
SELECT SUM(score) AS total_score
FROM match_sides
WHERE match_id = 11;
```

`SUM(DISTINCT score)`는 점숫값이 같은 행을 한 번만 센다. 여러 경기에서 11점을 얻은 편이 각각 있어도 하나로 합쳐지므로 중복 집계의 일반적인 해결책이 될 수 없다.

## 2. 같은 테이블을 두 번 연결해도 될까?

한 경기의 A편과 B편은 서로 다른 행에 있다. 두 점수를 나란히 놓고 비교하려면 같은 테이블에 별칭을 두 개 붙여 연결한다. 이를 **셀프 조인**이라고 한다.

```sql
SELECT a.match_id, a.score AS score_a, b.score AS score_b,
       ABS(a.score - b.score) AS gap
FROM match_sides AS a
JOIN match_sides AS b ON b.match_id = a.match_id
WHERE a.side_label = 'A' AND b.side_label = 'B'
  AND ABS(a.score - b.score) <= 2
ORDER BY a.match_id;
```

접전은 2, 3, 6, 7, 9, 12번 경기다. A와 B를 지정하지 않으면 한 경기에서 A–A, A–B, B–A, B–B 조합이 모두 만들어진다. `UNIQUE(match_id, side_label)` 덕분에 같은 경기에서 A편 두 개가 연결될 일은 없다.

## 3. LEFT JOIN에서 ON과 WHERE는 어떻게 다를까?

**모든 선수**를 보여 주되 11번 경기 출전 여부만 표시해 보자.

```sql
SELECT p.player_id, p.nickname, s.side_label
FROM players AS p
LEFT JOIN (
    SELECT a.player_id, ms.match_id, ms.side_label
    FROM appearances AS a
    JOIN match_sides AS ms ON ms.side_id = a.side_id
) AS s ON s.player_id = p.player_id AND s.match_id = 11
ORDER BY p.player_id;
```

위 쿼리는 12명을 모두 보여 준다. 그중 4명은 A 또는 B가 표시되고 8명은 NULL이다. `ON`은 오른쪽에서 어떤 행을 연결할지 정한다. 연결되는 기록이 없어도 LEFT JOIN은 왼쪽 선수를 남긴다.

마지막의 `AND s.match_id = 11`을 지우고 ORDER BY 바로 앞에 `WHERE s.match_id = 11`을 넣으면 4명만 남는다. `WHERE`는 연결이 끝난 결과에서 조건이 참인 행만 남기기 때문이다.

## 4. NULL은 0과 어떻게 다를까?

0은 값이 정해진 숫자다. NULL은 값이 없거나 알려지지 않은 상태를 나타낸다. SQL의 비교 결과에는 참과 거짓 외에 **알 수 없음**도 있다.

```sql
SELECT NULL = NULL AS equality_test,
       NULL IS NULL AS null_test,
       4 NOT IN (1, 2, 3, NULL) AS exclusion_test;
```

SQLite 결과는 차례로 NULL, 1, NULL이다. 마지막 식에서는 4가 알려지지 않은 값과도 다른지 확정할 수 없다. WHERE에 쓰면 이 행은 제외된다.

- NULL 여부는 `IS NULL` 또는 `IS NOT NULL`로 확인한다.
- `COUNT(*)`는 행을 세고 `COUNT(appearance_id)`는 출전 ID가 있는 행만 센다. [미출전 선수가 1회로 집계된 이유](../results/Q09.md)다.
- 이 프로젝트의 `appearances.player_id`는 NOT NULL이므로 [Q12의 NOT IN](../results/Q12.md)은 안전하다. 비교 목록에 NULL이 들어올 수 있다면 [B01의 NOT EXISTS](../bonus.sql)처럼 일치하는 행이 있는지 직접 검사할 수 있다.

## 5. WHERE와 HAVING은 언제 적용될까?

결과를 이해할 때는 다음 순서로 생각하면 편하다. 실제 데이터 접근 순서는 DB가 실행 계획에 따라 바꿀 수 있다.

| 순서 | 구문 | 하는 일 |
| --- | --- | --- |
| 1 | FROM, JOIN, ON | 테이블을 읽고 행을 연결한다. |
| 2 | WHERE | 묶기 전에 개별 행을 거른다. |
| 3 | GROUP BY, 집계 함수 | 같은 기준의 행을 묶고 그룹별 값을 계산한다. |
| 4 | HAVING | 조건을 만족하는 그룹을 남긴다. |
| 5 | SELECT, DISTINCT | 출력할 값을 정하고 필요한 경우 중복을 제거한다. |
| 6 | ORDER BY, LIMIT | 정렬하고 반환할 행 수를 제한한다. |

예를 들어 단식 경기 중 점수 차가 2점 이하인 경기만 찾을 때, 단식 여부는 한 경기의 정보만 봐도 알 수 있지만 점수 차는 양쪽 편을 모아야 알 수 있다.

```sql
SELECT m.match_id, MAX(s.score) - MIN(s.score) AS gap
FROM matches AS m
JOIN match_sides AS s ON s.match_id = m.match_id
WHERE m.match_type = 'singles'
GROUP BY m.match_id
HAVING MAX(s.score) - MIN(s.score) <= 2
ORDER BY m.match_id;
```

2, 3, 6, 7, 9번 경기까지 총 5행이다. 여기서 SELECT의 출력값을 `COUNT(*)`로 바꾸면 각 경기의 편 수인 2가 다섯 번 나온다. **경기 수**를 한 행으로 받으려면 [B03-C](../results/bonus.md)처럼 이 결과를 서브쿼리로 감싸고 바깥에서 행을 센다.

## 6. 정규화와 다대다 관계는 왜 필요할까?

한 선수는 여러 경기 편으로 출전할 수 있고, 복식 한 편에는 여러 선수가 속한다. 이 다대다 관계를 `appearances`가 두 개의 1:N 관계로 풀어 준다. 각 출전 행에는 어느 선수와 어느 편을 연결하는지가 담긴다.

선수 이름과 경기 정보를 출전 행에 모두 복사하면 다음 문제가 생긴다.

| 문제 | 모든 정보를 출전 행에만 저장했다면 | 현재 설계 |
| --- | --- | --- |
| 삽입 이상 | 출전 전인 선수의 정보를 넣기 어렵다. | players에 먼저 등록한다. |
| 갱신 이상 | 닉네임을 일부 행에서만 바꾸면 이름이 달라진다. | players 한 행을 수정한다. |
| 삭제 이상 | 마지막 출전 기록을 지우면 선수 정보도 사라진다. | 출전 기록을 지워도 선수는 남는다. |

이런 문제를 줄이기 위해 어떤 값이 무엇에 의해 결정되는지 따져 테이블을 나누는 과정이 정규화다. 닉네임은 선수 ID로, 한 편의 점수는 편 ID로 결정된다.

기본키와 업무 규칙도 구분해야 한다. 출전 ID가 서로 달라도 같은 편에 같은 선수를 두 번 등록할 수 있으므로 `UNIQUE(side_id, player_id)`가 필요하다. 이 제약만으로 같은 선수가 한 경기의 양쪽 편에 동시에 출전하는 것까지 막을 수는 없다.

## 7. 트랜잭션은 어떤 실수를 막아 줄까?

복식 경기 하나를 등록하려면 경기 1행, 경기 편 2행, 출전 4행이 필요하다. 마지막 선수 등록에 실패했는데 앞의 여섯 행을 이미 확정했다면 명단이 불완전하게 남는다. 하나의 트랜잭션으로 묶고 모든 작업이 성공하면 COMMIT, 중간에 실패하면 ROLLBACK하도록 처리한다.

아래 블록은 **진행 중인 트랜잭션이 없는 새 실습 연결에서 전체를 함께 실행**한다. 마지막 ROLLBACK이 변경을 취소한다.

```sql
PRAGMA foreign_keys = ON;
BEGIN;
UPDATE players SET nickname = '연습선수01' WHERE player_id = 1;
SELECT nickname FROM players WHERE player_id = 1;
ROLLBACK;
SELECT nickname FROM players WHERE player_id = 1;
```

첫 번째 조회는 연습선수01, 두 번째는 김도윤이다. SQLite에서는 한 문장이 실패해도 앞서 성공한 문장까지 항상 자동 취소되지는 않는다. 오류가 나면 애플리케이션에서 전체 작업을 취소할지 처리해야 한다.

| ACID | 경기 등록 예시 |
| --- | --- |
| 원자성(Atomicity) | 하나로 묶은 변경을 전부 확정하거나 전부 취소한다. |
| 일관성(Consistency) | 작업 전후에 데이터 규칙을 지킨다. 편당 인원처럼 스키마에 없는 규칙은 별도로 검사한다. |
| 격리성(Isolation) | 일반적인 SQLite 설정에서 다른 연결은 아직 확정하지 않은 경기 기록을 읽지 못한다. |
| 지속성(Durability) | 정상적으로 커밋한 기록은 파일 DB를 닫았다가 다시 열어도 남는다. |

외래 키는 **없는 선수의 출전**을 막고, 트랜잭션은 **여러 변경을 어디까지 함께 확정할지** 정한다. 두 기능은 함께 사용한다. SQLite의 외래 키 검사는 연결마다 트랜잭션 시작 전에 켠다.

## 8. 인덱스는 왜 컬럼 순서가 중요할까?

인덱스는 검색할 값과 해당 행을 찾는 정보를 정렬된 구조로 관리한다. 경기 일시 범위 검색에는 [Q15의 played_at 인덱스](../results/Q15.md)가 있다. 반면 특정 선수가 출전한 편을 찾는 쿼리는 다른 컬럼을 사용한다.

```sql
EXPLAIN QUERY PLAN
SELECT side_id FROM appearances WHERE player_id = 1;
```

현재 `UNIQUE(side_id, player_id)` 인덱스는 편 ID가 먼저이고 같은 편 안에서 선수 ID 순으로 정렬된다. 선수 ID만 지정하면 찾는 기록이 여러 편에 흩어질 수 있다. 선수별 조회가 자주 발생하고 데이터가 커지면 `(player_id, side_id)` 순서의 인덱스를 검토할 수 있다.

실행 계획에서 `SCAN`은 테이블이나 인덱스를 훑는 방식이고 `SEARCH`는 조건으로 탐색 범위를 좁히는 방식이다. 인덱스는 쓰기 비용과 저장 공간을 늘리므로 실제 조회 패턴과 데이터 규모를 보고 결정한다.

## 9. 날짜와 비율을 계산할 때 놓치기 쉬운 두 가지

**기간의 끝은 다음 날 0시 미만으로 둔다.** BETWEEN은 양 끝을 포함한다. 19일 23시 59분 59초를 상한으로 두면 그 뒤의 소수 초 기록을 놓칠 수 있다.

```sql
SELECT match_id, played_at
FROM matches
WHERE played_at >= '2026-12-15 00:00:00'
  AND played_at <  '2026-12-20 00:00:00'
ORDER BY played_at, match_id;
```

5~9번 경기만 남는다. 다음 기간을 20일 0시 이상으로 시작하면 두 기간이 겹치지 않는다.

**정수 나눗셈은 반올림 전에 확인한다.** SQLite에서 두 정수를 나누면 소수 부분이 사라진다. 이미 사라진 값은 ROUND로 복구할 수 없다.

```sql
SELECT 8 / 12 AS ratio,
       8 * 100 / 12 AS integer_percent,
       ROUND(8 * 100.0 / 12, 1) AS percent;
```

결과는 0, 66, 66.7이다. [B03-A](../bonus.sql)에서 100.0을 나누기 전에 곱한 이유다. 비율을 다시 정렬하거나 계산할 계획이라면 숫자로 유지하고 화면에 표시할 때 퍼센트 기호를 붙인다.

## 혼자 확인해 보기

1. 출전 기록이 없는 선수도 포함하려면 어느 테이블을 LEFT JOIN의 왼쪽에 둬야 할까?
2. 경기 유형별 편당 평균을 낼 때 출전 기록까지 JOIN하면 단식과 복식의 가중치가 어떻게 달라질까?
3. 경기 정보는 저장됐지만 두 번째 편의 저장에 실패했다. 앞선 입력을 함께 취소하려면 어느 시점에 트랜잭션을 시작해야 할까?

<details>
<summary>답 확인</summary>

1. 전체 선수 명단인 players를 왼쪽에 둔다.
2. 단식의 각 편은 한 번, 복식의 각 편은 두 번 들어간다. 인원이 규칙대로라면 유형별 평균은 각각 그대로지만 두 유형을 합친 전체 평균에서는 복식의 비중이 커진다.
3. 첫 경기 행을 입력하기 전에 시작한다. 실패하면 같은 연결에서 ROLLBACK한다.

</details>
