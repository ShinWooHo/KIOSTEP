import 'package:material_ui/material_ui.dart';
// 다음 화면은 설정을 보고 모양을 고르는 화면으로 연다(직관적인 화면을 끄면 바로 새 화면이 되게).
import 'package:kiostep_app/screens/common/mode_select_screen.dart' as screens;

import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/data/models.dart';

import '../../widgets/big_choice_button.dart';
import '../../widgets/kiosk_scaffold.dart';

class CategoryScreen extends StatelessWidget {
  const CategoryScreen({super.key});

  @override
  Widget build(BuildContext context) => KioskScaffold(
    title: '업종 선택',
    guide: '어떤 키오스크를 연습할까요?',
    wrapTitle: true,
    showMic: true,
    showAd: true,
    body: ListView.separated(
      padding: const EdgeInsets.all(AppTheme.pagePadding),
      itemCount: BusinessType.values.length,
      separatorBuilder: (_, _) => const SizedBox(height: 16),
      itemBuilder: (context, i) {
        final type = BusinessType.values[i];
        return BigChoiceButton(
          leading: type.emoji,
          label: type.label,
          subtitle: switch (type) {
            BusinessType.cafe => '음료 주문',
            BusinessType.train => '승차권 예매',
            BusinessType.hospital => '접수·수납',
            BusinessType.fastfood => '햄버거 주문',
            BusinessType.cinema => '영화표 예매',
            BusinessType.airport => '탑승권 발급',
          },
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => screens.ModeSelectScreen(type: type)),
          ),
        );
      },
    ),
  );
}
