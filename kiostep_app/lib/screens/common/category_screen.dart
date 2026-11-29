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
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final type in BusinessType.values) ...[
            if (type != BusinessType.values.first) const SizedBox(height: 12),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: NotebookSheet.blue,
                minimumSize: const Size.fromHeight(72),
                side: const BorderSide(color: NotebookSheet.blue, width: 1.5),
                shape: const RoundedRectangleBorder(
                  borderRadius: NotebookSheet.radius,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => ModeSelectScreen(type: type)),
              ),
              child: Row(
                children: [
                  Icon(
                    switch (type) {
                      BusinessType.cafe => Icons.local_cafe_outlined,
                      BusinessType.train => Icons.train_outlined,
                      BusinessType.hospital => Icons.local_hospital_outlined,
                    },
                    color: NotebookSheet.navy,
                    size: 32,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      type.label,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: NotebookSheet.navy,
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 24),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
