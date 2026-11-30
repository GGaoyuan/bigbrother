import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'workspace_container_provider.dart';

class WorkspaceTabAreaState {
  WorkspaceTabAreaState(List<WorkspaceTab> tabs, this.activeIndex)
    : tabs = List.unmodifiable(tabs);

  final List<WorkspaceTab> tabs;
  final int activeIndex;

  WorkspaceTab get activeTab => tabs[activeIndex];
}

final workspaceTabAreaProvider =
    NotifierProvider<WorkspaceTabAreaController, WorkspaceTabAreaState>(
      WorkspaceTabAreaController.new,
    );

class WorkspaceTabAreaController extends Notifier<WorkspaceTabAreaState> {
  int _nextTabId = 1;

  @override
  WorkspaceTabAreaState build() {
    final items = ref.watch(workspaceItemsProvider).requireValue;
    return WorkspaceTabAreaState([WorkspaceTab(0, items.first)], 0);
  }

  void addTab() {
    state = WorkspaceTabAreaState([
      ...state.tabs,
      WorkspaceTab(_nextTabId++),
    ], state.tabs.length);
  }

  void selectTab(int index) {
    state = WorkspaceTabAreaState(state.tabs, index);
  }

  void closeTab(int index) {
    final tabs = [...state.tabs]..removeAt(index);
    if (tabs.isEmpty) {
      state = WorkspaceTabAreaState([WorkspaceTab(_nextTabId++)], 0);
      return;
    }

    final previousIndex = state.activeIndex;
    final nextIndex = index < previousIndex ? previousIndex - 1 : previousIndex;
    state = WorkspaceTabAreaState(tabs, nextIndex.clamp(0, tabs.length - 1));
  }
}
