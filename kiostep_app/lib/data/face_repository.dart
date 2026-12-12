import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'cafe_repository.dart';

/// F-A01 얼굴로 나이를 확인한 결과.
class AgeVerify {
  const AgeVerify({
    required this.faceFound,
    required this.ageVerified,
    required this.recommendVoice,
  });

  /// 사진에서 얼굴을 찾아 나이를 어림했는지.
  final bool faceFound;

  /// 어림한 나이가 회원이 적은 출생연도와 맞는지. 맞아야 크레딧을 쌓을 수 있다.
  final bool ageVerified;

  /// 음성 안내와 직관적인 화면을 권할지(서버 기준: 나이가 확인됐을 때와 같다).
  final bool recommendVoice;

  factory AgeVerify.fromJson(Map<String, dynamic> json) => AgeVerify(
    faceFound: json['faceFound'] as bool,
    ageVerified: json['ageVerified'] as bool,
    recommendVoice: json['recommendVoice'] as bool,
  );
}

/// 얼굴 백엔드(Spring Boot) 연동. F-A01 얼굴로 나이 확인.
class FaceRepository {
  FaceRepository({Dio? dio}) : _dio = dio ?? _defaultDio();

  final Dio _dio;

  static Dio _defaultDio() => Dio(
    BaseOptions(
      baseUrl: CafeRepository.baseUrl,
      connectTimeout: const Duration(seconds: 3),
      // 서버가 AI 답을 기다리는 시간(15초)보다 조금 길게 잡는다.
      receiveTimeout: const Duration(seconds: 20),
    ),
  );

  /// 얼굴 사진([jpeg])을 서버에 보내, 회원([memberId])이 적은 출생연도와 맞는지 확인한다.
  /// 맞으면 서버가 그 회원을 크레딧을 쌓을 수 있는 회원으로 남긴다. 서버는 사진을 저장하지 않는다.
  /// 서버에 못 붙으면 null.
  Future<AgeVerify?> verifyAge(int memberId, Uint8List jpeg) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/api/face/age-verify',
        data: FormData.fromMap({
          'memberId': memberId,
          'image': MultipartFile.fromBytes(jpeg, filename: 'face.jpg'),
        }),
      );
      return AgeVerify.fromJson(res.data!);
    } catch (_) {
      return null;
    }
  }
}
