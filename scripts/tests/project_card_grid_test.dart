import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neiroha/l10n/generated/app_localizations.dart';
import 'package:neiroha/presentation/theme/app_theme.dart';
import 'package:neiroha/presentation/widgets/project_card_grid.dart';

ProjectCardData _project(String name, int day, [String? subtitle]) =>
    ProjectCardData(
      name: name,
      icon: Icons.menu_book,
      id: name,
      updatedAt: DateTime(2026, 6, day),
      subtitle: subtitle,
    );

final _items = [
  _project('beta', 1, 'Low [tide] at noon'),
  _project('ALPHA', 2, 'Lighthouse'),
  _project('Zulu', 3, 'Tide schedule.mov'),
];

Future<void> _show(
  WidgetTester t,
  Widget body, {
  double scale = 1,
  Size size = const Size(660, 760),
}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(body: body),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> _tap(WidgetTester t, Finder target) async {
  await t.ensureVisible(target);
  await t.tap(target);
  await t.pumpAndSettle();
}

Future<void> _sort(WidgetTester t, String label) async {
  await _tap(t, find.byTooltip('Sort projects'));
  await _tap(
    t,
    find.ancestor(
      of: find.text(label),
      matching: find.byWidgetPredicate((w) => w is CheckedPopupMenuItem),
    ),
  );
}

void main() {
  testWidgets('sorts a copy and opens the top matching preview', (t) async {
    final opened = <String>[];
    await _show(t, ProjectCardGrid(projects: _items, onOpen: opened.add));
    double top(String name) => t.getTopLeft(find.text(name)).dy;
    expect(top('Zulu'), lessThan(top('ALPHA')));
    await _sort(t, 'Oldest update first');
    expect(top('beta'), lessThan(top('ALPHA')));
    await _sort(t, 'Name, A to Z');
    expect(top('ALPHA'), lessThan(top('beta')));
    expect(top('beta'), lessThan(top('Zulu')));
    await _sort(t, 'Name, Z to A');
    expect(top('Zulu'), lessThan(top('beta')));
    expect(_items.first.name, 'beta');
    await t.enterText(find.byType(TextField), ' TIDE ');
    await t.pumpAndSettle();
    expect(find.text('ALPHA'), findsNothing);
    expect(find.text('2 of 3'), findsOneWidget);
    await t.testTextInput.receiveAction(TextInputAction.search);
    await t.pumpAndSettle();
    expect(opened, ['Zulu']);
    await t.enterText(find.byType(TextField), '[TIDE]');
    await t.pumpAndSettle();
    expect(find.text('Zulu'), findsNothing);
    expect(find.text('beta'), findsOneWidget);
    await t.testTextInput.receiveAction(TextInputAction.search);
    expect(opened, ['Zulu', 'beta']);
  });

  testWidgets('keyboard search can select and escape with no stale opens', (
    t,
  ) async {
    final opened = <String>[];
    await _show(t, ProjectCardGrid(projects: _items, onOpen: opened.add));
    final field = find.byType(TextField);
    final input = t.widget<TextField>(field);
    for (final modifier in [
      LogicalKeyboardKey.controlLeft,
      LogicalKeyboardKey.metaLeft,
    ]) {
      await t.sendKeyDownEvent(modifier);
      await t.sendKeyEvent(LogicalKeyboardKey.keyF);
      await t.sendKeyUpEvent(modifier);
      await t.pumpAndSettle();
      expect(input.focusNode!.hasFocus, isTrue);
      expect(input.controller!.selection.baseOffset, 0);
      expect(
        input.controller!.selection.extentOffset,
        input.controller!.text.length,
      );
      await t.enterText(field, '!!');
      await t.pumpAndSettle();
    }
    expect(find.text('No matches'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(input.controller!.text, isEmpty);
    expect(find.text('ALPHA'), findsOneWidget);
    await t.enterText(field, 'Other');
    await t.pumpAndSettle();
    await t.testTextInput.receiveAction(TextInputAction.search);
    expect(opened, isEmpty);
    await _tap(t, find.text('Clear'));
    expect(find.text('ALPHA'), findsOneWidget);
  });

  testWidgets('returning restores query, sort, layout and offset per page', (
    t,
  ) async {
    final items = [
      for (var i = 1; i <= 40; i++)
        _project('Demo ${i.toString().padLeft(2, '0')}', i),
    ];
    final page = ValueNotifier('reader');
    addTearDown(page.dispose);
    await _show(
      t,
      ValueListenableBuilder(
        valueListenable: page,
        builder: (_, value, _) => ProjectCardGrid(
          key: PageStorageKey<String>(value),
          projects: items,
          onOpen: (_) => page.value = 'video',
        ),
      ),
    );
    await _sort(t, 'Oldest update first');
    await _tap(t, find.byTooltip('Show compact list'));
    await t.enterText(find.byType(TextField), 'Demo');
    await t.pumpAndSettle();
    final item = find.text('Demo 24', findRichText: true);
    await t.scrollUntilVisible(
      item,
      302,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ),
    );
    await t.pumpAndSettle();
    final before = t.getTopLeft(item).dy;
    await t.tap(item);
    await t.pumpAndSettle();
    expect(find.text('Demo 40'), findsOneWidget);
    expect(find.byTooltip('Show compact list'), findsOneWidget);
    expect(
      t.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
    page.value = 'reader';
    await t.pumpAndSettle();
    expect(
      t.widget<TextField>(find.byType(TextField)).controller!.text,
      'Demo',
    );
    expect(find.byTooltip('Show cards'), findsOneWidget);
    expect(t.getTopLeft(item).dy, closeTo(before, 1));
    await _tap(t, find.byTooltip('Clear'));
    expect(find.text('Demo 01'), findsOneWidget);
    expect(item, findsNothing);
  });

  for (final w in [304.0, 860.0, 1360.0]) {
    testWidgets('cards and list expose actions at 2x text on $w', (t) async {
      final items = [
        _project('北极星 🌠 In the tower ' * 4, 2, 'Stories for my child. ' * 12),
      ];
      final settings = <ProjectCardData>[];
      await _show(
        t,
        ProjectCardGrid(
          projects: items,
          onOpen: (_) => fail('Menu opened the project'),
          onSettings: settings.add,
        ),
        size: Size(w, 560),
        scale: 2,
      );
      for (final mode in ['Show compact list', 'Show cards']) {
        expect(t.takeException(), isNull);
        await _sort(t, 'Name, A to Z');
        await _tap(t, find.byIcon(Icons.more_vert_rounded));
        await _tap(t, find.text('Settings'));
        expect(settings.last, same(items.first));
        await _tap(t, find.byTooltip(mode));
      }
      expect(settings, hasLength(2));
      expect(t.takeException(), isNull);
    });
  }
}
