import 'package:material_ui/material_ui.dart';

import '../../workspace/workspace_page_model.dart';

class Sidebar extends StatelessWidget {
  const Sidebar({
    super.key,
    required this.items,
    required this.page,
    required this.onSelected,
  });

  final List<WorkspacePageModel> items;
  final WorkspacePageModel? page;
  final ValueChanged<WorkspacePageModel> onSelected;

  @override
  Widget build(BuildContext context) {
    final scaffold = Scaffold.of(context);
    final colors = Theme.of(context).colorScheme;
    return Drawer(
      width: 270,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(16)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '功能目录',
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: '关闭功能菜单',
                      onPressed: scaffold.closeDrawer,
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Divider(color: colors.outlineVariant),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    for (final item in items)
                      ListTile(
                        dense: true,
                        title: Text(item.name),
                        selected: item.id == page?.id,
                        selectedTileColor: colors.surfaceContainerHigh,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        onTap: () {
                          onSelected(item);
                          scaffold.closeDrawer();
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
