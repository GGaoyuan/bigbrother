import 'package:material_ui/material_ui.dart';

import '../../component/workspace_page_content.dart';

class NationalTeamEtfPage extends StatelessWidget {
  const NationalTeamEtfPage({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return WorkspacePageContent(title: title, child: const Text('ETF 数据待接入'));
  }
}
