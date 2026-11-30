import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'workspace_body_provider.dart';

class WorkspaceAreaState {
  WorkspaceAreaState(List<WorkspaceTab> tabs, this.activeIndex)
    : tabs = List.unmodifiable(tabs);

  final List<WorkspaceTab> tabs;
  final int activeIndex;

  WorkspaceTab get activeTab => tabs[activeIndex];
}

final workspaceAreaProvider =
    NotifierProvider<WorkspaceAreaController, WorkspaceAreaState>(
      WorkspaceAreaController.new,
    );

class WorkspaceAreaController extends Notifier<WorkspaceAreaState> {
  int _nextTabId = 1;

  @override
  WorkspaceAreaState build() {
    final items = ref.watch(workspaceItemsProvider).requireValue;
    return WorkspaceAreaState([WorkspaceTab(0, items.first)], 0);
  }

  void addTab() {
    state = WorkspaceAreaState([
      ...state.tabs,
      WorkspaceTab(_nextTabId++),
    ], state.tabs.length);
  }

  void selectTab(int index) {
    state = WorkspaceAreaState(state.tabs, index);
  }

  void closeTab(int index) {
    final tabs = [...state.tabs]..removeAt(index);
    if (tabs.isEmpty) {
      state = WorkspaceAreaState([WorkspaceTab(_nextTabId++)], 0);
      return;
    }

    final previousIndex = state.activeIndex;
    final nextIndex = index < previousIndex ? previousIndex - 1 : previousIndex;
    state = WorkspaceAreaState(tabs, nextIndex.clamp(0, tabs.length - 1));
  }
}
