import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'workspace_page_model.dart';

final workspaceItemsProvider = FutureProvider<List<WorkspacePageModel>>((
  ref,
) async {
  final contents = await rootBundle.loadString('data/workspace_items.json');
  final items = jsonDecode(contents);
  if (items is! List || items.isEmpty) {
    throw const FormatException('工作区配置至少需要一个条目');
  }

  final ids = <String>{};
  final pages = <WorkspacePageModel>[];
  for (final item in items) {
    if (item case {'id': final String id, 'name': final String name}
        when id.trim().isNotEmpty && name.trim().isNotEmpty && ids.add(id)) {
      pages.add(WorkspacePageModel(id: id, name: name));
    } else {
      throw const FormatException('工作区条目的 ID 必须唯一，且 ID 和名称均不能为空');
    }
  }
  return List.unmodifiable(pages);
});

class WorkspaceTab {
  const WorkspaceTab(this.id, [this.initialPage]);

  final int id;
  final WorkspacePageModel? initialPage;
}

final workspaceBodyProvider = NotifierProvider.autoDispose
    .family<WorkspaceBodyController, WorkspacePageModel?, WorkspaceTab>(
      WorkspaceBodyController.new,
    );

class WorkspaceBodyController extends Notifier<WorkspacePageModel?> {
  WorkspaceBodyController(this.tab);

  final WorkspaceTab tab;

  @override
  WorkspacePageModel? build() => tab.initialPage;

  void openPage(WorkspacePageModel page) => state = page;
}
