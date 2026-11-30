import 'package:material_ui/material_ui.dart';

class EmptyPage extends StatelessWidget {
  const EmptyPage({super.key, this.title});

  final String? title;

  @override
  Widget build(BuildContext context) {
    return const Text('此功能待接入');
  }
}
