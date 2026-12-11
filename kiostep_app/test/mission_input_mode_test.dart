import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/mission_tracker.dart';

/// 미션을 시작할 때 방식을 고르지 않으므로, 기록에 남는 방식은 실제로 마이크를 썼는지로 정한다.
void main() {
  MissionStepRecord step(String name, {int touches = 0, int voiceTry = 0, int voiceOk = 0}) =>
      MissionStepRecord(name)
        ..touches = touches
        ..voiceTry = voiceTry
        ..voiceOk = voiceOk;

  test('화면만 눌렀으면 버튼으로 한 것', () {
    expect(
      inputModeOf([step('메뉴', touches: 5), step('결제', touches: 2)]),
      InputMode.touch,
    );
  });

  test('한 번이라도 말했으면 말로 한 것(버튼과 섞어도)', () {
    expect(
      inputModeOf([step('메뉴', touches: 3), step('결제', touches: 1, voiceTry: 1, voiceOk: 1)]),
      InputMode.voice,
    );
  });

  test('말했는데 못 알아들었어도 말로 해 본 것', () {
    expect(inputModeOf([step('도착역', voiceTry: 2)]), InputMode.voice);
  });

  test('기록이 없으면 버튼으로 한 것', () {
    expect(inputModeOf(const []), InputMode.touch);
  });
}
