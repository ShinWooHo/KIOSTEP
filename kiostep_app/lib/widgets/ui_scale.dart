import 'package:material_ui/material_ui.dart';

/// 앱 화면 전체(글씨뿐 아니라 버튼·여백·아이콘·그림)를 같은 비율로 줄이거나 키운다.
///
/// scale이 0.9면 화면이 실제보다 1/0.9배 넓은 것처럼 알려 주고 그린 뒤
/// 전체를 0.9배로 줄여 보여 준다. 그래서 각 화면은 손대지 않아도 모두 함께 작아진다.
/// 터치 위치도 같이 바뀌므로 누르는 데는 문제가 없다.
class UiScale extends StatelessWidget {
  const UiScale({super.key, required this.scale, required this.child});

  final double scale;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (scale == 1.0) return child;
    final mq = MediaQuery.of(context);
    final size = mq.size / scale;
    return MediaQuery(
      data: mq.copyWith(
        size: size,
        devicePixelRatio: mq.devicePixelRatio * scale,
        padding: mq.padding / scale,
        viewPadding: mq.viewPadding / scale,
        viewInsets: mq.viewInsets / scale,
        systemGestureInsets: mq.systemGestureInsets / scale,
      ),
      child: FittedBox(
        fit: BoxFit.fill,
        alignment: Alignment.topLeft,
        child: SizedBox(width: size.width, height: size.height, child: child),
      ),
    );
  }
}
