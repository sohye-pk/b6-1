# 탁구 기록으로 이해하는 DB 기본 원리

[구두 평가 답변](oral-review.md)을 공부한 뒤, 쿼리를 조금 바꾸면 결과가 왜 달라지는지 직접 확인하는 실습이다. 예제는 [초기 데이터](../seed.sql) 기준이다. Q13과 Q14를 실행했다면 프로젝트 루트에서 `python scripts/setup_db.py concepts.db`로 새 DB를 만들어 사용한다.

## SELECT는 어떤 순서로 처리될까?

**SQL은 SELECT부터 쓰지만, 결과를 이해할 때는 FROM부터 읽는다.** 먼저 어디에서 어떤 행을 가져올지 정하고, 마지막에 어떤 순서로 몇 행을 보여 줄지 정한다.

| 작성 순서 | 논리적 처리 순서 |
| --- | --- |
| 1. SELECT DISTINCT | 1. FROM → JOIN의 ON 조건으로 행 연결 |
| 2. FROM, JOIN, ON | 2. WHERE로 개별 행 필터링 |
| 3. WHERE | 3. GROUP BY로 묶고 집계값 계산 |
| 4. GROUP BY | 4. HAVING으로 그룹 필터링 |
| 5. HAVING | 5. SELECT로 출력할 열과 계산식 결정 |
| 6. ORDER BY | 6. DISTINCT로 중복된 결과 행 제거 |
| 7. LIMIT, OFFSET | 7. ORDER BY로 정렬 |
| | 8. OFFSET만큼 건너뛰고 LIMIT만큼 반환 |

이 순서는 **한 SELECT문의 결과가 정해지는 논리**를 설명한다. 실제 SQLite가 매번 테이블 전체를 읽고 각 단계의 결과를 따로 저장한다는 뜻은 아니다. 예를 들어 인덱스로 필요한 범위만 읽거나 이미 정렬된 순서를 활용할 수 있다. 실제 접근 방식은 [실행 계획](../results/Q15.md)에서 확인한다.

이 표는 일반적인 단일 SELECT문 기준이다. 서브쿼리가 있다면 안쪽 SELECT가 반환하는 값이나 행을 먼저 파악한 뒤 바깥쪽에서 어디에 쓰는지 확인한다. 실제로 안쪽 쿼리가 항상 먼저 한 번만 실행되는 것은 아니다.

### 예제 하나를 처음부터 끝까지 따라가기

**단식 경기에서 양쪽 점수의 합이 20점 이상인 경우, 서로 다른 합계 중 높은 두 값은 무엇일까?**

```sql
SELECT DISTINCT SUM(s.score) AS total_score
FROM matches AS m
JOIN match_sides AS s ON s.match_id = m.match_id
WHERE m.match_type = 'singles'
GROUP BY m.match_id
HAVING SUM(s.score) >= 20
ORDER BY total_score DESC
LIMIT 2 OFFSET 0;
```

| 단계 | 데이터가 어떻게 바뀌나? | 남은 결과 |
| --- | --- | --- |
| FROM | 경기 목록을 출발점으로 삼는다. | 경기 12건 |
| JOIN … ON | 경기 ID가 같은 A편과 B편을 연결한다. | 편 24행 |
| WHERE | 복식 두 경기의 네 편을 제외한다. | 단식 20행 |
| GROUP BY + SUM | 같은 경기의 두 편을 묶어 점수를 더한다. | 경기 10개 그룹 |
| HAVING | 합계가 20점 이상인 그룹을 남긴다. | 경기 ID 2, 3, 6, 7, 9 |
| SELECT | 합계만 출력하고 열 이름을 total_score로 붙인다. | 20, 22, 22, 20, 24 |
| DISTINCT | 같은 합계는 한 번만 남긴다. | 20, 22, 24 |
| ORDER BY | 큰 합계부터 정렬한다. | 24, 22, 20 |
| OFFSET과 LIMIT | 0개를 건너뛰고 앞에서 두 행을 반환한다. | **24, 22** |

정렬 전의 숫자 나열은 계산을 설명하기 위한 예시다. ORDER BY가 없으면 반환 순서는 보장되지 않는다.

- **왜 WHERE에 SUM을 쓸 수 없을까?** 이 단계에서는 경기별 합계가 아직 없다. 개별 행의 경기 유형은 WHERE에서, 그룹의 합계는 HAVING에서 검사한다.
- **왜 DISTINCT를 써도 22점 경기가 두 개 나올 수 있을까?** SELECT에 경기 ID까지 넣으면 (3, 22)와 (6, 22)는 서로 다른 행이다. DISTINCT는 출력하는 열 전체의 조합을 비교한다.
- **두 번째와 세 번째 값이 필요하면?** 위 예제의 마지막 줄을 `LIMIT 2 OFFSET 1`로 바꾸면 24를 건너뛰고 22와 20을 반환한다.

### 합계의 순위와 경기의 순위는 어떻게 다를까?

이번에는 **합계가 높은 단식 경기 두 건**을 찾는다. 합계가 같으면 경기 ID가 작은 경기를 먼저 뽑는다.

```sql
SELECT m.match_id, SUM(s.score) AS total_score
FROM matches AS m
JOIN match_sides AS s ON s.match_id = m.match_id
WHERE m.match_type = 'singles'
GROUP BY m.match_id
HAVING SUM(s.score) >= 20
ORDER BY total_score DESC, m.match_id ASC
LIMIT 2;
```

결과는 9번 경기(24점), 3번 경기(22점)다. 6번 경기도 22점이지만 두 번째 정렬 기준 때문에 3번이 먼저 나온다. LIMIT으로 일부만 가져올 때는 동점 처리 기준까지 정해야 같은 데이터에서 같은 경기를 고를 수 있다.

## SQL을 읽기 위한 기본 용어

| 용어 | 이 프로젝트에서의 의미 |
| --- | --- |
| 데이터베이스와 DBMS | `practice.db`는 데이터를 담은 파일이고 SQLite는 그 데이터를 저장하고 조회하는 소프트웨어다. |
| 스키마 | 테이블, 열, 자료형, 키와 제약조건을 정의한 구조다. [schema.sql](../schema.sql)에서 확인한다. |
| 행과 열 | players의 한 행은 선수 한 명이다. nickname 열은 각 선수의 닉네임을 담는다. |
| 기본키와 외래 키 | 기본키는 행을 식별하고, 외래 키는 다른 행을 참조한다. 같은 선수 ID가 여러 출전 행에 나타날 수 있다. |
| 별칭 AS | `matches AS m`은 쿼리 안에서 테이블을 m으로 부른다. `AS total_score`는 결과 열에 이름을 붙인다. 원래 테이블 이름과 열 이름은 그대로다. |
| 리터럴과 식 | `'singles'`는 고정된 문자열이고 `a.score - b.score`는 행의 값으로 계산하는 식이다. |

### SELECT, CREATE, INSERT는 어떻게 구분할까?

| 목적 | 대표 구문 | 프로젝트 예시 |
| --- | --- | --- |
| 구조 정의(DDL) | CREATE, ALTER, DROP | 테이블이나 인덱스를 만들고 구조를 변경한다. |
| 데이터 변경(DML) | INSERT, UPDATE, DELETE | 선수를 등록하고 닉네임을 바꾸거나 선수 행을 삭제한다. |
| 데이터 조회 | SELECT | 출전 명단을 읽는다. 분류에 따라 DQL로 구분하거나 DML에 포함한다. |
| 트랜잭션 제어 | BEGIN, COMMIT, ROLLBACK | 여러 변경을 묶고 확정하거나 취소한다. |

CRUD에서 Create는 **데이터 한 건을 등록하는 INSERT**에 해당한다. DELETE는 행을 지우고 DROP TABLE은 테이블 자체를 제거한다. UPDATE와 DELETE에서 WHERE를 생략하면 모든 행이 대상이 되므로 같은 조건으로 SELECT를 먼저 실행해 범위를 확인한다.

### AND와 OR가 섞이면 어떤 조건부터 적용될까?

괄호가 없으면 AND가 OR보다 먼저 묶인다. 예를 들어 **1번 또는 11번 경기의 A편만** 조회하려고 한다.

```sql
SELECT match_id, side_label
FROM match_sides
WHERE (match_id = 1 OR match_id = 11) AND side_label = 'A'
ORDER BY match_id;
```

괄호를 빼면 1번 경기에는 A편 조건이 적용되지 않아 1번 B편까지 나온다. 같은 열의 여러 값 중 하나를 찾을 때는 `WHERE match_id IN (1, 11) AND side_label = 'A'`로 써도 된다.

### 일반 함수와 집계 함수는 결과 행 수가 어떻게 다를까?

- `ABS(a.score - b.score)`는 각 행에서 점수 차의 절댓값을 계산한다. 입력이 12행이면 계산값도 12개다.
- `AVG(score)`는 여러 행에서 평균 하나를 계산한다. GROUP BY가 없으면 전체를 한 그룹으로 보고, GROUP BY가 있으면 그룹별로 계산한다.
- `ROUND(AVG(score), 1)`은 평균을 먼저 계산한 뒤 소수점 첫째 자리까지 반올림한다. 괄호 안의 식부터 읽으면 된다.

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
