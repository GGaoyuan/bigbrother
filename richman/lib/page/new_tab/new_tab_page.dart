import 'package:material_ui/material_ui.dart';

import '../../component/workspace_page_content.dart';

class NewTabPage extends StatelessWidget {
  const NewTabPage({super.key});

  @override
  Widget build(BuildContext context) {
    return WorkspacePageContent(
      title: '新标签页',
      child: OutlinedButton.icon(
        onPressed: Scaffold.of(context).openDrawer,
        icon: const Icon(Icons.apps_rounded),
        label: const Text('选择功能'),
      ),
    );
  }
}
