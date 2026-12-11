import 'package:material_ui/material_ui.dart';

import '../../core/tap_voice.dart';
import '../../core/voice_match.dart';
import '../../data/mission_models.dart';
import '../../data/models.dart';
import '../../data/train_kiosk_layout.dart';
import '../../data/train_repository.dart';
import '../../widgets/practice_tone.dart';
import 'arrival_screen.dart';
import 'train_kiosk.dart';

/// 기차 키오스크 첫 화면: 지금 계신 곳(출발역)을 보여 주고 할 일을 고른다.
/// 실제 역 발매기처럼 출발역은 묻지 않는다. 미션이면 미션의 출발역,
/// 그냥 연습이면 들어올 때마다 바뀌는 역([TrainPracticeStation])에서 출발한다.
class TrainStartScreen extends StatefulWidget {
  const TrainStartScreen({super.key});

  @override
  State<TrainStartScreen> createState() => _TrainStartScreenState();
}

class _TrainStartScreenState extends State<TrainStartScreen> {
  /// 이번에 '지금 계신 곳'으로 쓰는 역 이름.
  late final String _hereName =
      currentMission.value?.trainGoal?.departure ?? TrainPracticeStation.next();
  static const String _onlyBuy = '연습에서는 승차권 사기만 할 수 있어요.';

  Station? _here;

  @override
  void initState() {
    super.initState();
    _loadHere();
  }

  Future<void> _loadHere() async {
    final stations = await trainRepository.fetchStations();
    if (!mounted || stations.isEmpty) return;
    setState(() {
      _here = stations.firstWhere(
            (s) => s.name == _hereName,
        orElse: () => stations.first,
      );
    });
  }

  /// "승차권 사기": 새 예매를 시작해 도착역 화면으로 간다.
  void _buy() {
    final here = _here;
    if (here == null) return;
    sayChoice(context, '승차권 사기');
    final draft = TrainBookingDraft()
      ..departure = here
      ..layout = TrainKioskLayout.next();
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ArrivalScreen(draft: draft),
    ));
  }

  /// "예약한 승차권 찾기": 연습에서는 안 되는 기능이라 알려만 준다.
  void _findReserved() {
    sayChoice(context, '예약한 승차권 찾기',
        sentence: '예약한 승차권 찾기를 선택했어요. $_onlyBuy');
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(_onlyBuy, style: TextStyle(fontSize: 20)),
      ),
    );
  }

  /// 말로 고르기. "예약한 승차권"에도 '승차권'이 들어 있어서 예약을 먼저 본다.
  Future<bool> _onVoice(String heard) async {
    if (VoiceMatch.hasAny(heard, ['예약', '찾기', '찾아'])) {
      _findReserved();
      return true;
    }
    if (_here != null &&
        VoiceMatch.hasAny(heard, ['승차권', '표', '사기', '살래', '예매', '시작'])) {
      _buy();
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final here = _here;
    final tone = trainTone(context);
    return TrainKioskScaffold(
      guide: '무엇을 하시겠어요? 표를 사려면 승차권 사기를 눌러 주세요.',
      onVoice: _onVoice,
      body: CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _HereCard(name: here?.name),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      shadowColor: Colors.transparent,
                      minimumSize: const Size.fromHeight(128),
                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                      alignment: Alignment.centerLeft,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    onPressed: here == null ? null : _buy,
                    child: Row(
                      children: [
                        // 흰빛 동그라미 안의 표 그림
                        Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: .16),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: .35),
                            ),
                          ),
                          child: const Icon(
                            Icons.confirmation_number_outlined,
                            size: 40,
                          ),
                        ),
                        const SizedBox(width: 16),
                        const 
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '승차권 사기',
                                style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                '지금 바로 타는 표, 다른 날 표',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.normal,
                                  color: Color(0xFFDCE6F5),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        TrainArrowDot(
                          color: tone.accent,
                          size: 36,
                          light: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(76),
                      backgroundColor: tone.fill,
                      side: BorderSide(color: tone.border, width: 1.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    onPressed: _findReserved,
                    icon: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(color: tone.border),
                      ),
                      child: const Icon(Icons.search, size: 28),
                    ),
                    label: const Text('예약한 승차권 찾기'),
                  ),
                  const Spacer(),
                  const SizedBox(height: 16),
                  const _Notice(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "지금 계신 곳 (출발역) 서울역" 카드.
class _HereCard extends StatelessWidget {
  const _HereCard({required this.name});

  /// 역 이름. 불러오는 중이면 null.
  final String? name;

  @override
  Widget build(BuildContext context) {
    final tone = trainTone(context);
    final primary = tone.accent;
    final n = name;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: trainCardFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tone.border, width: 1.2),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: tone.fill,
              shape: BoxShape.circle,
              border: Border.all(color: tone.border),
            ),
            child: Icon(Icons.place_outlined, size: 28, color: primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '지금 계신 곳 (출발역)',
                  style: TextStyle(fontSize: 17, color: ToneColors.mutedInk),
                ),
                Text(
                  n == null ? '불러오는 중…' : '$n역',
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    color: ToneColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 맨 아래 안내문(옅은 종이 상자).
class _Notice extends StatelessWidget {
  const _Notice();

  @override
  Widget build(BuildContext context) {
    const ink = ToneColors.mutedInk;
    final tone = trainTone(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: tone.fill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tone.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Icon(Icons.info_outline, size: 22, color: tone.accent),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              '갈아타는 승차권, 장애인·국가유공자 할인 승차권은 역 창구를 이용해 주세요.',
              style: TextStyle(fontSize: 17, height: 1.5, color: ink),
            ),
          ),
        ],
      ),
    );
  }
}