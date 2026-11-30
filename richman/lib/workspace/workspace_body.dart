import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../component/sidebar/sidebar.dart';
import '../component/sidebar/sidebar_enter_button.dart';
import '../page/empty/empty_page.dart';
import '../page/national_team_etf/national_team_etf_page.dart';
import 'workspace_body_provider.dart';
import 'workspace_page_model.dart';

class WorkspaceBody extends ConsumerWidget {
  const WorkspaceBody({super.key, required this.tab, required this.items});

  final WorkspaceTab tab;
  final List<WorkspacePageModel> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(workspaceBodyProvider(tab));
    final controller = ref.read(workspaceBodyProvider(tab).notifier);
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      drawerEnableOpenDragGesture: false,
      drawer: Sidebar(
        items: items,
        page: page,
        onSelected: controller.openPage,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: const SidebarEnterButton(),
      body: switch (page) {
        WorkspacePageModel(id: 'nationalTeamEtf', :final name) =>
          NationalTeamEtfPage(title: name),
        _ => EmptyPage(title: page?.name),
      },
    );
  }
}
