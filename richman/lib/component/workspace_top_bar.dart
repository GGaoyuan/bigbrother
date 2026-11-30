import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../provider/workspace_page_provider.dart';
import '../provider/workspace_tabs_provider.dart';

class WorkspaceTopBar extends ConsumerStatefulWidget {
  const WorkspaceTopBar({
    super.key,
    required this.tabs,
    required this.onAdd,
    required this.onSelect,
    required this.onClose,
  });

  final WorkspaceTabsState tabs;
  final VoidCallback onAdd;
  final ValueChanged<int> onSelect;
  final ValueChanged<int> onClose;

  @override
  ConsumerState<WorkspaceTopBar> createState() => _WorkspaceTopBarState();
}

class _WorkspaceTopBarState extends ConsumerState<WorkspaceTopBar> {
  static const _tabWidth = 164.0;
  static const _tabGap = 4.0;

  final _scroll = ScrollController();

  @override
  void didUpdateWidget(covariant WorkspaceTopBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tabs.activeTab.id != widget.tabs.activeTab.id) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _revealActiveTab());
    }
  }

  void _revealActiveTab() {
    if (!_scroll.hasClients) return;
    final left = widget.tabs.activeIndex * (_tabWidth + _tabGap);
    final right = left + _tabWidth;
    final position = _scroll.position;
    if (left < position.pixels) {
      _scroll.jumpTo(left);
    } else if (right > position.pixels + position.viewportDimension) {
      final offset = right - position.viewportDimension;
      _scroll.jumpTo(offset.clamp(0.0, position.maxScrollExtent));
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tabs = widget.tabs;
    final colors = Theme.of(context).colorScheme;
    final isMac = defaultTargetPlatform == TargetPlatform.macOS;
    return Container(
      height: 52,
      padding: EdgeInsets.only(left: isMac ? 82 : 12, right: 10),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: Row(
        children: [
          Flexible(
            child: SingleChildScrollView(
              controller: _scroll,
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var index = 0; index < tabs.tabs.length; index++)
                    Padding(
                      padding: const EdgeInsets.only(right: _tabGap),
                      child: _tab(tabs.tabs[index], index),
                    ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: '新建标签页',
            icon: Icon(Icons.add_rounded, color: colors.onSurface),
            onPressed: widget.onAdd,
          ),
        ],
      ),
    );
  }

  Widget _tab(WorkspaceTab tab, int index) {
    final colors = Theme.of(context).colorScheme;
    final selected = index == widget.tabs.activeIndex;
    final page = ref.watch(workspacePageProvider(tab));
    final title = page?.name ?? '新标签页';
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(8)),
    );
    return Semantics(
      selected: selected,
      child: Material(
        shape: shape,
        color: selected ? Colors.white : Colors.transparent,
        child: InkWell(
          key: ValueKey('workspace-tab-${tab.id}'),
          customBorder: shape,
          onTap: () => widget.onSelect(index),
          child: SizedBox(
            width: _tabWidth,
            height: 36,
            child: Row(
              children: [
                const SizedBox(width: 10),
                Icon(
                  page == null
                      ? Icons.tab_rounded
                      : Icons.space_dashboard_outlined,
                  color: colors.primary,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.onSurface,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: '关闭${title}标签页',
                  onPressed: () => widget.onClose(index),
                  icon: Icon(Icons.close_rounded, color: colors.onSurface),
                  iconSize: 16,
                  constraints: const BoxConstraints.tightFor(
                    width: 32,
                    height: 32,
                  ),
                  padding: EdgeInsets.zero,
                ),
                const SizedBox(width: 2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
