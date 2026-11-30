import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:richman/main.dart';
import 'package:richman/workspace/workspace_container_provider.dart';

void main() {
  const pageHeading = ValueKey('page-heading');

  String currentPage(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(pageHeading)).data!;

  Future<void> startApp(WidgetTester tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.runAsync(() => container.read(workspaceItemsProvider.future));
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('猫猫按钮打开侧栏，选择项目切换当前页面', (tester) async {
    await startApp(tester);
    expect(currentPage(tester), '行情');

    await tester.tap(find.byTooltip('打开功能菜单'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, '市场情绪'));
    await tester.pumpAndSettle();

    expect(currentPage(tester), '市场情绪');
    expect(find.widgetWithText(ListTile, '市场情绪'), findsNothing);
  });

  testWidgets('新建标签后可独立导航，切换标签保留各自页面', (tester) async {
    await startApp(tester);
    await tester.tap(find.byTooltip('新建标签页'));
    await tester.pumpAndSettle();
    expect(currentPage(tester), '新标签页');

    await tester.tap(find.byTooltip('打开功能菜单'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, '今日大盘'));
    await tester.pumpAndSettle();
    expect(currentPage(tester), '今日大盘');

    await tester.tap(find.byKey(const ValueKey('workspace-tab-0')));
    await tester.pumpAndSettle();
    expect(currentPage(tester), '行情');

    await tester.tap(find.byKey(const ValueKey('workspace-tab-1')));
    await tester.pumpAndSettle();
    expect(currentPage(tester), '今日大盘');

    await tester.tap(find.byTooltip('关闭今日大盘标签页'));
    await tester.pumpAndSettle();
    expect(currentPage(tester), '行情');
  });

  testWidgets('关闭最后一个标签后保留一个空白标签页', (tester) async {
    await startApp(tester);
    await tester.tap(find.byTooltip('关闭行情标签页'));
    await tester.pumpAndSettle();

    expect(currentPage(tester), '新标签页');
    expect(find.byTooltip('新建标签页'), findsOneWidget);
  });
}
