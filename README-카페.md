# KioStep 카페 키오스크 (백엔드 + 앱 연동)

고령층 키오스크 연습 앱 중 **카페 모의 주문**을 Spring Boot 서버 + MariaDB로 구현하고,
Flutter 앱을 실제 API에 연결했다. 실제 결제망과는 연결하지 않는 가상 주문이다.

## 스택
- 서버: Java 21 · Spring Boot 4.1.2 · Spring Data JPA · springdoc(Swagger) · Validation
- DB: MariaDB (`kiostep`), 테스트는 H2 메모리 DB
- 앱: Flutter · dio (네트워크)

## 기능 추적표 (카페 MVP)

| 기능 ID | 기능 | API | 서버 클래스 | 앱 연결 | 테스트 |
|---|---|---|---|---|---|
| F-C01 | 메뉴 분류 조회 | `GET /api/cafe/categories` | CafeController·CafeService | cafe_repository.dart → cafe_menu_screen | CafeServiceTest.F_C04 |
| F-C02 | 메뉴 목록 조회 | `GET /api/cafe/menu` | CafeController·CafeService | cafe_repository.dart → cafe_menu_screen | CafeServiceTest.F_C04 |
| F-C03 | 모의 주문 생성 | `POST /api/cafe/orders` | CafeController·CafeService | cafe_payment_screen | CafeServiceTest.F_C03 (합계·품절) |
| F-C04 | 초기 메뉴 시드 | (구동 시 자동) | CafeDataInitializer | — | CafeServiceTest.F_C04 |

## 실행 방법

### 1. DB (최초 1회)
DBeaver에서:
```sql
CREATE DATABASE kiostep CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
```

### 2. 서버 (IntelliJ 또는 터미널)
- `application.properties`에 MariaDB 접속: `localhost:3306/kiostep`, 계정 `root`
- IntelliJ: `KiostepApplication` 실행(▶)
- 터미널: `./gradlew bootRun`
- 구동되면 메뉴 15개 자동 시드. Swagger: http://localhost:8080/swagger-ui.html

### 3. 앱 (Android Studio)
- `kiostep_app`에서 `flutter run`
- 서버 주소: 에뮬레이터는 `http://10.0.2.2:8080` 자동 사용 (cafe_repository.dart)
- **서버가 꺼져 있어도** 앱은 목업 메뉴로 동작한다(데모 끊김 방지).

## 테스트
```
./gradlew test          # 서버: F-C01~C04
flutter analyze         # 앱 정적 분석
```

## 가정 / 메모
- 메뉴 구성·가격은 앱의 기존 MockCafeData와 동일하게 맞췄다.
- 단가·합계는 서버가 다시 계산한다(사이즈 크게 +500원). 앱이 보낸 금액을 신뢰하지 않음.
- DB 비밀번호는 저장소에 올리지 않는다. 프로젝트 루트에 `application-local.properties`를 만들고 `spring.datasource.password=내비밀번호` 한 줄을 적는다(.gitignore 처리됨).
- 회원/JWT·음성·AI·얼굴인식은 이번 범위에서 제외(카페 주문만).

## 남은 작업(선택)
- 주문 내역 조회 API / 관리자용 메뉴 CRUD
- 로그인(Spring Security + JWT) 연동
- 비밀번호 환경변수화, 운영 CORS 범위 축소
