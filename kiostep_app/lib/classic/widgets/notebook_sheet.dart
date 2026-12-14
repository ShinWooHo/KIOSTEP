import 'package:material_ui/material_ui.dart';

import 'package:kiostep_app/core/app_theme.dart';

import 'notebook_paper.dart';

class NotebookSheet extends StatelessWidget {
  const NotebookSheet({
    super.key,
    required this.heading,
    required this.child,
    this.plain = false,
  });

  final String heading;
  final Widget child;
  final bool plain;

  static const background = AppTheme.background;
  static const navy = NotebookPaper.ink;
  static const blue = AppTheme.primary;
  static const edge = NotebookPaper.rule;
  static const radius = BorderRadius.all(Radius.circular(8));

  @override
  Widget build(BuildContext context) {
    final reading = heading
        .split(' ')
        .map((word) => word.split('').join('\u2060'))
        .join(' ');
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.pagePadding),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: plain ? 560 : 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  reading,
                  semanticsLabel: heading,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: 20),
              child,
            ],
          ),
        ),
      ),
    );
  }
}
