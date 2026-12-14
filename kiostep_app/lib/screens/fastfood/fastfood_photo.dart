import 'package:material_ui/material_ui.dart';

import '../../data/extra_missions.dart';
import '../../widgets/practice_tone.dart';

/// 패스트푸드 메뉴 사진 자리.
///
/// `assets/fastfood/<가게 id>/<메뉴 id>.png` 사진이 있으면 그 사진을 보여 주고,
/// 없으면 메뉴 이모지를 보여 준다. 같은 이름의 메뉴(불고기버거 등)도 가게마다
/// 모양이 달라서, 사진은 가게별 폴더에 따로 둔다.
class FoodPhoto extends StatelessWidget {
  const FoodPhoto({
    super.key,
    required this.brand,
    required this.item,
    this.size = 76,
    this.background = Colors.white,
    this.fit = BoxFit.cover,
  });

  final FastfoodBrand brand;
  final FoodItem item;
  final double size;

  /// 사진 뒤 바탕색. 가게 색 카드 위에서는 투명하게 둔다.
  final Color background;

  /// 사진을 칸에 맞추는 방법. contain 이면 잘리지 않고 다 보인다.
  final BoxFit fit;

  /// 이 메뉴 사진의 파일 경로.
  static String path(FastfoodBrand brand, FoodItem item) =>
      'assets/fastfood/${brand.id}/${item.id}.png';

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.18),
      child: SizedBox(
        width: size,
        height: size,
        // 배경이 투명한 사진이 많아서 바탕색 위에 놓는다.
        child: ColoredBox(
          color: background,
          child: Image.asset(
            path(brand, item),
            fit: fit,
            // 사진이 없을 때만 이모지를 보여 준다(가게 색을 옅게 푼 바탕).
            errorBuilder: (_, _, _) => ColoredBox(
              color: PracticePalette.of(context).brand(brand.color).fill,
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