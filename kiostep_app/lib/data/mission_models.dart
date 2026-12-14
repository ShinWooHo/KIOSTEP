import 'package:material_ui/material_ui.dart';
import 'mission_tracker.dart';
import 'cafe_kiosk_layout.dart';
import 'cafe_models.dart';
import 'extra_missions.dart';
import 'hospital_models.dart';
import 'models.dart';

enum MissionLevel {
  easy('쉬움', 1),
  normal('보통', 2),
  hard('어려움', 3);

  const MissionLevel(this.label, this.stars);
  final String label;
  final int stars;
}

class Mission {
  const Mission({
    required this.id,
    required this.type,
    required this.title,
    required this.goal,
    required this.level,
    this.timeLimitSec,
    this.hints = const [],
    this.cafeGoal,
    this.cafeBrand,
    this.trainGoal,
    this.hospitalGoal,
    this.fastfoodGoal,
    this.cinemaGoal,
    this.airportGoal,
    this.story,
    this.steps = const [],
    this.credit = 0,
  });

  final String id;
  final BusinessType type;
  final String title;

  /// 화면 위 미션 배너에 계속 보여 줄 목표 문장.
  final String goal;
  final MissionLevel level;

  /// 제한 시간(초). null이면 제한 없음.
  final int? timeLimitSec;
  final List<String> hints;

  /// 카페 미션의 정답(채점 기준). 없으면 채점하지 않는 미션이다.
  final CafeMissionGoal? cafeGoal;

  /// 카페 미션을 하는 카페(paik / mega / compose). 카페 미션이 아니면 null.
  final String? cafeBrand;

  /// 해내면 받는 크레딧. 크레딧이 걸린 미션(오늘의 미션)이 아니면 0.
  final int credit;

  /// 기차 미션의 정답(채점 기준). 없으면 채점하지 않는 미션이다.
  final TrainMissionGoal? trainGoal;
  final HospitalMissionGoal? hospitalGoal;

  /// 패스트푸드·영화관·공항 미션의 정답(채점 기준). 그 업종의 미션이 아니면 null.
  final FastfoodGoal? fastfoodGoal;
  final CinemaGoal? cinemaGoal;
  final AirportGoal? airportGoal;

  /// 채점할 수 있는 미션인지(업종에 맞는 정답이 들어 있는지).
  bool get gradable =>
      cafeGoal != null ||
      trainGoal != null ||
      hospitalGoal != null ||
      fastfoodGoal != null ||
      cinemaGoal != null ||
      airportGoal != null;

  /// 미션을 하는 가게 이름(카페·패스트푸드). 가게가 정해지지 않은 업종이면 null.
  /// 가게마다 메뉴가 달라서, 미션을 보여 줄 때 늘 함께 적는다.
  String? get placeName =>
      CafeBrand.byId(cafeBrand)?.name ?? FastfoodBrand.byId(fastfoodGoal?.brand)?.name;

  /// 미션에 곁들이는 짧은 이야기(예: "손주와 공원에 다녀오는 길이에요."). 없을 수 있다.
  /// 미션 소개 화면에만 보여 주고, 연습 중 배너에는 [goal]만 보인다.
  final String? story;

  /// [goal]을 한 줄씩 나눈 것(예: "따뜻한 녹차 1잔", "쿠키 2개", "포장해 가세요").
  /// 있으면 미션 소개 화면에서 긴 문장 대신 목록으로 보여 준다.
  final List<String> steps;
}

/// 카페 미션 정답: 매장/포장, 담아야 할 메뉴, 결제 방법.
class CafeMissionGoal {
  const CafeMissionGoal({this.dining, required this.lines, this.pay});

  /// 골라야 하는 매장/포장. null이면 아무거나 괜찮다.
  final DiningOption? dining;
  final List<CafeMissionLine> lines;

  /// 결제 화면에서 골라야 하는 결제 방법. null이면 아무거나 괜찮다(예전 서버의 미션).
  final PayMethod? pay;
}

/// 카페 미션에서 담아야 할 메뉴 한 가지.
class CafeMissionLine {
  const CafeMissionLine(
    this.menuItemId,
    this.menuName,
    this.quantity, {
    this.temperature,
  });

  final String menuItemId;
  final String menuName;
  final int quantity;

  /// null이면 따뜻하게/차갑게 아무거나 괜찮다.
  final Temperature? temperature;

  bool matches(CartItem c) =>
      c.item.id == menuItemId &&
      (temperature == null || c.temperature == temperature);

  /// 예: "차갑게 카페라떼"
  String get label =>
      [if (temperature != null) temperature!.label, menuName].join(' ');
}

/// 기차 미션 정답: 도착역, 날짜, 인원, 결제 방법(그리고 필요하면 열차 종류·출발 시각).
/// 출발역은 발매기가 '지금 계신 곳'으로 정해 두므로 채점하지 않는다.
class TrainMissionGoal {
  const TrainMissionGoal({
    required this.arrival,
    required this.dayOffset,
    this.adults = 0,
    this.children = 0,
    this.seniors = 0,
    this.kind,
    this.departBeforeHour,
    this.departFromHour,
    this.departure = '서울',
    this.departTime,
    this.pay,
  });

  /// 출발역 이름(예: 부산). 미션을 하는 동안 발매기의 '지금 계신 곳'이 된다.
  final String departure;

  /// 도착역 이름(예: 대전).
  final String arrival;

  /// 미션을 하는 날로부터 며칠 뒤 표인지. 0 오늘, 1 내일, 2 모레.
  final int dayOffset;

  final int adults;
  final int children;
  final int seniors;

  /// 골라야 하는 열차 종류. null이면 아무거나 괜찮다.
  final TrainKind? kind;

  /// 이 시각(시)보다 먼저 떠나는 열차여야 한다. null이면 이 조건이 없다.
  /// "낮 12시 전" 미션은 12다(11시 59분 열차까지 된다).
  final int? departBeforeHour;

  /// 이 시각(시)이나 그 뒤에 떠나는 열차여야 한다. null이면 이 조건이 없다.
  /// "낮 12시 이후" 미션은 12다(12시 정각 열차부터 된다).
  /// 지금 기차 미션은 [departBeforeHour]와 이 값 중 하나만 12로 정해진다.
  final int? departFromHour;

  /// 이 시각("09:12")에 떠나는 열차여야 한다. null이면 시각을 정하지 않은 미션이다.
  /// 지금 서버는 이 값을 보내지 않는다(예전에 만든 미션을 읽을 때만 쓰인다).
  final String? departTime;

  /// 써야 하는 결제 방법. null이면 아무거나 괜찮다(결제 방법을 정하지 않던 예전 미션).
  final PayMethod? pay;

  /// [departTime]을 읽는 글로. 예) "09:12" → "오전 9시 12분", "14:05" → "오후 2시 5분"
  String? get departTimeText {
    final p = departTime?.split(':');
    if (p == null || p.length != 2) return null;
    final h = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    if (h == null || m == null) return null;
    final hour = h < 12 ? '오전 $h시' : (h == 12 ? '낮 12시' : '오후 ${h - 12}시');
    return m == 0 ? hour : '$hour $m분';
  }

  /// 예) "경로 2명", "어른 1명 · 어린이 1명"
  String get peopleText => [
    if (seniors > 0) '경로 $seniors명',
    if (adults > 0) '어른 $adults명',
    if (children > 0) '어린이 $children명',
  ].join(' · ');
}

class HospitalMissionGoal {
  const HospitalMissionGoal(this.service, {this.reserved = false, this.departmentId});

  final HospitalService service;
  final bool reserved;
  final String? departmentId;
}

/// 완료 화면에 도달한 방문만 채점한다.
/// [birth6]은 회원이 가입할 때 적은 생년월일 6자리(주민등록번호 앞자리)다. 값이 있으면
/// 본인 확인에서 누른 생년월일이 그것과 같아야 미션을 해낸 것으로 본다.
/// 출생연도만 있는 예전 회원은 [birthYear]로 앞 두 자리만 본다(로그인 없이 둘러볼 때는 보지 않는다).
/// 누른 숫자 자체는 저장하지 않는다.
MissionGrade? gradeHospitalMission(
  Mission mission,
  HospitalVisit visit,
  int seconds, {
  int? birthYear,
  String? birth6,
}) {
  final goal = mission.hospitalGoal;
  if (goal == null) return null;
  final reasons = <String>[];
  final wrongSteps = <String>[];
  if (birth6 != null) {
    if (visit.birth != birth6) {
      reasons.add('본인 확인의 생년월일은 가입할 때 적은 주민등록번호 앞자리 $birth6과 같아야 해요.');
      wrongSteps.add('환자 확인');
    }
  } else if (birthYear != null && visit.birthYy != birthYear % 100) {
    final yy = (birthYear % 100).toString().padLeft(2, '0');
    reasons.add('본인 확인의 생년월일은 가입할 때 적은 $birthYear년생에 맞게 $yy로 시작해야 해요.');
    wrongSteps.add('환자 확인');
  }
  if (visit.service != goal.service || visit.hasReservation != goal.reserved) {
    final action = goal.reserved ? '예약 확인' : goal.service.label;
    reasons.add('첫 화면에서 ‘$action’을 선택해 보세요.');
    wrongSteps.add('외래 무인창구');
  } else if (goal.departmentId != null && visit.department?.id != goal.departmentId) {
    reasons.add('접수할 진료과를 다시 확인해 보세요. ${mission.goal}');
    wrongSteps.add('진료과 선택');
  }
  final limit = mission.timeLimitSec;
  if (limit != null && seconds > limit) {
    reasons.add('제한 시간 ${limit ~/ 60}분을 넘겼어요.');
  }
  return MissionGrade(reasons: reasons, elapsedSec: seconds, wrongSteps: wrongSteps);
}

/// 채점 결과.
class MissionGrade {
  const MissionGrade({
    required this.reasons,
    required this.elapsedSec,
    this.wrongSteps = const [],
  });

  /// 틀린 점들. 비어 있으면 성공.
  final List<String> reasons;
  final int elapsedSec;

  /// 틀린 점이 나온 단계 이름(예: 메뉴, 인원). 단계별 실수로 센다.
  /// 제한 시간처럼 어느 단계라고 하기 어려운 것은 넣지 않는다.
  final List<String> wrongSteps;

  bool get success => reasons.isEmpty;
}

/// 카페 미션 채점. 담은 메뉴·수량·옵션, 매장/포장, 결제 방법, 제한 시간을 본다.
/// [pay]는 결제 화면에서 고른 결제 방법이다.
/// 채점 기준이 없는 미션이면 null.
MissionGrade? gradeCafeMission(
    Mission mission,
    CafeOrder order,
    int elapsedSec, {
    PayMethod? pay,
    }) {
  final goal = mission.cafeGoal;
  if (goal == null) return null;

  // 단계 이름은 카페 화면 위 단계 줄(방법, 메뉴, 확인, 결제)과 같다.
  final reasons = <String>[];
  final wrongSteps = <String>[];
  if (goal.dining != null && order.dining != goal.dining) {
    reasons.add('"${goal.dining!.label}"를 골라야 해요.');
    wrongSteps.add('방법');
  }
  var wanted = 0;
  for (final line in goal.lines) {
    wanted += line.quantity;
    final got = order.cart
        .where(line.matches)
        .fold<int>(0, (sum, c) => sum + c.quantity);
    if (got != line.quantity) {
      reasons.add('${line.label} ${line.quantity}개가 있어야 해요. (지금 $got개)');
      wrongSteps.add('메뉴');
    }
  }
  // 미션에 없는 메뉴를 담았는지 본다.
  final wantedIds = {for (final line in goal.lines) line.menuItemId};
  final strangers = {
    for (final c in order.cart)
      if (!wantedIds.contains(c.item.id)) c.item.name,
  };
  if (strangers.isNotEmpty) {
    reasons.add('미션에 없는 메뉴가 들어 있어요. (${strangers.join(', ')})');
    wrongSteps.add('메뉴');
  } else if (order.totalCount > wanted) {
    // 메뉴는 맞는데 옵션이 다른 것을 더 담은 경우.
    reasons.add('미션보다 더 많이 담았어요.');
    wrongSteps.add('메뉴');
  }
  final wantPay = goal.pay;
  if (wantPay != null && pay != wantPay) {
    reasons.add(wantPay.wrongReason(pay));
    wrongSteps.add('결제');
  }
  final limit = mission.timeLimitSec;
  if (limit != null && elapsedSec > limit) {
    reasons.add('제한 시간 ${limit ~/ 60}분을 넘겼어요.');
  }
  return MissionGrade(
    reasons: reasons,
    elapsedSec: elapsedSec,
    wrongSteps: wrongSteps,
  );
}

/// 기차 미션 채점. 도착역, 날짜, 열차 종류, 인원, 출발 시각, 결제 방법, 제한 시간을 본다.
/// [today]는 미션을 하는 날(테스트에서 날짜를 정할 때 쓴다).
/// 채점 기준이 없는 미션이면 null.
MissionGrade? gradeTrainMission(
    Mission mission,
    TrainBookingDraft draft,
    int elapsedSec, {
      DateTime? today,
    }) {
  final goal = mission.trainGoal;
  if (goal == null) return null;

  // 단계 이름은 기차 화면 위 단계 줄(도착역, 날짜, 종류, 인원, 열차, 결제)과 같다.
  final reasons = <String>[];
  final wrongSteps = <String>[];
  if (draft.arrival?.name != goal.arrival) {
    reasons.add('${goal.arrival}역으로 가는 표여야 해요. (고른 곳: ${draft.arrival?.name ?? '없음'})');
    wrongSteps.add('도착역');
  }

  final now = today ?? DateTime.now();
  final want = DateTime(now.year, now.month, now.day + goal.dayOffset);
  final got = draft.date;
  if (got == null ||
      got.year != want.year ||
      got.month != want.month ||
      got.day != want.day) {
    const words = ['오늘', '내일', '모레'];
    final word = goal.dayOffset < words.length ? '${words[goal.dayOffset]} ' : '';
    reasons.add('$word${want.month}월 ${want.day}일 표여야 해요.');
    wrongSteps.add('날짜');
  }

  if (goal.kind != null && draft.kind != goal.kind) {
    reasons.add('${goal.kind!.label}를 골라야 해요.');
    wrongSteps.add('종류');
  }

  if (draft.adults != goal.adults ||
      draft.children != goal.children ||
      draft.seniors != goal.seniors) {
    reasons.add('${goal.peopleText} 표여야 해요. (지금 ${draft.peopleText})');
    wrongSteps.add('인원');
  }

  String hourText(int h) => h < 12 ? '오전 $h시' : (h == 12 ? '낮 12시' : '오후 ${h - 12}시');

  final hour = goal.departBeforeHour;
  final train = draft.train;
  if (hour != null && train != null) {
    final departHour = int.tryParse(train.departTime.split(':').first) ?? 24;
    if (departHour >= hour) {
      reasons.add('${hourText(hour)} 전에 떠나는 열차를 골라야 해요. (고른 열차: ${train.departTime})');
      wrongSteps.add('열차');
    }
  }

  final fromHour = goal.departFromHour;
  if (fromHour != null && train != null) {
    final departHour = int.tryParse(train.departTime.split(':').first) ?? -1;
    if (departHour < fromHour) {
      reasons.add('${hourText(fromHour)} 이후에 떠나는 열차를 골라야 해요. (고른 열차: ${train.departTime})');
      wrongSteps.add('열차');
    }
  }

  final time = goal.departTime;
  if (time != null && train != null && train.departTime != time) {
    reasons.add(
      '${goal.departTimeText ?? time}에 떠나는 열차를 골라야 해요. (고른 열차: ${train.departTime})',
    );
    wrongSteps.add('열차');
  }

  final pay = goal.pay;
  if (pay != null && draft.payMethod != pay) {
    reasons.add(pay.wrongReason(draft.payMethod));
    wrongSteps.add('결제');
  }

  final limit = mission.timeLimitSec;
  if (limit != null && elapsedSec > limit) {
    reasons.add('제한 시간 ${limit ~/ 60}분을 넘겼어요.');
  }
  return MissionGrade(
    reasons: reasons,
    elapsedSec: elapsedSec,
    wrongSteps: wrongSteps,
  );
}

/// 미션을 어떻게 했는지. 통계에서 말로 할 때와 버튼으로 할 때를 비교한다.
/// 시작할 때 고르지 않는다. 미션 중 마이크로 한 번이라도 말했으면 [voice], 아니면 [touch]다
/// ([inputModeOf]).
enum InputMode {
  voice('VOICE', '말로 하기', '마이크를 누르고 말해요', Icons.mic),
  touch('TOUCH', '버튼으로 하기', '화면을 눌러서 골라요', Icons.touch_app);

  const InputMode(this.code, this.label, this.hint, this.icon);

  /// 서버에 보내는 값.
  final String code;
  final String label;
  final String hint;
  final IconData icon;
}

/// 지금 진행 중인 미션. 화면 공통 틀(KioskScaffold)이 이 값을 보고 미션 배너를 띄웁니다.
final ValueNotifier<Mission?> currentMission = ValueNotifier<Mission?>(null);

/// 미션 한 번을 어떻게 했는지 단계별 기록으로 정한다.
/// 마이크로 한 번이라도 말해 봤으면(알아듣지 못했어도) 말로 한 것, 아니면 버튼으로 한 것이다.
/// 말과 버튼을 섞어서 해도 말로 한 것으로 센다.
InputMode inputModeOf(List<MissionStepRecord> steps) =>
    steps.any((s) => s.voiceTry > 0) ? InputMode.voice : InputMode.touch;

DateTime? _missionStartedAt;

/// 미션을 시작한다. 이때부터 시간을 잰다.
void startMission(Mission mission) {
  _missionStartedAt = DateTime.now();
  missionTracker.start();
  currentMission.value = mission;
}

/// 미션을 끝낸다(완료했거나 도중에 나감).
void endMission() {
  currentMission.value = null;
  _missionStartedAt = null;
  missionTracker.stop();
}

/// 미션을 시작한 뒤 지난 시간(초). 진행 중인 미션이 없으면 0.
int get missionElapsedSec {
  final started = _missionStartedAt;
  return started == null ? 0 : DateTime.now().difference(started).inSeconds;
}
