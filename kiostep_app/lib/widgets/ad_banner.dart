import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../data/mock/mock_ads.dart';

/// 임시 광고 배너. 5초마다 다음 광고로 넘어가고, 손으로 넘길 수도 있습니다.
/// 누르면 "준비 중" 안내만 띄웁니다 (광고 연결은 아직 없음).
class AdBanner extends StatefulWidget {
  const AdBanner({super.key, this.height = 64});

  final double height;

  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner> {
  final _controller = PageController();
  Timer? _timer;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_controller.hasClients) return;
      final next = (_page + 1) % MockAds.items.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final titleStyle = theme.textTheme.titleMedium!.copyWith(
      color: AppTheme.heading,
      fontSize: 16,
      fontWeight: FontWeight.w700,
      height: 1.2,
    );
    final subtitleStyle = theme.textTheme.bodyMedium!.copyWith(
      color: AppTheme.body,
      fontSize: 14,
      height: 1.25,
    );
    return Material(
      color: MockAds.items[_page].color,
      child: InkWell(
        onTap: () =>
            ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text('광고는 준비 중이에요.'))),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: AppTheme.body),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      child: Text(
                        '광고',
                        style: TextStyle(
                          color: AppTheme.body,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < MockAds.items.length; i++)
                        Container(
                          width: i == _page ? 10 : 4,
                          height: 4,
                          margin: const EdgeInsets.symmetric(horizontal: 1),
                          decoration: BoxDecoration(
                            color: i == _page
                                ? AppTheme.body
                                : AppTheme.body.withValues(alpha: .35),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, bounds) {
                    final scaler = MediaQuery.textScalerOf(context);
                    // 좁은 기기에서는 보조 그림보다 광고 문구의 가로 폭을 확보한다.
                    final showArt = bounds.maxWidth >= scaler.scale(260);
                    final textWidth = bounds.maxWidth - (showArt ? 36.0 : 0.0);
                    final measure = TextPainter(
                      textDirection: Directionality.of(context),
                      textScaler: scaler,
                      locale: Localizations.maybeLocaleOf(context),
                    );
                    double textHeight(String text, TextStyle style) {
                      measure.text = TextSpan(text: text, style: style);
                      measure.layout(maxWidth: textWidth);
                      return measure.height;
                    }

                    var height = widget.height;
                    for (final ad in MockAds.items) {
                      final required =
                          textHeight(ad.title, titleStyle) +
                          textHeight(ad.subtitle, subtitleStyle) +
                          16;
                      if (height < required) height = required.ceilToDouble();
                    }
                    measure.dispose();
                    return SizedBox(
                      height: height,
                      child: PageView.builder(
                        controller: _controller,
                        itemCount: MockAds.items.length,
                        onPageChanged: (i) => setState(() => _page = i),
                        itemBuilder: (context, i) {
                          final ad = MockAds.items[i];
                          return Row(
                            children: [
                              if (showArt) ...[
                                SizedBox(
                                  width: 28,
                                  child: ExcludeSemantics(
                                    child: Text(
                                      ad.emoji,
                                      textAlign: TextAlign.center,
                                      textScaler: TextScaler.noScaling,
                                      style: const TextStyle(fontSize: 23),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(ad.title, style: titleStyle),
                                    const SizedBox(height: 2),
                                    Text(ad.subtitle, style: subtitleStyle),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
