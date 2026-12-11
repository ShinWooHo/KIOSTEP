import 'package:material_ui/material_ui.dart';

import '../../core/voice_match.dart';
import '../../data/cafe_kiosk_layout.dart';
import '../../data/cafe_models.dart';
import '../../widgets/kiosk_scaffold.dart';
import '../../widgets/practice_tone.dart';
import 'cafe_menu_screen.dart';
import 'cafe_widgets.dart';

/// 카페 연습 1단계: 매장/포장 선택.
/// [brand] 카페의 키오스크로 열고, 연습을 시작할 때마다 화면 배치를 새로 뽑는다.
class CafeDiningScreen extends StatefulWidget {
  const CafeDiningScreen({super.key, required this.brand});

  /// 어느 카페에서 주문하는지.
  final CafeBrand brand;

  static const int totalSteps = 4;

  @override
  State<CafeDiningScreen> createState() => _CafeDiningScreenState();
}

class _CafeDiningScreenState extends State<CafeDiningScreen> {
  /// 이 화면에 들어올 때 한 번 뽑아, 주문이 끝날 때까지 같은 구성을 쓴다.
  late final CafeKioskLayout _layout = CafeKioskLayout.next(widget.brand);

  void _choose(DiningOption d) {
    sayTap(context, d.label);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            CafeMenuScreen(order: CafeOrder(layout: _layout)..dining = d),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CafeKioskTheme(
      layout: _layout,
      child: KioskScaffold(
        title: '카페 주문 연습',
        guide: '드시고 가세요, 가져가세요?',
        step: 1,
        totalSteps: CafeDiningScreen.totalSteps,
        brand: _layout.storeName,
        brandLogo: BrandLogo(brand: _layout.brand, size: 34),
        stepLabels: cafeStepLabels,
        showMic: true,
        // "매장에서 먹을게요", "포장이요"처럼 말하면 그 단추를 누른 것과 같다.
        onVoice: (heard) async {
          if (VoiceMatch.hasAny(heard, ['포장', '가져', '가지고', '테이크'])) {
            _choose(DiningOption.takeOut);
            return true;
          }
          if (VoiceMatch.hasAny(heard, ['매장', '먹고', '먹을', '먹어', '여기'])) {
            _choose(DiningOption.dineIn);
            return true;
          }
          return false;
        },
        // 미션 배너가 붙거나 화면이 작으면 눌러야 할 매장/포장 단추가 아래로 밀려 안 보인다.
        // 그럴 때는 간판과 그림을 작게 그려 단추가 한 화면에 들어오게 한다.
        body: LayoutBuilder(
          builder: (context, box) {
            final tight = box.maxHeight < _roomyHeight;
            return ColoredBox(
              color: cafePaper(context),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _WelcomeBanner(layout: _layout, compact: tight),
                  SizedBox(height: tight ? 12 : 20),
                  const Text(
                    '주문 방법을 선택해 주세요',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: ToneColors.ink,
                    ),
                  ),
                  SizedBox(height: tight ? 10 : 14),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final d in _layout.diningOptions) ...[
                          Expanded(
                            child: _DiningTile(
                              option: d,
                              compact: tight,
                              onTap: () => _choose(d),
                            ),
                          ),
                          if (d != _layout.diningOptions.last)
                            const SizedBox(width: 14),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// 본문 높이가 이보다 낮으면 간판과 그림을 작게 그린다.
const double _roomyHeight = 620;

/// 첫 화면 위쪽의 매장 간판. 실제 키오스크의 대기 화면 광고 자리에 해당한다.
class _WelcomeBanner extends StatelessWidget {
  const _WelcomeBanner({required this.layout, this.compact = false});

  final CafeKioskLayout layout;

  /// 자리가 모자랄 때: 여백과 로고를 줄이고 홍보 문구를 뺀다.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = layout.brandColor;
    final ink = layout.onBrand;
    // 밝은 간판 색(노랑)은 조금만, 진한 색은 더 어둡게 내려 그러데이션을 만든다.
    final shade = color.computeLuminance() > 0.5 ? 0.06 : 0.22;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 20,
        vertical: compact ? 12 : 24,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Color.lerp(color, Colors.black, .12)!),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, Color.lerp(color, Colors.black, shade)!],
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '어서 오세요',
                  style: TextStyle(
                    fontSize: 18,
                    color: ink.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  layout.storeName,
                  style: TextStyle(
                    fontSize: compact ? 26 : 30,
                    fontWeight: FontWeight.bold,
                    color: ink,
                  ),
                ),
                if (!compact) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: ink.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      layout.brand.tagline,
                      style: TextStyle(fontSize: 17, color: ink),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          BrandLogo(brand: layout.brand, size: compact ? 56 : 84),
        ],
      ),
    );
  }
}

/// 매장/포장 큰 타일.
class _DiningTile extends StatelessWidget {
  const _DiningTile({
    required this.option,
    required this.onTap,
    this.compact = false,
  });

  final DiningOption option;
  final VoidCallback onTap;

  /// 자리가 모자랄 때: 그림과 여백을 줄인다. 글씨 크기는 그대로다.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return KioskPanel(
      onTap: onTap,
      padding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: compact ? 14 : 24,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          MenuThumb(emoji: option.emoji, size: compact ? 64 : 96),
          SizedBox(height: compact ? 8 : 16),
          Text(
            // 좁은 타일에서 글자가 어중간하게 잘리지 않게 두 줄로 나눈다.
            option.label.replaceFirst(' ', '\n'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: primary,
            ),
          ),
        ],
      ),
    );
  }
}
