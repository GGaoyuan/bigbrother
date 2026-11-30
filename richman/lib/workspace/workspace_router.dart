import 'package:material_ui/material_ui.dart';

import '../page/national_team_etf/national_team_etf_page.dart';
import '../page/new_tab/new_tab_page.dart';
import '../component/workspace_page_content.dart';
import '../provider/workspace_page_provider.dart';

class WorkspaceRouter extends StatelessWidget {
  const WorkspaceRouter({super.key, required this.destination});

  final WorkspacePage? destination;

  @override
  Widget build(BuildContext context) {
    final child = switch (destination) {
      null => const NewTabPage(),
      WorkspacePage(id: 'nationalTeamEtf', :final name) => NationalTeamEtfPage(
        title: name,
      ),
      WorkspacePage(:final name) => WorkspacePageContent(
        title: name,
        child: const Text('此功能待接入'),
      ),
    };
    // 标签状态决定内容区唯一的路由，路由本身不维护返回栈。
    return Navigator(
      pages: [
        _WorkspaceRoutePage(
          key: ValueKey(destination?.id ?? 'newTab'),
          name: destination?.id ?? 'newTab',
          child: child,
        ),
      ],
      onDidRemovePage: (_) {},
    );
  }
}

class _WorkspaceRoutePage extends Page<void> {
  const _WorkspaceRoutePage({
    required super.key,
    required super.name,
    required this.child,
  }) : super(canPop: false);

  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) => PageRouteBuilder<void>(
    settings: this,
    transitionDuration: Duration.zero,
    reverseTransitionDuration: Duration.zero,
    pageBuilder: (_, _, _) => child,
  );
}
