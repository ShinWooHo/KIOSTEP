import 'dart:math';

/// 한 업종의 새 연습을 시작할 때 직전 배치를 제외한 나머지 중 하나를 고른다.
class KioskLayoutPicker<T> {
  KioskLayoutPicker(List<T> choices, {Random? random})
    : _choices = List<T>.unmodifiable(choices),
      _random = random ?? Random() {
    if (_choices.length < 2 || _choices.toSet().length != _choices.length) {
      throw ArgumentError.value(choices, 'choices', '서로 다른 배치가 두 개 이상 필요합니다.');
    }
  }

  final List<T> _choices;
  final Random _random;
  int? _lastIndex;

  T next() {
    final last = _lastIndex;
    var index = _random.nextInt(_choices.length - (last == null ? 0 : 1));
    if (last != null && index >= last) index++;
    _lastIndex = index;
    return _choices[index];
  }
}
