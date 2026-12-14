import 'package:dio/dio.dart';

import 'cafe_repository.dart';

/// F-CR01 크레딧이 들어오고 나간 기록 한 줄.
class CreditEntry {
  const CreditEntry({
    required this.amount,
    required this.type,
    required this.description,
    required this.createdAt,
    this.voucherCode,
  });

  /// 받았으면 양수, 썼으면 음수.
  final int amount;

  /// MISSION(미션으로 받음) | EXCHANGE(교환권으로 바꿈)
  final String type;
  final String description;
  final DateTime createdAt;

  /// 교환권 번호. 교환 기록에만 있다(시연용 가짜 번호).
  final String? voucherCode;

  bool get isExchange => type == 'EXCHANGE';

  factory CreditEntry.fromJson(Map<String, dynamic> json) => CreditEntry(
    amount: json['amount'] as int,
    type: json['type'] as String,
    description: json['description'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    voucherCode: json['voucherCode'] as String?,
  );
}

/// F-CR01 가진 크레딧과 기록(최근 것부터).
class CreditSummary {
  const CreditSummary({required this.balance, required this.entries});

  final int balance;
  final List<CreditEntry> entries;

  /// 오늘 미션으로 크레딧을 받았는지. 하루에 한 번만 받는다.
  bool get earnedToday {
    final now = DateTime.now();
    return entries.any((e) {
      final t = e.createdAt;
      return e.type == 'MISSION' &&
          t.year == now.year &&
          t.month == now.month &&
          t.day == now.day;
    });
  }
}

/// F-CR03 크레딧샵에서 바꿀 수 있는 교환권 한 가지.
class ShopProduct {
  const ShopProduct({
    required this.id,
    required this.brand,
    required this.name,
    required this.cost,
    required this.emoji,
  });

  final String id;

  /// 네이버페이, GS25 ...
  final String brand;
  final String name;

  /// 필요한 크레딧.
  final int cost;
  final String emoji;

  factory ShopProduct.fromJson(Map<String, dynamic> json) => ShopProduct(
    id: json['id'] as String,
    brand: json['brand'] as String,
    name: json['name'] as String,
    cost: json['cost'] as int,
    emoji: json['emoji'] as String? ?? '🎁',
  );
}

/// F-CR03 교환 결과.
class ExchangeResult {
  const ExchangeResult({
    required this.productName,
    required this.voucherCode,
    required this.balance,
  });

  final String productName;

  /// 교환권 번호(시연용 가짜 번호).
  final String voucherCode;

  /// 바꾼 뒤 남은 크레딧.
  final int balance;
}

/// 교환 실패. [message]는 화면에 그대로 보여 줄 안내문.
class CreditException implements Exception {
  const CreditException(this.message, {this.statusCode});
  final int? statusCode;
  final String message;
}

/// 크레딧 백엔드(Spring Boot) 연동.
/// F-CR01 내 크레딧 / F-CR03 크레딧샵.
class CreditRepository {
  CreditRepository({Dio? dio}) : _dio = dio ?? _defaultDio();

  final Dio _dio;

  static Dio _defaultDio() => Dio(
    BaseOptions(
      baseUrl: CafeRepository.baseUrl,
      connectTimeout: const Duration(seconds: 3),
      receiveTimeout: const Duration(seconds: 5),
    ),
  );

  /// F-CR01 가진 크레딧과 기록. 서버에 못 붙으면 null.
  Future<CreditSummary?> fetch(int memberId) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/api/credits',
        queryParameters: {'memberId': memberId},
      );
      return CreditSummary(
        balance: res.data!['balance'] as int,
        entries: [
          for (final e in res.data!['entries'] as List)
            CreditEntry.fromJson(e as Map<String, dynamic>),
        ],
      );
    } catch (_) {
      return null;
    }
  }

  /// F-CR03 바꿀 수 있는 교환권 목록. 서버에 못 붙으면 null.
  Future<List<ShopProduct>?> products() async {
    try {
      final res = await _dio.get<List<dynamic>>('/api/shop/products');
      return [
        for (final p in res.data!)
          ShopProduct.fromJson(p as Map<String, dynamic>),
      ];
    } catch (_) {
      return null;
    }
  }

  /// F-CR03 크레딧을 교환권으로 바꾼다. 크레딧이 모자라거나 나이 확인이 유효하지 않으면
  /// [CreditException]을 던진다.
  Future<ExchangeResult> exchange(int memberId, String productId) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/api/shop/exchange',
        data: {'memberId': memberId, 'productId': productId},
      );
      return ExchangeResult(
        productName: res.data!['productName'] as String,
        voucherCode: res.data!['voucherCode'] as String,
        balance: res.data!['balance'] as int,
      );
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map && data['message'] is String) {
        throw CreditException(
          data['message'] as String,
          statusCode: e.response?.statusCode,
        );
      }
      throw CreditException(
        '서버에 연결하지 못했어요. 잔액과 내 교환권을 확인한 뒤 다시 시도해 주세요.',
        statusCode: e.response?.statusCode,
      );
    }
  }
}
