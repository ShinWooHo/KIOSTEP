import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../data/cafe_kiosk_layout.dart';
import '../../widgets/kiosk_scaffold.dart';
import 'cafe_dining_screen.dart';
import 'cafe_widgets.dart';

/// 카페 연습 맨 처음: 어느 카페에서 주문해 볼지 고른다(F-C05).
/// 카페마다 메뉴와 값, 화면 색이 다르다. 미션은 카페가 정해져 있어 이 화면을 건너뛴다.
class CafeBrandScreen extends StatelessWidget {
  const CafeBrandScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return KioskScaffold(
      title: '☕ 카페 고르기',
      guide: '어느 카페에서 주문해 볼까요?',
      body: ListView.separated(
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        itemCount: CafeBrand.all.length,
        separatorBuilder: (_, _) => const SizedBox(height: 16),
        itemBuilder: (context, i) {
          final brand = CafeBrand.all[i];
          return _BrandTile(
            brand: brand,
            onTap: () {
              sayTap(context, brand.name);
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => CafeDiningScreen(brand: brand),
                ),
              );
            },
          );
        },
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
    return Material(
      color: brand.brandColor,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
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
              Icon(Icons.chevron_right, size: 40, color: brand.onBrand),
            ],
          ),
        ),
      ),
    );
  }
}
