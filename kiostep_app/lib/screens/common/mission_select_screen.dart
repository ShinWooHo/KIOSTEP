import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../core/practice_flow.dart';
import '../../data/cafe_kiosk_layout.dart';
import '../../data/mission_models.dart';
import '../../data/hospital_missions.dart';
import '../../data/mission_repository.dart';
import '../../data/mock/mock_missions.dart';
import '../../data/models.dart';
import '../../widgets/input_mode_buttons.dart';
import '../../widgets/kiosk_scaffold.dart';
import '../../widgets/mission_steps.dart';
import 'mission_history_screen.dart';

/// 미션하기: 업종별 미션 목록 → 미션 설명 → 시작하면 연습 화면 위에 미션 배너가 붙습니다.
class MissionSelectScreen extends StatelessWidget {
  const MissionSelectScreen({
    super.key,
    required this.type,
    required this.startFlow,
  });

  final BusinessType type;

  /// 미션을 시작할 때 열 첫 화면 (업종별 연습 화면).
  final WidgetBuilder startFlow;

  void _open(BuildContext context, Mission m) {
    final theme = Theme.of(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: Text('🎯 ${m.title}', style: const TextStyle(fontSize: 26)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (m.story != null) ...[
              Text(m.story!, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 8),
            ],
            if (CafeBrand.byId(m.cafeBrand) case final brand?) ...[
              Text(
                '☕ ${brand.name}에서 주문해요',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
            ],
            MissionSteps(mission: m, color: Colors.black87),
            const SizedBox(height: 16),
            Text(
              '난이도: ${m.level.label} ${'★' * m.level.stars}',
              style: theme.textTheme.bodyLarge,
            ),
            Text(
              m.timeLimitSec == null
                  ? '제한 시간: 없음'
                  : '제한 시간: ${m.timeLimitSec! ~/ 60}분',
              style: theme.textTheme.bodyLarge,
            ),
            if (m.hints.isNotEmpty)
              Text('힌트: ${m.hints.length}개', style: theme.textTheme.bodyLarge),
            const SizedBox(height: 16),
            // 말로 할지 버튼으로 할지 고르면 바로 시작한다.
            InputModeButtons(
              touchOnly: type == BusinessType.hospital,
              onPick: (mode) {
                Navigator.of(dialogContext).pop();
                startMission(m, inputMode: mode); // 이때부터 시간을 잰다
                Navigator.of(context)
                    .push(practiceFlowRoute(startFlow))
                // 미션 화면으로 돌아오면 미션 종료
                    .then((_) => endMission());
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('다른 미션', style: TextStyle(fontSize: 20)),
          ),
        ],
      ),
    );
  }

  /// 서버(AI)에 새 미션을 부탁해, 받으면 바로 미션 설명 창을 연다.
  Future<void> _makeNew(BuildContext context) async {
    if (type == BusinessType.hospital) {
      _open(context, hospitalMissionGenerator.next());
      return;
    }
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 20),
            Expanded(
              child: Text('새 미션을 만들고 있어요…', style: TextStyle(fontSize: 22)),
            ),
          ],
        ),
      ),
    );
    final repository = MissionRepository();
    final mission = await repository.generateMission(type);
    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pop(); // 기다림 창 닫기
    if (mission == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '지금은 새 미션을 만들 수 없어요. 아래 미션을 골라 주세요.',
            style: TextStyle(fontSize: 20),
          ),
        ),
      );
      return;
    }
    _open(context, mission);
  }

  @override
  Widget build(BuildContext context) {
    final missions = MockMissions.of(type);
    final theme = Theme.of(context);
    return KioskScaffold(
      title: '${type.emoji} ${type.label} 미션',
      guide: '도전할 미션을 골라 주세요.',
      bottom: OutlinedButton.icon(
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const MissionHistoryScreen())),
        icon: const Icon(Icons.history, size: 30),
        label: const Text('내 미션 기록 보기'),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        itemCount: missions.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (context, index) {
          if (index == 0) {
            return ElevatedButton.icon(
              onPressed: () => _makeNew(context),
              icon: const Icon(Icons.auto_awesome, size: 28),
              label: const Text('새 미션 만들기'),
            );
          }
          final i = index - 1;
          final m = missions[i];
          return Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppTheme.primary, width: 2),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _open(context, m),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: AppTheme.accent,
                      child: Text(
                        '${i + 1}',
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m.title, style: theme.textTheme.titleLarge),
                          Text(
                            // 카페는 가게마다 메뉴가 달라, 어느 카페인지부터 적는다.
                            CafeBrand.byId(m.cafeBrand) == null
                                ? m.goal
                                : '${CafeBrand.byId(m.cafeBrand)!.name}에서 ${m.goal}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium,
                          ),
                          Text(
                            [
                              ?CafeBrand.byId(m.cafeBrand)?.name,
                              '${m.level.label} ${'★' * m.level.stars}',
                            ].join(' · '),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppTheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, size: 36),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
