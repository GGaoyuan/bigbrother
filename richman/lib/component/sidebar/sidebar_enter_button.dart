import 'package:material_ui/material_ui.dart';

class SidebarEnterButton extends StatelessWidget {
  const SidebarEnterButton({super.key});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      heroTag: null,
      tooltip: '打开功能菜单',
      shape: const CircleBorder(),
      backgroundColor: Colors.white,
      onPressed: Scaffold.of(context).openDrawer,
      child: ClipOval(
        child: Image.asset('assets/cat.png', width: 44, height: 44),
      ),
    );
  }
}
