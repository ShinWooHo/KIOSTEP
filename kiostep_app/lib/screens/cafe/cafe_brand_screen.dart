import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../core/voice_match.dart';
import '../../data/cafe_kiosk_layout.dart';
import '../../widgets/kiosk_scaffold.dart';
import '../../widgets/practice_tone.dart';
import 'cafe_dining_screen.dart';
import 'cafe_widgets.dart';

/// 카페 연습 맨 처음: 어느 카페에서 주문해 볼지 고른다(F-C05).
/// 카페마다 메뉴와 값, 화면 색이 다르다. 미션은 카페가 정해져 있어 이 화면을 건너뛴다.
class CafeBrandScreen extends StatelessWidget {
  const CafeBrandScreen({super.key});

  /// 카페를 말로 고를 때 알아듣는 말. 줄여 부르는 이름도 받는다.
  static const _spoken = {
    'mega': ['메가', '엠지씨'],
    'paik': ['빽', '백다방', '백종원'],
    'compose': ['컴포즈', '콤포즈'],
  };

  static void _open(BuildContext context, CafeBrand brand) {
    sayTap(context, brand.name);
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => CafeDiningScreen(brand: brand)));
  }

  static Future<bool> _onVoice(BuildContext context, String heard) async {
    for (final brand in CafeBrand.all) {
      final words = [brand.name, ...?_spoken[brand.id]];
      if (VoiceMatch.hasAny(heard, words)) {
        _open(context, brand);
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return KioskScaffold(
      title: '☕ 카페 고르기',
      guide: '어느 카페에서 주문해 볼까요?',
      showMic: true,
      onVoice: (heard) => _onVoice(context, heard),
      body: ColoredBox(
        color: ToneColors.paper,
        child: ListView.separated(
          padding: const EdgeInsets.all(AppTheme.pagePadding),
          itemCount: CafeBrand.all.length,
          separatorBuilder: (_, _) => const SizedBox(height: 16),
          itemBuilder: (context, i) {
            final brand = CafeBrand.all[i];
            return _BrandTile(brand: brand, onTap: () => _open(context, brand));
          },
        ),
      ),
    );
  }
}

/// 카페 한 곳의 간판 모양 버튼.
class _BrandTile extends StatelessWidget {
  const _BrandTile({required this.brand, required this.onTap});

  final CafeBrand brand;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // 간판 색은 그대로, 그림자 대신 얇은 테두리.
    final edge = Color.lerp(brand.brandColor, Colors.black, .12)!;
    return Material(
      color: brand.brandColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: edge, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
          child: Row(
            children: [
              BrandLogo(brand: brand, size: 56),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      brand.name,
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        color: brand.onBrand,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      brand.tagline,
                      style: TextStyle(
                        fontSize: 19,
                        color: brand.onBrand.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              // 연습 방식 카드와 같은 동그란 화살표 단추(간판 글자색).
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: brand.onBrand,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 24,
                  color: brand.brandColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
