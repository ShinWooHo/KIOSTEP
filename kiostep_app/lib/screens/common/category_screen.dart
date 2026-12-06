import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../widgets/kiosk_scaffold.dart';
import '../../widgets/notebook_sheet.dart';
import 'mode_select_screen.dart';

class CategoryScreen extends StatelessWidget {
  const CategoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return KioskScaffold(
      title: '업종 선택',
      guide: '어떤 키오스크를 연습할까요?',
      showMic: true,
      showAd: true,
      notebook: true,
      // 업종은 3개씩 두 줄(카페·기차·병원 / 패스트푸드·영화관·공항)로 보여 준다.
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var row = 0; row < BusinessType.values.length; row += 3) ...[
            if (row > 0) const SizedBox(height: 12),
            Row(
              children: [
                for (var i = row; i < row + 3; i++) ...[
                  if (i > row) const SizedBox(width: 12),
                  Expanded(
                    child: i < BusinessType.values.length
                        ? _TypeTile(type: BusinessType.values[i])
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TypeTile extends StatelessWidget {
  const _TypeTile({required this.type});

  final BusinessType type;

  @override
  Widget build(BuildContext context) {
    // 높이는 정하지 않고 최소 높이만 둔다(좁은 화면·큰 글씨에서 넘치지 않게).
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 116),
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: NotebookSheet.blue,
          side: const BorderSide(color: NotebookSheet.blue, width: 1.5),
          shape: const RoundedRectangleBorder(
            borderRadius: NotebookSheet.radius,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        ),
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => ModeSelectScreen(type: type))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 업종 그림은 원래 쓰던 그림(☕ 🚆 🏥 ...)을 쓴다.
            Text(
              type.emoji,
              textScaler: TextScaler.noScaling,
              style: const TextStyle(fontSize: 38),
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                type.label,
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w600,
                  color: NotebookSheet.navy,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
