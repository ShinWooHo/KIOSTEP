import 'package:flutter/foundation.dart' show Uint8List;
import 'package:material_ui/material_ui.dart';

import 'package:kiostep_app/data/auth_repository.dart';
import 'package:kiostep_app/data/face_repository.dart';
import 'package:kiostep_app/core/app_theme.dart';

import '../../widgets/kiosk_scaffold.dart';
import '../../widgets/notebook_text_field.dart';

import 'package:kiostep_app/screens/common/signup_form.dart';


/// F-M01 회원가입. 서버(DB)에 회원을 저장한다.
///
/// 칸과 가입 순서는 새 화면과 같은 [SignupForm]을 쓴다.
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

class _SignupScreenState extends State<SignupScreen>
    with SignupForm<SignupScreen> {
  @override
  AuthRepository? get injectedRepository => widget.repository;
  @override
  FaceRepository? get faceRepository => widget.faceRepository;
  @override
  Future<Uint8List> Function()? get takePhoto => widget.takePhoto;

  @override
  Widget signupTextField({
    required String label,
    required TextEditingController controller,
    required bool enabled,
    bool password = false,
    TextInputType? keyboardType,
    TextInputAction textInputAction = TextInputAction.next,
    ValueChanged<String>? onSubmitted,
    ValueChanged<String>? onChanged,
  }) => NotebookTextField(
    label: label,
    controller: controller,
    enabled: enabled,
    password: password,
    keyboardType: keyboardType,
    textInputAction: textInputAction,
    onSubmitted: onSubmitted,
    onChanged: onChanged,
  );

  @override
  Widget build(BuildContext context) {
    return KioskScaffold(
      title: '회원가입',
      guide: SignupForm.signupGuide,
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        children: signupFields(context),
      ),
      bottom: ElevatedButton(
        onPressed: signupBusy ? null : submitSignup,
        child: Text(signupButtonText),
      ),
    );
  }
}
