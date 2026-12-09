# KIOSTEP

## 영화관 데이터 수집과 조회

영화관은 열차처럼 수집과 조회를 분리한다. 수집 서버가 KOBIS 전날 일별 박스오피스와 TMDB 정보를 MariaDB의 `cinema_movie`에 저장한다. `GET /api/cinema/movies`와 영화 미션은 키 없이 같은 DB에서 가장 최근 집계일의 영화만 읽는다. 수집한 서버와 다른 DB를 사용하는 경우에는 해당 DB에도 최초 수집 또는 영화 테이블 이관이 필요하다.

### 수집 서버

1. 프로젝트 루트에서 실행한다. 기존 로컬 설정 파일 `src/main/java/com/example/kiostep/cinema/cinema.properties` 또는 `application-local.properties`에 `kobis.key`, `tmdb.key`, `cinema.import-on-start=true`를 설정한다. 두 파일은 Git 제외 대상이다.
2. 서버 시작 시 한국 기준 전날 자료가 없으면 수집한다. 실행 중에도 매일 한국 시각 06시, 12시, 18시에 확인하며, 해당 집계일이 이미 저장돼 있으면 외부 API를 호출하지 않는다.
3. 한국어 제목과 개봉일이 일치하고 포스터가 확인된 작품만 원래 순위대로 저장한다. 검색 장애나 빈 결과로 이전 자료를 지우지 않는다. 러닝타임만 누락되면 시간표에 예상 120분을 사용한다.

### 조회 서버

기본값은 `cinema.import-on-start=false`다. MariaDB 연결 정보만 설정하면 수집 서버가 저장한 데이터를 쓸 수 있다. 저장한 집계일 이후에도 상영 회차와 요금은 조회 시점의 한국 시각을 기준으로 계산한다. 포스터는 Flutter가 저장된 TMDB 이미지 URL로 불러온다.

새 Docker 볼륨은 `db/init/03-cinema.sql`을 자동 실행한다. 기존 볼륨에서는 기본 JPA 설정(`ddl-auto=update`)으로 테이블이 추가된다. 스키마 변경을 끈 서버라면 같은 SQL을 먼저 실행한다. 볼륨을 초기화할 필요는 없다.

```sql
SELECT snapshot_date, rank_no, title, runtime_minutes
FROM cinema_movie
WHERE snapshot_date = (SELECT MAX(snapshot_date) FROM cinema_movie)
ORDER BY rank_no;
```

최초 수집 전에는 영화 API의 `movies`와 `times`가 비어 있고 영화 미션 생성은 HTTP 503을 반환한다. 백엔드는 샘플 영화를 넣지 않는다. 기존 Flutter 앱은 빈 목록이거나 서버에 연결되지 않으면 자체 오프라인 연습 목록을 표시한다.
