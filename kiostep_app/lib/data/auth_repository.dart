import 'package:dio/dio.dart';

import 'cafe_repository.dart';

/// 로그인한 회원 정보.
class Member {
  const Member({
    required this.memberId,
    required this.loginId,
    required this.name,
    this.birthYear,
    this.birthDate,
    this.ageVerified = false,
    this.ageVerifyExpired = false,
    this.credit = 0,
  });

  final int memberId;
  final String loginId;
  final String name;
  final int? birthYear;

  /// 생년월일(주민등록번호 앞자리로 받은 것). 예전에 출생연도만 적고 가입한 회원은 null.
  final DateTime? birthDate;

  /// 생년월일 6자리(예: 550312). 병원 본인 확인에서 이 숫자를 눌러야 미션이 인정된다.
  String? get birth6 => birthDate == null ? null : birthDigits(birthDate!);

  /// F-A01 얼굴이 출생연도와 맞는다고 확인됐고, 그 확인이 아직 유효한지(일주일).
  /// 유효한 회원만 크레딧을 쌓고 쓸 수 있다.
  final bool ageVerified;

  /// F-A02 확인한 적은 있지만 일주일이 지나 다시 확인해야 하는지.
  final bool ageVerifyExpired;

  /// F-CR01 지금 가진 크레딧.
  final int credit;

  factory Member.fromJson(Map<String, dynamic> json) => Member(
        memberId: json['memberId'] as int,
        loginId: json['loginId'] as String,
        name: json['name'] as String,
        birthYear: json['birthYear'] as int?,
        birthDate: DateTime.tryParse(json['birthDate'] as String? ?? ''),
        ageVerified: json['ageVerified'] as bool? ?? false,
        ageVerifyExpired: json['ageVerifyExpired'] as bool? ?? false,
        credit: json['credit'] as int? ?? 0,
      );

  /// 나이 확인을 마친 같은 회원.
  Member withAgeVerified() => withAgeVerification(expired: false);

  Member withAgeVerification({required bool expired}) => Member(
        memberId: memberId,
        loginId: loginId,
        name: name,
        birthYear: birthYear,
        birthDate: birthDate,
        ageVerified: !expired,
        ageVerifyExpired: expired,
        credit: credit,
      );
}

/// 생년월일을 주민등록번호 앞자리 모양(YYMMDD)으로 쓴다. 예) 1955-03-12 → 550312
String birthDigits(DateTime d) =>
    '${(d.year % 100).toString().padLeft(2, '0')}'
    '${d.month.toString().padLeft(2, '0')}'
    '${d.day.toString().padLeft(2, '0')}';

/// 주민등록번호 앞자리(YYMMDD)를 생년월일로 읽는다. 없는 날짜면 null.
/// 앞 두 자리가 올해보다 크면 1900년대, 아니면 2000년대로 본다(예: 55 → 1955, 05 → 2005).
DateTime? parseBirthDigits(String digits, {DateTime? today}) {
  if (!RegExp(r'^\d{6}$').hasMatch(digits)) return null;
  final now = today ?? DateTime.now();
  final yy = int.parse(digits.substring(0, 2));
  final mm = int.parse(digits.substring(2, 4));
  final dd = int.parse(digits.substring(4, 6));
  final year = yy > now.year % 100 ? 1900 + yy : 2000 + yy;
  final date = DateTime(year, mm, dd);
  // DateTime은 13월이나 2월 30일을 다음 달로 넘겨 버리므로 그대로인지 본다.
  if (date.year != year || date.month != mm || date.day != dd) return null;
  if (date.isAfter(now)) return null;
  return date;
}

/// 회원가입·로그인 실패. [message]는 화면에 그대로 보여 줄 안내문.
class AuthException implements Exception {
  const AuthException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
}

/// 회원 백엔드(Spring Boot) 연동.
/// F-M01 회원가입 / F-M02 로그인 / F-M03 내 정보.
/// 카페 메뉴와 달리 목업으로 떨어지지 않는다. 서버에 못 붙으면 실패로 알린다.
class AuthRepository {
  AuthRepository({Dio? dio}) : _dio = dio ?? _defaultDio();

  final Dio _dio;

  /// 지금 로그인한 회원. 로그인 없이 둘러보는 중이면 null.
  /// 앱을 끄면 사라진다(토큰 저장은 아직 없음).
  static Member? current;

  static Dio _defaultDio() => Dio(BaseOptions(
        baseUrl: CafeRepository.baseUrl,
        connectTimeout: const Duration(seconds: 3),
        receiveTimeout: const Duration(seconds: 5),
      ));

  /// 입력한 아이디를 기존 회원이 사용하는지 서버에 확인한다.
  Future<bool> isLoginIdAvailable(String loginId) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/api/auth/check-id',
        queryParameters: {'loginId': loginId.trim()},
      );
      final available = res.data?['available'];
      if (available is bool) return available;
    } on DioException {
      throw const AuthException('아이디를 확인하지 못했어요. 잠시 후 다시 눌러 주세요.');
    }
    throw const AuthException('서버의 중복확인 응답을 읽지 못했어요.');
  }

  /// 회원가입 직전에도 서버에서 아이디 중복을 확인한다.
  Future<Member> signup({
    required String loginId,
    required String password,
    required String name,
    required DateTime birthDate,
  }) =>
      _post('/api/auth/signup', {
        'loginId': loginId,
        'password': password,
        'name': name,
        'birthYear': birthDate.year,
        'birthDate': _isoDate(birthDate),
      });

  /// 가입 직후 생년월일을 고친다(얼굴 확인에서 '생년월일 고치기'). 나이 확인은 다시 받아야 한다.
  Future<Member> changeBirthDate(int memberId, DateTime birthDate) =>
      _send('PUT', '/api/members/$memberId/birth-date', {
        'birthDate': _isoDate(birthDate),
      });

  static String _isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// F-M02 로그인. 성공하면 [current]에 기억한다.
  Future<Member> login({
    required String loginId,
    required String password,
  }) async {
    final member = await _post('/api/auth/login', {
      'loginId': loginId,
      'password': password,
    });
    current = member;
    return member;
  }

  /// F-M03 로그인한 회원의 지금 정보(가진 크레딧, 나이 확인이 유효한지)를 서버에서 다시 읽어
  /// [current]를 바꾼다. 로그인하지 않았거나 서버에 못 붙으면 null.
  Future<Member?> refresh() async {
    final member = current;
    if (member == null) return null;
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/api/members/${member.memberId}',
      );
      final fresh = Member.fromJson(res.data!);
      // 조회 중 로그인이나 인증 상태가 바뀌면 이전 응답으로 덮어쓰지 않는다.
      if (!identical(current, member) || fresh.memberId != member.memberId) {
        return null;
      }
      return current = fresh;
    } catch (_) {
      return null;
    }
  }

  Future<Member> _post(String path, Map<String, dynamic> body) =>
      _send('POST', path, body);

  Future<Member> _send(String method, String path, Map<String, dynamic> body) async {
    try {
      final res = await _dio.request<Map<String, dynamic>>(
        path,
        data: body,
        options: Options(method: method),
      );
      return Member.fromJson(res.data!);
    } on DioException catch (e) {
      // 서버가 보낸 안내문({"message": ...})이 있으면 그대로 쓴다.
      final data = e.response?.data;
      final status = e.response?.statusCode;
      if (data is Map && data['message'] is String) {
        throw AuthException(data['message'] as String, statusCode: status);
      }
      if (status == 409) {
        throw const AuthException('이미 사용 중인 아이디예요.', statusCode: 409);
      }
      throw const AuthException('서버에 연결하지 못했어요. 잠시 후 다시 눌러 주세요.');
    }
  }
}
