# B6-1 · 학원 탁구 경기 기록 DB

한 경기=한 세트, 단식 중심·일부 복식인 학원 탁구를 기록하는 SQL 실습이다.
**15개 핵심 쿼리는 학습자가 직접 작성한다. queries.sql에는 조건만 있으며 정답은 없다.**

## DB 추천: SQLite

서버 설치·계정·포트 설정 없이 파일 하나로 실습할 수 있어 3일 동안 모델링과 SQL에 집중하기 좋다. 미션에서도 SQLite를 허용한다. 이후 다중 사용자 서비스나 서버 운영 학습에서는 PostgreSQL 등을 별도로 검토할 수 있다.

- [SQLite 적합한 사용 사례](https://www.sqlite.org/whentouse.html)
- [SQLite FK 공식 문서](https://www.sqlite.org/foreignkeys.html)
- [SQLite CLI 공식 문서](https://www.sqlite.org/cli.html)

## 파일

|파일|역할|
|---|---|
|schema.sql|4개 테이블 생성, PK/FK/NOT NULL/UNIQUE/CHECK|
|seed.sql|가상 데이터 입력: 선수 12, 경기 12, 경기 편 24, 출전 28|
|queries.sql|15문제 조건과 빈 SQL 풀이 칸|
|docs/design.md|ERD, 데이터 사전, 설계 이유와 한계|
|docs/study-plan.md|3일 학습 순서, 평가 질문|
|docs/checklist.md|필수 요구사항 체크리스트|
|results/|직접 실행한 결과를 남길 템플릿|
|scripts/setup_db.py|선택: Python 표준 라이브러리로 초기 DB 생성|

## 시작하기

저장소를 내려받아 최상위 폴더에서 실행한다. Python 3가 있으면 별도 패키지 설치 없이:

```sh
python scripts/setup_db.py practice.db
```

환경에 따라 python 대신 python3 또는 Windows의 py를 사용한다. 기존 파일은 덮어쓰지 않는다. 다시 초기 데이터가 필요하면 practice2.db처럼 새 이름을 사용한다.

SQLite CLI를 설치했다면:

```sh
sqlite3 practice.db
```

새 연결에서 아래를 실행한다. SQLite 전용 명령이다.

```sql
PRAGMA foreign_keys = ON;
PRAGMA foreign_keys;
```

두 번째 결과가 1인지 확인한다. 매 연결에서, 트랜잭션 시작 전에 켠다.
CLI 출력은 `.headers on`, `.mode column`으로 읽기 쉽게 바꿀 수 있다.
GUI SQL 편집기를 사용해도 DB 파일을 열고 동일하게 FK를 활성화한다.

Python 보조 도구 없이 **비어 있는 새 DB**에서 직접 실습하려면 schema.sql → seed.sql 순서로 실행한다. CLI에서는:

```text
.read schema.sql
.read seed.sql
```

두 SQL 파일은 재실행용 삭제 명령을 포함하지 않는다. 기존 데이터에 반복 실행하면 중복 오류가 나는 것이 정상이다.

## 직접 풀기

1. docs/design.md를 읽고 단식·복식 데이터가 저장되는 위치를 확인한다.
2. queries.sql에서 한 문제씩 SQL을 작성하고 선택 실행한다.
3. results/Q01.md부터 실제 SQL과 결과를 기록한다.
4. Q01~Q12를 먼저 수행하고 Q13~Q15를 순서대로 실행한다.
5. docs/checklist.md를 점검한다. 마지막 인덱스 생성도 직접 풀어야 하므로 schema.sql에는 검색용 인덱스를 미리 만들지 않았다. UNIQUE를 위한 내부 인덱스는 별개다.

미션은 로컬 SQL 실습이다. API·웹 화면·뷰·프로시저·트리거를 만들지 않는다.

## 현재 상태

스키마·샘플 데이터·학습 문서 준비 완료. 15문제 풀이와 개인 실행 증빙은 미완료다.
AI가 초안을 작성하고 샘플/제약조건을 검증했다. 본인이 실행하고 설계 이유를 이해한 뒤 제출한다. 개인 회고와 해결 경험은 대신 작성하지 않았다.
