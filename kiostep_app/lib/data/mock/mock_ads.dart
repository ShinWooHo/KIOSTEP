import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';

class AdItem {
  const AdItem({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  final String emoji;
  final String title;
  final String subtitle;
  final Color color;
}

/// 임시 광고 문구. 실제 광고(이미지/링크)는 서버나 광고 SDK가 정해지면 교체.
class MockAds {
  MockAds._();

  static const items = [
    AdItem(
      emoji: '📚',
      title: '동네 복지관 스마트폰 교실',
      subtitle: '매주 화·목 오전 10시 · 무료',
      color: AppTheme.practiceSurface,
    ),
    AdItem(
      emoji: '🚆',
      title: '경로 우대 기차 할인',
      subtitle: '만 65세 이상 최대 30% 할인',
      color: AppTheme.background,
    ),
    AdItem(
      emoji: '☕',
      title: '키오스텝 카페 쿠폰',
      subtitle: '연습 10번 하면 아메리카노 쿠폰!',
      color: AppTheme.missionSurface,
    ),
  ];
}
