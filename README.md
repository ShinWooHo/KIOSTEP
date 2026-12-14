# KIOSTEP (키오스텝)

## 1. 앱 소개

고령층이 휴대폰으로 키오스크 사용을 미리 연습하는 앱입니다.
카페·기차·병원·패스트푸드·영화관·공항 6종 키오스크를 실제와 비슷하게 구현했고, 연습할 때마다 화면 배치가 바뀝니다.
안내를 따라 하는 **연습하기**와 목표만 받고 혼자 해내는 **미션하기**로 연습하고, 결과는 기록과 통계로 남습니다.

- 앱: Flutter (`kiostep_app/`)
- 서버: Spring Boot (루트 `src/`)
- DB: MariaDB (`db/init/`, `docker-compose.yml`)
- AI: Ollama 로컬 모델

## 2. 핵심 기능

| 기능 | 설명 |
|---|---|
| 키오스크 6종 | 카페(빽다방·메가MGC커피·컴포즈커피), 기차 승차권, 병원 접수·수납, 패스트푸드, 영화관 예매, 공항 셀프 체크인 |
| 연습하기 / 미션하기 | 단계 안내를 따라 연습하거나, 목표·제한 시간만 받고 혼자 해낸다 |
| 바뀌는 배치 | 연습마다 분류 위치·메뉴 모양·버튼 순서가 바뀐다 |
| AI 미션 생성 | 서버가 메뉴·실제 시간표로 정답을 정하고, AI가 상황 문장을 만든다 |
| 채점 · 기록 | 단계별 채점, 틀린 단계·걸린 시간 기록, 성공률 그래프, PDF 보고서 |
| 음성 | 화면 안내 읽어 주기(TTS), 말로 메뉴·좌석 고르기(음성 인식) |
| 얼굴로 나이 확인 | 가입할 때 사진으로 나이를 어림해 음성 안내·직관적인 화면을 권한다 |
| 오늘의 미션 · 크레딧 | 매일 미션을 해내면 크레딧, 크레딧샵에서 교환권으로 바꾼다 |
| 화면 설정 | 새 화면 / 직관적인 화면 선택, 글씨 크기 3단계(화면 전체 크기 함께 조절), 음성 크기·빠르기 |
| 실제 데이터 | 열차 시간표, 인천공항 출발편, 박스오피스 영화·포스터 |

## 3. 필요한 모델 · 환경설정

### 개발 환경

| 항목 | 버전 |
|---|---|
| JDK | 21 |
| Flutter | 3.50 이상 (Dart 3.14) |
| Spring Boot | 4.1 |
| MariaDB | 11.4 (Docker) |
| Android Studio / Android SDK | 에뮬레이터·휴대폰 실행 |

### AI 모델

| 모델 | 용도 |
|---|---|
| Ollama `qwen3.5:9b` | 미션 상황 문장 생성, 얼굴 사진으로 나이 어림 |

```bash
ollama pull qwen3.5:9b
ollama serve                # http://localhost:11434
```

### 서버 설정 (`application-local.properties`)

저장소 루트에 만들고 아래 값을 적습니다. Git에는 올리지 않습니다.

```properties
spring.datasource.password=DB 비밀번호
tago.service-key=공공데이터포털 TAGO 열차정보 인증키
airport.service-key=공공데이터포털 인천국제공항공사 인증키
kobis.key=KOBIS 오픈API 키
tmdb.key=TMDB API 키
```

## 4. 실행 방법

### ① DB

```bash
docker compose up -d        # 처음 실행 때 db/init/*.sql로 테이블과 기본 데이터 생성
```

### ② AI

```bash
ollama serve
```

### ③ 서버

```bash
./gradlew bootRun           # http://localhost:8080, API 문서 /swagger-ui.html
```

### ④ 앱

```bash
cd kiostep_app
flutter pub get
flutter run                                                                   # 에뮬레이터 (10.0.2.2:8080 자동 연결)
flutter run --dart-define=SERVER_URL=http://<서버 PC 주소>:8080                 # 실제 휴대폰
flutter build apk --debug --dart-define=SERVER_URL=http://<서버 PC 주소>:8080   # 휴대폰용 APK
```
