import 'package:flutter/foundation.dart' show Uint8List;
import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../data/auth_repository.dart';
import '../../data/face_repository.dart';
import '../../widgets/kiosk_scaffold.dart';
import 'face_check_dialog.dart';
import 'home_screen.dart';

/// F-M01 회원가입. 서버(DB)에 회원을 저장한다.
///
/// 가입하면 곧바로 작은 창을 띄워 얼굴이 출생연도와 맞는지 확인한다(F-A01).
/// 확인되지 않아도 가입은 되지만 크레딧은 쌓을 수 없고, 그렇다고 알려 준다.
/// 가입이 끝나면 따로 로그인하지 않고 그 회원으로 첫 화면에 들어간다.
class SignupScreen extends StatefulWidget {
  const SignupScreen({
    super.key,
    this.repository,
    this.faceRepository,
    this.takePhoto,
  });

  /// 테스트에서 가짜 서버와 카메라를 넣는 자리.
  final AuthRepository? repository;
  final FaceRepository? faceRepository;
  final Future<Uint8List> Function()? takePhoto;

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  late final AuthRepository _repository =
      widget.repository ?? AuthRepository();
  final _name = TextEditingController();
  final _id = TextEditingController();
  final _pw = TextEditingController();
  final _birthYear = TextEditingController();

  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _id.dispose();
    _pw.dispose();
    _birthYear.dispose();
    super.dispose();
  }

  /// 입력값 확인. 문제가 있으면 안내문, 없으면 null. (서버 규칙과 같게 맞춤)
  String? _validate(String name, String id, String pw, String birthYear) {
    if (name.isEmpty) return '이름을 입력해 주세요.';
    if (id.length < 4) return '아이디는 4자 이상으로 정해 주세요.';
    if (pw.length < 4) return '비밀번호는 4자 이상으로 정해 주세요.';
    if (birthYear.isEmpty) return '출생연도를 입력해 주세요. (예: 1955)';
    final year = int.tryParse(birthYear);
    if (year == null || year < 1900 || year > DateTime.now().year) {
      return '출생연도를 다시 확인해 주세요. (예: 1955)';
    }
    return null;
  }

  Future<void> _signup() async {
    final name = _name.text.trim();
    final id = _id.text.trim();
    final pw = _pw.text;
    final birthYear = _birthYear.text.trim();

    final problem = _validate(name, id, pw, birthYear);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final member = await _repository.signup(
        loginId: id,
        password: pw,
        name: name,
        birthYear: int.parse(birthYear),
      );
      if (!mounted) return;
      final verified = await showFaceCheckDialog(
        context,
        memberId: member.memberId,
        repository: widget.faceRepository,
        takePhoto: widget.takePhoto,
      );
      if (!mounted) return;
      // 가입한 회원으로 바로 로그인해 둔다. 다시 아이디와 비밀번호를 적지 않아도 된다.
      AuthRepository.current = verified ? member.withAgeVerified() : member;
      final credit = verified
          ? '나이가 확인되어 미션을 깨면 크레딧이 쌓여요.'
          : '얼굴 인식이 되지 않아서 크레딧은 쌓을 수 없어요.';
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('가입이 끝났어요'),
          content: Text(
            '$name 님, 환영합니다.\n$credit\n바로 시작할게요.',
            style: const TextStyle(fontSize: 20),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('확인', style: TextStyle(fontSize: 20)),
            ),
          ],
        ),
      );
      if (!mounted) return;
      // 로그인했을 때와 같이, 오늘의 미션이 있는 첫 화면으로 간다.
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
        (route) => route.isFirst,
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return KioskScaffold(
      title: '회원가입',
      guide: '이름과 아이디, 비밀번호, 출생연도를 적어 주세요.',
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        children: [
          TextField(
            controller: _name,
            enabled: !_busy,
            textInputAction: TextInputAction.next,
            style: const TextStyle(fontSize: 22),
            decoration: const InputDecoration(labelText: '이름'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _id,
            enabled: !_busy,
            autocorrect: false,
            textInputAction: TextInputAction.next,
            style: const TextStyle(fontSize: 22),
            decoration: const InputDecoration(labelText: '아이디 (4자 이상)'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _pw,
            enabled: !_busy,
            obscureText: true,
            textInputAction: TextInputAction.next,
            style: const TextStyle(fontSize: 22),
            decoration: const InputDecoration(labelText: '비밀번호 (4자 이상)'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _birthYear,
            enabled: !_busy,
            keyboardType: TextInputType.number,
            style: const TextStyle(fontSize: 22),
            decoration: const InputDecoration(labelText: '출생연도 (예: 1955)'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            Text(
              _error!,
              style: TextStyle(
                fontSize: 20,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
        ],
      ),
      bottom: ElevatedButton(
        onPressed: _busy ? null : _signup,
        child: Text(_busy ? '가입하는 중…' : '가입하기'),
      ),
    );
  }
}
