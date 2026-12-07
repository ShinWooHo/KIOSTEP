import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../data/auth_repository.dart';
import '../../widgets/notebook_paper.dart';

enum MemberMenuItem {
  shop('크레딧샵', Icons.storefront_outlined),
  history('내 미션 기록', Icons.assignment_outlined),
  settings('환경설정', Icons.settings_outlined),
  logout('로그아웃', Icons.logout_rounded);

  const MemberMenuItem(this.label, this.icon);
  final String label;
  final IconData icon;
}

class MemberHomeDrawer extends StatefulWidget {
  const MemberHomeDrawer({
    super.key,
    required this.member,
    required this.onSelected,
  });

  final Member? member;
  final ValueChanged<MemberMenuItem> onSelected;

  @override
  State<MemberHomeDrawer> createState() => _MemberHomeDrawerState();
}

class _MemberHomeDrawerState extends State<MemberHomeDrawer> {
  MemberMenuItem? _selection;

  void _select(MemberMenuItem item) {
    if (_selection != null) return;
    _selection = item;
    Scaffold.of(context).closeDrawer();
  }

  @override
  void dispose() {
    // Scaffold가 닫기 애니메이션을 마치고 서랍을 제거한 뒤에 이동한다.
    final item = _selection;
    final notify = widget.onSelected;
    if (item != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => notify(item));
    }
    super.dispose();
  }

  bool get guest => widget.member == null;

  Widget _row(MemberMenuItem item) {
    return ListTile(
      minTileHeight: 68,
      horizontalTitleGap: 12,
      minLeadingWidth: 26,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: Icon(
        guest && item == MemberMenuItem.logout
            ? Icons.login_rounded
            : item.icon,
        color: NotebookPaper.ink,
        size: 26,
      ),
      title: Text(
        // 로그인 없이 둘러보는 중이면 로그아웃 자리에 로그인하기를 보여 준다.
        guest && item == MemberMenuItem.logout ? '로그인하기' : item.label,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: NotebookPaper.ink,
        ),
      ),
      trailing: item == MemberMenuItem.logout
          ? null
          : const Icon(
              Icons.chevron_right,
              size: 21,
              color: NotebookPaper.mutedInk,
            ),
      onTap: () => _select(item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.member;
    const line = Divider(height: 1, thickness: 1, color: NotebookPaper.rule);
    return LayoutBuilder(
      builder: (context, box) => Drawer(
        width: math.min(336.0, box.maxWidth * .86),
        backgroundColor: NotebookPaper.paper,
        elevation: 0,
        shape: const RoundedRectangleBorder(),
        semanticLabel: '회원 메뉴',
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: ColoredBox(
                  color: const Color(0xFFE6EFE6),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 12, 12, 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const CircleAvatar(
                              radius: 24,
                              backgroundColor: Color(0xFFD4E3D5),
                              child: Icon(
                                Icons.person_outline_rounded,
                                size: 29,
                                color: NotebookPaper.ink,
                              ),
                            ),
                            IconButton(
                              tooltip: '메뉴 닫기',
                              icon: const Icon(Icons.close_rounded, size: 28),
                              color: NotebookPaper.ink,
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 48,
                              ),
                              onPressed: () =>
                                  Scaffold.of(context).closeDrawer(),
                            ),
                          ],
                        ),
                        if (member != null) ...[
                          const SizedBox(height: 16),
                          Semantics(
                            header: true,
                            child: Text(
                              '${member.name}님',
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: NotebookPaper.ink,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 10,
                            runSpacing: 2,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Text(
                                '보유 크레딧',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: NotebookPaper.mutedInk,
                                ),
                              ),
                              Text(
                                credits(member.credit),
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: NotebookPaper.ink,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              SliverList.list(
                children: [
                  line,
                  if (member != null) _row(MemberMenuItem.shop),
                  _row(MemberMenuItem.history),
                  _row(MemberMenuItem.settings),
                ],
              ),
              SliverFillRemaining(
                hasScrollBody: false,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [line, _row(MemberMenuItem.logout)],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
