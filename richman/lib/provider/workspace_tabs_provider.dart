import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'workspace_page_provider.dart';

class WorkspaceTabsState {
  WorkspaceTabsState(List<WorkspaceTab> tabs, this.activeIndex)
    : tabs = List.unmodifiable(tabs);

  final List<WorkspaceTab> tabs;
  final int activeIndex;

  WorkspaceTab get activeTab => tabs[activeIndex];
}

final workspaceTabsProvider =
    NotifierProvider<WorkspaceTabsController, WorkspaceTabsState>(
      WorkspaceTabsController.new,
    );

class WorkspaceTabsController extends Notifier<WorkspaceTabsState> {
  int _nextTabId = 1;

  @override
  WorkspaceTabsState build() {
    final items = ref.watch(workspaceItemsProvider).requireValue;
    return WorkspaceTabsState([WorkspaceTab(0, items.first)], 0);
  }

  void addTab() {
    state = WorkspaceTabsState([
      ...state.tabs,
      WorkspaceTab(_nextTabId++),
    ], state.tabs.length);
  }

  void selectTab(int index) {
    state = WorkspaceTabsState(state.tabs, index);
  }

  void closeTab(int index) {
    final tabs = [...state.tabs]..removeAt(index);
    if (tabs.isEmpty) {
      state = WorkspaceTabsState([WorkspaceTab(_nextTabId++)], 0);
      return;
    }

    final previousIndex = state.activeIndex;
    final nextIndex = index < previousIndex ? previousIndex - 1 : previousIndex;
    state = WorkspaceTabsState(tabs, nextIndex.clamp(0, tabs.length - 1));
  }
}
