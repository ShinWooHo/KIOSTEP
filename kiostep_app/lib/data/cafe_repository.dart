import 'dart:io' show Platform;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'auth_repository.dart';
import 'cafe_models.dart';
import 'mock/mock_cafe_data.dart';

/// 카페 백엔드(Spring Boot) 연동.
/// F-C01 분류 / F-C02 메뉴 / F-C03 모의 주문.
/// 서버에 못 붙으면 목업으로 떨어져 데모가 끊기지 않게 한다.
class CafeRepository {
  CafeRepository({Dio? dio}) : _dio = dio ?? _defaultDio();

  final Dio _dio;

  /// 서버 주소. Android 에뮬레이터에서 호스트는 10.0.2.2.
  /// 실제 휴대폰에서는 서버 PC의 주소를 넣어 실행한다:
  /// `flutter run --dart-define=SERVER_URL=http://192.168.0.10:8080`
  static String get baseUrl {
    const custom = String.fromEnvironment('SERVER_URL');
    if (custom.isNotEmpty) return custom;
    if (kIsWeb) return 'http://localhost:8080';
    try {
      if (Platform.isAndroid) return 'http://10.0.2.2:8080';
    } catch (_) {}
    return 'http://localhost:8080';
  }

  static Dio _defaultDio() => Dio(BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 3),
        receiveTimeout: const Duration(seconds: 3),
      ));

  /// [brandId] 카페의 메뉴(분류 + 항목)를 한 번에 불러온다. 실패 시 앱에 넣어 둔 같은 메뉴를 쓴다.
  Future<CafeMenu> loadMenu(String brandId) async {
    try {
      final query = {'brand': brandId};
      final cats = await _dio.get<List<dynamic>>(
        '/api/cafe/categories',
        queryParameters: query,
      );
      final items = await _dio.get<List<dynamic>>(
        '/api/cafe/menu',
        queryParameters: query,
      );
      if (cats.data!.isEmpty || items.data!.isEmpty) throw StateError('empty');
      return CafeMenu(
        categories: cats.data!
            .map((e) => MenuCategory.fromJson(e as Map<String, dynamic>))
            .toList(),
        items: items.data!
            .map((e) => MenuItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        fromServer: true,
      );
    } catch (_) {
      return CafeMenu(
        categories: MockCafeData.categoriesOf(brandId),
        items: MockCafeData.itemsOf(brandId),
        fromServer: false,
      );
    }
  }

  /// F-C03 모의 주문 전송. 성공하면 주문번호, 실패하면 null(호출부가 로컬 처리).
  Future<int?> submitOrder(CafeOrder order) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/api/cafe/orders',
        // 로그인한 회원이면 주문에 회원 번호를 붙여 보낸다.
        data: order.toRequestJson(memberId: AuthRepository.current?.memberId),
      );
      return res.data?['orderId'] as int?;
    } catch (_) {
      return null;
    }
  }
}

/// loadMenu 결과 묶음.
class CafeMenu {
  const CafeMenu({
    required this.categories,
    required this.items,
    required this.fromServer,
  });

  final List<MenuCategory> categories;
  final List<MenuItem> items;
  final bool fromServer; // 서버에서 왔는지(목업 폴백 구분용)
}
