import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'workspace_container.dart';
import '../provider/workspace_page_provider.dart';
import '../provider/workspace_tabs_provider.dart';
import '../component/workspace_top_bar.dart';

class WorkspaceTabs extends ConsumerWidget {
  const WorkspaceTabs({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(workspaceItemsProvider)
        .when(
          data: (items) => _buildTabs(context, ref, items),
          loading: () =>
              const Scaffold(body: Center(child: CircularProgressIndicator())),
          error: (_, _) =>
              const Scaffold(body: Center(child: Text('无法加载功能目录，请检查工作区配置。'))),
        );
  }

  Widget _buildTabs(
    BuildContext context,
    WidgetRef ref,
    List<WorkspacePage> items,
  ) {
    final state = ref.watch(workspaceTabsProvider);
    final controller = ref.read(workspaceTabsProvider.notifier);
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: Column(
        children: [
          WorkspaceTopBar(
            tabs: state,
            onAdd: controller.addTab,
            onSelect: controller.selectTab,
            onClose: controller.closeTab,
          ),
          Expanded(
            child: IndexedStack(
              index: state.activeIndex,
              children: [
                for (final tab in state.tabs)
                  ExcludeFocus(
                    key: ValueKey(tab.id),
                    excluding: tab != state.activeTab,
                    child: TickerMode(
                      enabled: tab == state.activeTab,
                      child: WorkspaceContainer(tab: tab, items: items),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
