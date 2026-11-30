import 'package:material_ui/material_ui.dart';

/// 업종 선택과 로그인에서 공통 헤더와 하단 조작부 사이에 놓이는 종이 한 장.
class NotebookSheet extends StatelessWidget {
  const NotebookSheet({
    super.key,
    required this.heading,
    required this.child,
    this.plain = false,
  });

  final String heading;
  final Widget child;

  /// 꾸밈(왼쪽의 뚫린 구멍, 제목 아래 연보라 밑줄) 없이 흰 종이만 그린다.
  /// 글을 적는 로그인·회원가입 화면에 쓴다.
  final bool plain;

  static const background = Color(0xfff3f1fa);
  static const navy = Color(0xff202d49);
  static const blue = Color(0xff2357de);
  static const edge = Color(0xffdad6e9);
  static const radius = BorderRadius.all(Radius.circular(12));

  @override
  Widget build(BuildContext context) {
    // 큰 글씨에서도 조사나 마지막 한 음절이 따로 떨어지지 않게 한다.
    final reading = heading
        .split(' ')
        .map((word) => word.split('').join('\u2060'))
        .join(' ');
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: radius,
              border: Border.all(color: edge),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0b322955),
                  offset: Offset(0, 3),
                  blurRadius: 9,
                ),
              ],
            ),
            child: Stack(
              children: [
                if (!plain)
                  Positioned(
                    left: 8,
                    top: 0,
                    bottom: 0,
                    width: 10,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        for (var i = 0; i < 2; i++)
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: background,
                              shape: BoxShape.circle,
                              border: Border.all(color: edge),
                            ),
                            child: const SizedBox.square(dimension: 9),
                          ),
                      ],
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.fromLTRB(plain ? 20 : 30, 24, 18, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          reading,
                          semanticsLabel: heading,
                          style: const TextStyle(
                            color: navy,
                            fontSize: 27,
                            fontWeight: FontWeight.w800,
                            height: 1.28,
                            letterSpacing: -0.8,
                          ),
                        ),
                      ),
                      if (!plain) ...[
                        const SizedBox(height: 7),
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: NotebookUnderline(),
                        ),
                      ],
                      const SizedBox(height: 22),
                      child,
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class NotebookUnderline extends StatelessWidget {
  const NotebookUnderline({super.key});

  @override
  Widget build(BuildContext context) =>
      const CustomPaint(size: Size(50, 6), painter: _PencilLine());
}

class _PencilLine extends CustomPainter {
  const _PencilLine();
  @override
  void paint(Canvas canvas, Size size) {
    final mark = Path()
      ..moveTo(1, 3)
      ..quadraticBezierTo(18, 0, 49, 2)
      ..quadraticBezierTo(44, 4, 25, 4)
      ..quadraticBezierTo(1, 7, 1, 3)
      ..close();
    canvas.drawPath(mark, Paint()..color = const Color(0xffb1a4dc));
  }

  @override
  bool shouldRepaint(_PencilLine oldDelegate) => false;
}
