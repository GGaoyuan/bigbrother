import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../component/sidebar/sidebar_enter_button.dart';
import '../component/sidebar/sidebar.dart';
import 'workspace_router.dart';
import 'workspace_container_provider.dart';

class WorkspaceContainer extends ConsumerWidget {
  const WorkspaceContainer({super.key, required this.tab, required this.items});

  final WorkspaceTab tab;
  final List<WorkspacePage> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final route = ref.watch(workspaceContainerProvider(tab));
    final controller = ref.read(workspaceContainerProvider(tab).notifier);
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      drawerEnableOpenDragGesture: false,
      drawer: Sidebar(
        items: items,
        page: route,
        onSelected: controller.openPage,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: const SidebarEnterButton(),
      body: WorkspaceRouter(destination: route),
    );
  }
}
