import 'package:dio/dio.dart';

import 'cafe_repository.dart';

/// 로그인한 회원 정보.
class Member {
  const Member({
    required this.memberId,
    required this.loginId,
    required this.name,
    this.birthYear,
    this.ageVerified = false,
  });

  final int memberId;
  final String loginId;
  final String name;
  final int? birthYear;

  /// F-A01 얼굴이 출생연도와 맞는다고 확인됐는지. 확인된 회원만 크레딧을 쌓을 수 있다.
  final bool ageVerified;

  factory Member.fromJson(Map<String, dynamic> json) => Member(
        memberId: json['memberId'] as int,
        loginId: json['loginId'] as String,
        name: json['name'] as String,
        birthYear: json['birthYear'] as int?,
        ageVerified: json['ageVerified'] as bool? ?? false,
      );

  /// 나이 확인을 마친 같은 회원.
  Member withAgeVerified() => Member(
        memberId: memberId,
        loginId: loginId,
        name: name,
        birthYear: birthYear,
        ageVerified: true,
      );
}

/// 회원가입·로그인 실패. [message]는 화면에 그대로 보여 줄 안내문.
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
}

/// 회원 백엔드(Spring Boot) 연동.
/// F-M01 회원가입 / F-M02 로그인.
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

  /// F-M01 회원가입.
  Future<Member> signup({
    required String loginId,
    required String password,
    required String name,
    required int birthYear,
  }) =>
      _post('/api/auth/signup', {
        'loginId': loginId,
        'password': password,
        'name': name,
        'birthYear': birthYear,
      });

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

  Future<Member> _post(String path, Map<String, dynamic> body) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(path, data: body);
      return Member.fromJson(res.data!);
    } on DioException catch (e) {
      // 서버가 보낸 안내문({"message": ...})이 있으면 그대로 쓴다.
      final data = e.response?.data;
      if (data is Map && data['message'] is String) {
        throw AuthException(data['message'] as String);
      }
      throw const AuthException('서버에 연결하지 못했어요. 잠시 후 다시 눌러 주세요.');
    }
  }
}
