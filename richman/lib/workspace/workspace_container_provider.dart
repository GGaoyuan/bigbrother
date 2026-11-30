import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class WorkspacePage {
  const WorkspacePage({required this.id, required this.name});

  final String id;
  final String name;
}

final workspaceItemsProvider = FutureProvider<List<WorkspacePage>>((ref) async {
  final contents = await rootBundle.loadString('data/workspace_items.json');
  final items = jsonDecode(contents);
  if (items is! List || items.isEmpty) {
    throw const FormatException('工作区配置至少需要一个条目');
  }

  final ids = <String>{};
  final pages = <WorkspacePage>[];
  for (final item in items) {
    if (item case {'id': final String id, 'name': final String name}
        when id.trim().isNotEmpty && name.trim().isNotEmpty && ids.add(id)) {
      pages.add(WorkspacePage(id: id, name: name));
    } else {
      throw const FormatException('工作区条目的 ID 必须唯一，且 ID 和名称均不能为空');
    }
  }
  return List.unmodifiable(pages);
});

class WorkspaceTab {
  const WorkspaceTab(this.id, [this.initialPage]);

  final int id;
  final WorkspacePage? initialPage;
}

final workspaceContainerProvider = NotifierProvider.autoDispose
    .family<WorkspaceContainerController, WorkspacePage?, WorkspaceTab>(
      WorkspaceContainerController.new,
    );

class WorkspaceContainerController extends Notifier<WorkspacePage?> {
  WorkspaceContainerController(this.tab);

  final WorkspaceTab tab;

  @override
  WorkspacePage? build() => tab.initialPage;

  void openPage(WorkspacePage page) => state = page;
}
