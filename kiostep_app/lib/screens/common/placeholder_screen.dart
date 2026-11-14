import 'package:material_ui/material_ui.dart';

import '../../widgets/kiosk_scaffold.dart';

/// 아직 만들지 않은 화면 자리.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return KioskScaffold(
      title: title,
      guide: '이 화면은 준비 중이에요.',
      body: const Center(
        child: Icon(Icons.construction, size: 96, color: Colors.grey),
      ),
    );
  }
}
