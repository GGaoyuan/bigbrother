import 'package:material_ui/material_ui.dart';

class WorkspacePageContent extends StatelessWidget {
  const WorkspacePageContent({
    super.key,
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              key: const ValueKey('page-heading'),
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            DefaultTextStyle.merge(
              style: TextStyle(color: colors.onSurfaceVariant),
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}
