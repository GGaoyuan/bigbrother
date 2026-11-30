import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'workspace/workspace_tab_area.dart';

void main() {
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Richman',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF216C63))
            .copyWith(
              surface: const Color(0xFFF7FAFA),
              surfaceContainerHigh: const Color(0xFFDFEBED),
              outlineVariant: const Color(0xFFC8D9DB),
              onSurface: const Color(0xFF172D32),
              onSurfaceVariant: const Color(0xFF4B656A),
            ),
      ),
      home: const WorkspaceTabArea(),
    );
  }
}
