# 설계 설명

학원에서는 한 경기=한 세트이며 대부분 단식, 일부 복식이다. 고정 팀·기수·장비·대회는 관리하지 않는다. 이미 끝난 경기만 기록한다.

## ERD

```mermaid
erDiagram
    matches ||--o{ match_sides : contains
    match_sides ||--o{ appearances : includes
    players ||--o{ appearances : plays
```

ERD는 FK 구조를 표현한다. 실제 완료 경기에는 A/B 두 편, 각 편에는 단식 1명·복식 2명이 필요하다. 이 정확한 개수는 FK만으로 보장되지 않는다.

## 데이터 사전

|테이블|컬럼|타입|의미/제약|
|---|---|---|---|
|players|player_id|INTEGER|PK, 선수 식별자|
|players|nickname|TEXT|필수, 공백만인 값 금지, UNIQUE. 실명이 아닌 서비스 내 고유 닉네임|
|matches|match_id|INTEGER|PK, 경기 식별자|
|matches|played_at|TEXT|필수, 서울 현지 시각 YYYY-MM-DD HH:MM:SS로 통일|
|matches|match_type|TEXT|필수, singles/doubles|
|match_sides|side_id|INTEGER|PK, 해당 경기의 편 식별자|
|match_sides|match_id|INTEGER|필수 FK → matches|
|match_sides|side_label|TEXT|A/B, 경기 ID와 함께 UNIQUE|
|match_sides|score|INTEGER|필수, 0 이상 정수|
|appearances|appearance_id|INTEGER|PK, 출전 기록 식별자|
|appearances|side_id|INTEGER|필수 FK → match_sides|
|appearances|player_id|INTEGER|필수 FK → players|

appearances의 (side_id, player_id)는 UNIQUE다. 같은 편에 같은 선수를 중복 등록하지 못한다.

## 한 경기의 출전 명단을 찾는 과정

11번 경기는 복식이다. `match_sides`에서 `match_id = 11`인 두 편을 찾으면 A편의 ID는 21, B편의 ID는 22다. `appearances`에서 이 두 ID에 연결된 출전 기록을 찾으면 네 행이 나온다. 각 행의 `player_id`로 닉네임을 조회하면 [Q08의 복식 명단](../results/Q08.md)이 완성된다.

`side_label`의 A와 B는 경기마다 반복된다. 그래서 출전 기록은 편을 고유하게 식별하는 `side_id`를 참조한다. 닉네임을 바꿔도 선수 ID는 유지되므로 과거 출전 기록과의 연결도 유지된다.

## 테이블 분리 기준

- 선수 정보는 여러 경기에서 재사용한다. 닉네임을 출전마다 복사하지 않는다.
- 경기 일시와 유형은 경기 전체의 정보다.
- 점수는 편의 정보다. 복식 두 선수에게 각각 저장하면 같은 점수가 중복된다.
- 출전 기록은 선수와 경기 편을 연결한다. 단식과 복식을 선수 수로 표현할 수 있다.
- 경기와 편, 편과 출전 기록, 선수와 출전 기록: 1:N 관계 3개다.
- 승자는 두 편의 점수를 비교해 계산할 수 있으므로 별도 저장하지 않는다.

## SQLite에서 주의할 점

- INTEGER PRIMARY KEY는 SQLite에서 ROWID와 연결된다. AUTOINCREMENT는 이 실습에서 필요하지 않다.
- SQLite는 타입 친화도를 사용한다. INTEGER 선언만으로 모든 입력의 타입이 강제되는 것은 아니다. 점수는 typeof CHECK도 사용한다.
- 날짜 전용 저장 타입 대신 정렬 가능한 고정 형식 TEXT를 사용했다. 유효한 달력 날짜인지까지 스키마에서 검사하지 않는다.
- FK 검사는 연결마다 PRAGMA foreign_keys = ON으로 켠다. 트랜잭션을 시작하기 전에 설정한다.
- 부모 삭제는 자식이 남아 있으면 거부한다. 자동 연쇄 삭제로 실수로 기록을 지우지 않도록 기본 NO ACTION을 사용했다.

## 이 스키마의 한계와 운영 규칙

트리거·뷰는 미션에서 금지되어 사용하지 않는다. 다음은 현재 DB 제약만으로 보장되지 않으므로 기록 후 직접 검토해야 한다.

1. 완료 경기마다 정확히 A/B 두 편 존재.
2. 단식은 편당 1명, 복식은 편당 2명.
3. 한 선수가 같은 경기 양쪽 편에 동시에 출전하지 않음.
4. 점수가 실제 경기 종료 규칙에 부합하고 동점이 아님.
5. 일시가 유효한 고정 형식 날짜임.

샘플 데이터는 위 규칙을 검사했다. 음수 점수 금지와 경기 종료 규칙 검증은 서로 다른 보장이다. 향후 실서비스에서는 저장 트랜잭션과 별도 검증이 필요하지만 이번 과제에서는 서버를 만들지 않는다.

## 샘플 구성

가상 선수 12명, 경기 12건(단식 10/복식 2), 경기 편 24행, 출전 기록 28행.
선수 9~12는 미출전이라 LEFT JOIN과 서브쿼리 실습에서 차이를 관찰할 수 있다.
동일 선수가 여러 경기에 출전하고, 점수가 같은 여러 편도 존재한다. JOIN 후 행이 늘어나는 이유와 집계 중복을 관찰한다.
