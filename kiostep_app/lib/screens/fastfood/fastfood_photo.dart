import 'package:material_ui/material_ui.dart';

import '../../data/extra_missions.dart';

/// 패스트푸드 메뉴 사진 자리.
///
/// `assets/fastfood/<가게 id>-<메뉴 id>.png` 사진이 있으면 그 사진을 보여 주고,
/// 없으면 메뉴 이모지를 보여 준다. 같은 이름의 메뉴(불고기버거 등)도 가게마다
/// 모양이 달라서, 사진은 가게별로 따로 둔다.
class FoodPhoto extends StatelessWidget {
  const FoodPhoto({
    super.key,
    required this.brand,
    required this.item,
    this.size = 76,
  });

  final FastfoodBrand brand;
  final FoodItem item;
  final double size;

  /// 이 메뉴 사진의 파일 경로.
  static String path(FastfoodBrand brand, FoodItem item) =>
      'assets/fastfood/${brand.id}-${item.id}.png';

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.18),
      child: SizedBox(
        width: size,
        height: size,
        // 배경이 투명한 사진도 있어서 흰 바탕 위에 놓는다.
        child: ColoredBox(
          color: Colors.white,
          child: Image.asset(
            path(brand, item),
            fit: BoxFit.cover,
            // 사진이 없을 때만 이모지를 보여 준다.
            errorBuilder: (_, _, _) => ColoredBox(
              color: const Color(0xFFF6F1EA),
              child: Center(
                child: Text(
                  item.emoji,
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(fontSize: size * 0.55),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}