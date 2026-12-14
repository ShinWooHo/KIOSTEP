패스트푸드 메뉴 사진을 넣는 폴더입니다.

가게별 폴더에 "<메뉴 id>.png" 로 넣으면, 메뉴 화면에서 이모지 대신 그 사진을 보여 줍니다.
(예: burgerking/whopper.png, mcdonalds/bigmac.png, lotteria/bulgogi.png)
(넣은 뒤 flutter clean → flutter pub get → 다시 실행해야 합니다.)
사진이 없는 메뉴는 이모지가 그대로 나옵니다.
같은 이름의 메뉴(불고기버거 등)도 가게마다 달라서, 사이드·음료까지 가게별로 따로 넣습니다.
메뉴 목록은 lib/data/extra_missions.dart 에 있습니다.

버거킹 (burgerking/)
  whopper.png                 와퍼
  cheese-whopper.png          치즈와퍼
  bulgogi-whopper.png         불고기와퍼
  whopper-jr.png              와퍼주니어
  cheese-whopper-jr.png       치즈와퍼주니어
  quattro-cheese-whopper.png  콰트로치즈와퍼
  shrimp-whopper.png          통새우와퍼
  monster-whopper.png         몬스터와퍼
  garlic-bulgogi-whopper.png  갈릭불고기와퍼
  long-chicken.png            롱치킨버거
  shrimp-burger.png           슈림프버거
  bulgogi.png                 불고기버거
  cheeseburger.png            치즈버거

맥도날드 (mcdonalds/)
  bigmac.png                  빅맥
  shanghai.png                맥스파이시 상하이 버거
  bulgogi.png                 불고기 버거
  qpc.png                     쿼터파운더 치즈
  double-qpc.png              더블 쿼터파운더 치즈
  burger-1955.png             1955 버거
  mccrispy.png                맥크리스피 클래식 버거
  mcchicken.png               맥치킨
  shrimp-beef.png             슈비 버거
  shrimp.png                  슈슈 버거
  bacon-tomato.png            베이컨 토마토 디럭스
  cheeseburger.png            치즈버거
  double-bulgogi.png          더블 불고기 버거

롯데리아 (lotteria/)
  bulgogi.png                 불고기버거
  shrimp.png                  새우버거
  hanwoo.png                  한우불고기버거
  teri.png                    데리버거
  chicken.png                 치킨버거
  classic-cheese.png          클래식치즈버거
  mozzarella.png              모짜렐라 인 더 버거
  hot-crispy.png              핫크리스피치킨버거
  square-shrimp.png           리아 사각새우 더블
  trex.png                    티렉스버거
  double-x2.png               더블X2 버거
  miracle.png                 리아 미라클버거
  bibim-rice.png              전주비빔라이스버거

세 가게 공통 메뉴 (가게 폴더마다 하나씩)
  fries.png                   감자튀김
  cheesesticks.png            치즈스틱
  nuggets.png                 너겟
  cola.png                    콜라
  cider.png                   사이다
  zero.png                    제로콜라
  coffee.png                  아메리카노

직접 찍은 사진이나 사용이 허락된 사진만 넣어 주세요.
메뉴 사진은 각 회사의 저작물이라, 공개 저장소에는 올리지 않는 것이 안전합니다.
