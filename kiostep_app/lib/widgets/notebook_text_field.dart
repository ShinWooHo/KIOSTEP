import 'package:material_ui/material_ui.dart';

import 'notebook_sheet.dart';

/// 로그인·회원가입 종이에 놓는 글 칸. 이름표가 칸 위에 따로 있고, 칸은 둥근 테두리다.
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
  Widget build(BuildContext context) {
    const border = OutlineInputBorder(
      borderRadius: NotebookSheet.radius,
      borderSide: BorderSide(color: Color(0xff81859b)),
    );
    final password = widget.password;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text(
            widget.label,
            style: const TextStyle(
              color: NotebookSheet.navy,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          label: widget.label,
          child: TextField(
            controller: widget.controller,
            enabled: widget.enabled,
            autocorrect: false,
            obscureText: password && !_visible,
            enableSuggestions: !password,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            onSubmitted: widget.onSubmitted,
            onChanged: widget.onChanged,
            style: const TextStyle(
              fontSize: 20,
              color: NotebookSheet.navy,
              fontWeight: FontWeight.w500,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              enabledBorder: border,
              border: border,
              focusedBorder: const OutlineInputBorder(
                borderRadius: NotebookSheet.radius,
                borderSide: BorderSide(color: NotebookSheet.blue, width: 2),
              ),
              constraints: const BoxConstraints(minHeight: 56),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
              suffixIcon: password
                  ? IconButton(
                      tooltip: _visible ? '비밀번호 숨기기' : '비밀번호 표시',
                      onPressed: () => setState(() => _visible = !_visible),
                      icon: Icon(
                        _visible
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                    )
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}
