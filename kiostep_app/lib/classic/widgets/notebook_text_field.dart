import 'package:material_ui/material_ui.dart';

/// 로그인과 가입에서 사용하는 테두리 입력칸.
/// 비밀번호 칸([password])은 오른쪽 눈 모양 단추로 적은 글자를 볼 수 있다.
class NotebookTextField extends StatefulWidget {
  const NotebookTextField({
    super.key,
    required this.label,
    required this.controller,
    this.enabled = true,
    this.password = false,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final bool enabled;
  final bool password;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;

  @override
  State<NotebookTextField> createState() => _NotebookTextFieldState();
}

class _NotebookTextFieldState extends State<NotebookTextField> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) => TextField(
    controller: widget.controller,
    enabled: widget.enabled,
    autocorrect: false,
    obscureText: widget.password && !_visible,
    enableSuggestions: !widget.password,
    keyboardType: widget.keyboardType,
    textInputAction: widget.textInputAction,
    onSubmitted: widget.onSubmitted,
    onChanged: widget.onChanged,
    style: const TextStyle(fontSize: 22),
    decoration: InputDecoration(
      labelText: widget.label,
      suffixIcon: widget.password
          ? IconButton(
              tooltip: _visible ? '비밀번호 숨기기' : '비밀번호 표시',
              onPressed: () => setState(() => _visible = !_visible),
              icon: Icon(_visible ? Icons.visibility_off : Icons.visibility),
            )
          : null,
    ),
  );
}
