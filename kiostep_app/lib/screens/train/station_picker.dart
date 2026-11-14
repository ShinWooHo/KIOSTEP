import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../data/models.dart';
import '../../data/train_repository.dart';

/// 역 목록을 큰 버튼 격자로 보여 주는 공통 위젯 (출발역/도착역 화면에서 사용).
class StationPicker extends StatefulWidget {
  const StationPicker({
    super.key,
    required this.selected,
    required this.onSelected,
    this.disabled,
  });

  final Station? selected;
  final ValueChanged<Station> onSelected;

  /// 고를 수 없는 역(예: 도착역 화면에서 출발역).
  final Station? disabled;

  @override
  State<StationPicker> createState() => _StationPickerState();
}

class _StationPickerState extends State<StationPicker> {
  late final Future<List<Station>> _future = trainRepository.fetchStations();
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Station>>(
      future: _future,
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final all = snap.data!;
        final stations = _showAll ? all : all.where((s) => s.isMajor).toList();
        return ListView(
          padding: const EdgeInsets.all(AppTheme.pagePadding),
          children: [
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 2.2,
              children: [
                for (final s in stations) _stationButton(context, s),
              ],
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => setState(() => _showAll = !_showAll),
              child: Text(_showAll ? '주요 역만 보기' : '다른 역 더 보기'),
            ),
          ],
        );
      },
    );
  }

  Widget _stationButton(BuildContext context, Station s) {
    final isSelected = widget.selected?.id == s.id;
    final isDisabled = widget.disabled?.id == s.id;
    return Material(
      color: isDisabled
          ? Colors.grey.shade300
          : isSelected
              ? AppTheme.primary
              : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: isDisabled ? null : () => widget.onSelected(s),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDisabled ? Colors.grey : AppTheme.primary,
              width: 2,
            ),
          ),
          child: Text(
            s.name,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: isDisabled
                  ? Colors.grey
                  : isSelected
                      ? Colors.white
                      : AppTheme.primary,
            ),
          ),
        ),
      ),
    );
  }
}
