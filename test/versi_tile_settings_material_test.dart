import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:versi_tile_settings_material/versi_tile_settings_material.dart';

/// One category of [tiles] in a wide [SettingsActivity], so its page shows
/// without a tap.
Future<void> _pump(WidgetTester tester, List<SettingTile> tiles) async {
  tester.view.physicalSize = const Size(1200, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SettingsActivity(
          settings: [SettingCategory(id: 'page', title: 'Page', tiles: tiles)],
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  late MemorySettingsStorage storage;
  setUp(() {
    SettingsStorage.instance = storage = MemorySettingsStorage();
    SettingsUi.framework = MaterialSettingsUi();
  });

  testWidgets('toggle stores its value under its key', (tester) async {
    final seen = <Object?>[];
    await _pump(tester, [
      SettingTile<bool>(
        type: .toggle,
        id: 'lights',
        key: 'lightsKey',
        title: 'Lights',
        defaultval: false,
        onChanged: (v) {
          seen.add(v);
          return true;
        },
      ),
    ]);
    SwitchListTile toggle() =>
        tester.widget(find.widgetWithText(SwitchListTile, 'Lights'));
    expect(toggle().value, isFalse);
    expect(storage.containsKey('lightsKey'), isFalse);

    await tester.tap(find.text('Lights'));
    await tester.pump();
    expect(seen, [true]);
    expect(storage.get('lightsKey'), true);
    expect(toggle().value, isTrue);

    // Writes from elsewhere show on the open page.
    await storage.set('lightsKey', false);
    await tester.pump();
    expect(toggle().value, isFalse);
  });

  testWidgets('onChanged returning false keeps the stored value', (
    tester,
  ) async {
    await _pump(tester, [
      SettingTile<bool>(
        type: .toggle,
        id: 'locked',
        key: 'lockedKey',
        title: 'Locked',
        defaultval: false,
        onChanged: (_) => false,
      ),
    ]);
    await tester.tap(find.text('Locked'));
    await tester.pump();
    expect(storage.containsKey('lockedKey'), isFalse);
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isFalse,
    );
  });

  testWidgets(
    'numberField commits valid values and null for text out of range',
    (tester) async {
      final committed = <Object?>[];
      await _pump(tester, [
        SettingTile<double?>(
          type: .numberField,
          id: 'height',
          title: 'Height',
          unit: 'mm',
          min: 0,
          max: 10,
          defaultval: 5,
          onChanged: (v) {
            committed.add(v);
            return true;
          },
        ),
      ]);
      final field = find.widgetWithText(TextField, 'Height');
      expect(tester.widget<TextField>(field).controller!.text, '5');

      await tester.enterText(field, '7.5');
      await tester.pump();
      expect(committed.last, 7.5);
      expect(find.text('Enter a value from 0 to 10'), findsNothing);

      await tester.enterText(field, '12');
      await tester.pump();
      expect(committed.last, isNull);
      expect(find.text('Enter a value from 0 to 10'), findsOneWidget);

      await tester.enterText(field, 'abc');
      await tester.pump();
      expect(committed.last, isNull);
      expect(find.text('Enter a number from 0 to 10'), findsOneWidget);

      expect(committed, [7.5, null, null]);
    },
  );

  testWidgets(
    'slider reports onChanging while dragging and commits once on release',
    (tester) async {
      final changing = <Object?>[];
      final committed = <Object?>[];
      await _pump(tester, [
        SettingTile<double>(
          type: .decimalSlider,
          id: 'speed',
          key: 'speedKey',
          title: 'Speed',
          min: 0,
          max: 10,
          step: 0.5,
          defaultval: 2,
          onChanging: changing.add,
          onChanged: (v) {
            committed.add(v);
            return true;
          },
        ),
      ]);
      final slider = find.byType(Slider);
      expect(tester.widget<Slider>(slider).value, 2);

      final gesture = await tester.startGesture(tester.getCenter(slider));
      await tester.pump();
      await gesture.moveBy(const Offset(100, 0));
      await tester.pump();
      expect(changing, isNotEmpty);
      expect(committed, isEmpty);
      expect(storage.containsKey('speedKey'), isFalse);
      await gesture.up();
      await tester.pump();

      expect(committed, hasLength(1));
      final value = committed.single as double;
      expect(value, greaterThan(5));
      expect(value % 0.5, 0); // snapped to the step
      expect(changing.last, value);
      expect(storage.get('speedKey'), value);
      expect(tester.widget<Slider>(slider).value, value);
    },
  );

  testWidgets('disabled tiles are shown but ignore input', (tester) async {
    final changes = <Object?>[];
    bool record(Object? v) {
      changes.add(v);
      return true;
    }

    var pressed = 0;
    await _pump(tester, [
      SettingTile<bool>(
        type: .toggle,
        id: 'toggle',
        key: 'toggleKey',
        title: 'Toggle',
        defaultval: true,
        enabled: false,
        onChanged: record,
      ),
      SettingTile<double?>(
        type: .numberField,
        id: 'number',
        title: 'Number',
        defaultval: 1,
        enabled: false,
        onChanged: record,
      ),
      SettingTile<double>(
        type: .decimalSlider,
        id: 'slider',
        title: 'Slider',
        min: 0,
        max: 10,
        defaultval: 3,
        enabled: false,
        onChanged: record,
      ),
      SettingTile<String>(
        type: .segmentedChoice,
        id: 'choice',
        title: 'Choice',
        defaultval: 'a',
        choices: const {'a': 'Alpha', 'b': 'Beta'},
        enabled: false,
        onChanged: record,
      ),
      SettingTile.buttons('actions', [
        SettingAction(label: 'Press', onPressed: () => pressed++),
      ], enabled: false),
    ]);

    expect(find.text('Toggle'), findsOneWidget);
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isTrue,
    );
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged,
      isNull,
    );
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    expect(tester.widget<Slider>(find.byType(Slider)).onChanged, isNull);
    expect(
      tester
          .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Press'))
          .onPressed,
      isNull,
    );

    await tester.tap(find.text('Toggle'));
    await tester.tap(find.text('Beta'));
    await tester.tap(find.text('Press'));
    await tester.drag(find.byType(Slider), const Offset(100, 0));
    await tester.pump();
    expect(changes, isEmpty);
    expect(pressed, 0);
    expect(storage.containsKey('toggleKey'), isFalse);
  });

  testWidgets(
    'message and buttons run their actions, asking first when confirm is set',
    (tester) async {
      final log = <String>[];
      await _pump(tester, [
        SettingTile.message(
          'notice',
          'Unsaved changes',
          subtitle: 'Apply or revert',
          severity: .warning,
          actions: [
            SettingAction(
              label: 'Revert',
              style: .text,
              onPressed: () => log.add('revert'),
            ),
          ],
        ),
        SettingTile.buttons('actions', [
          SettingAction(
            label: 'Save',
            style: .filled,
            onPressed: () => log.add('save'),
          ),
          SettingAction(
            label: 'Reset',
            onPressed: () => log.add('reset'),
            confirm: const SettingConfirmation(
              title: 'Reset everything?',
              message: 'This cannot be undone.',
              confirmLabel: 'Reset now',
            ),
          ),
          const SettingAction(label: 'Unavailable'),
        ]),
      ]);
      expect(find.text('Unsaved changes'), findsOneWidget);
      expect(find.text('Apply or revert'), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber), findsOneWidget);

      await tester.tap(find.text('Revert'));
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(log, ['revert', 'save']);

      expect(
        tester
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Unavailable'),
            )
            .onPressed,
        isNull,
      );

      // Cancel keeps the action from running.
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();
      expect(find.text('Reset everything?'), findsOneWidget);
      expect(find.text('This cannot be undone.'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Reset everything?'), findsNothing);
      expect(log, ['revert', 'save']);

      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset now'));
      await tester.pumpAndSettle();
      expect(log, ['revert', 'save', 'reset']);
    },
  );

  testWidgets(
    'imageGallery shows each title and a placeholder for missing images',
    (tester) async {
      await _pump(tester, [
        SettingTile<List<SettingImageBytes?>>(
          type: .imageGallery,
          id: 'cameras',
          title: 'Cameras',
          defaultval: const [null, null],
          images: const [
            SettingImage(
              title: 'Camera 1',
              placeholder: 'No frame from Camera 1',
            ),
            SettingImage(title: 'Camera 2', aspectRatio: 16 / 9),
          ],
        ),
      ]);
      expect(find.text('Camera 1'), findsOneWidget);
      expect(find.text('Camera 2'), findsOneWidget);
      expect(find.text('No frame from Camera 1'), findsOneWidget);
      expect(find.text('No image'), findsOneWidget); // the default placeholder
      expect(find.byType(Image), findsNothing);
      expect(find.byType(AspectRatio), findsNWidgets(2));
    },
  );

  testWidgets('slider value can be typed and applied with Enter', (
    tester,
  ) async {
    final changing = <dynamic>[];
    final committed = <dynamic>[];
    await _pump(tester, [
      SettingTile<double>(
        type: SettingTileType.decimalSlider,
        id: 'delay',
        title: 'Delay',
        defaultval: 10,
        min: 0,
        max: 50,
        step: 0.5,
        unit: 'ms',
        onChanging: changing.add,
        onChanged: (v) {
          committed.add(v);
          return true;
        },
      ),
    ]);
    await tester.tap(find.text('10.0 ms'));
    await tester.pump();
    final field = find.byType(TextField);
    expect(field, findsOneWidget);
    await tester.enterText(field, '23.3');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(committed, [23.5]); // snapped to the 0.5 step
    expect(changing, [23.5]);
    expect(find.byType(TextField), findsNothing);

    // Out of range is clamped; Escape cancels without committing.
    await tester.tap(find.textContaining(' ms'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '999');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(committed.last, 50.0);
    await tester.tap(find.textContaining(' ms'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '5');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(committed, hasLength(2));
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('page is centred with the scrollbar at the pane edge', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(tester, [
      for (var i = 0; i < 40; i++)
        SettingTile<bool>(
          type: SettingTileType.toggle,
          id: 't$i',
          title: 'Toggle $i',
          defaultval: false,
        ),
    ]);
    final list = tester.getRect(find.byType(ListView).last);
    final tile = tester.getRect(find.byType(SwitchListTile).first);
    // The list spans the pane; the tiles sit in the middle of it.
    expect((tile.center.dx - list.center.dx).abs(), lessThan(2));
    expect(tile.width, lessThanOrEqualTo(800));
    expect(tester.takeException(), isNull); // no Scrollbar controller assertion
  });

  group('platform defaults', () {
    tearDown(() => debugOnPlatformOverride = null);

    test('desktop is compact with visible scrollbars and pointer hints', () {
      for (final os in ['windows', 'macos', 'linux']) {
        debugOnPlatformOverride = os;
        final ui = MaterialSettingsUi();
        expect(ui.density, VisualDensity.compact, reason: os);
        expect(ui.alwaysShowScrollbar, isTrue, reason: os);
        expect(ui.pointerHints, isTrue, reason: os);
      }
    });

    test('touch platforms keep the standard density', () {
      for (final os in ['android', 'ios']) {
        debugOnPlatformOverride = os;
        final ui = MaterialSettingsUi();
        expect(ui.density, VisualDensity.standard, reason: os);
        expect(ui.alwaysShowScrollbar, isFalse, reason: os);
        expect(ui.pointerHints, isFalse, reason: os);
      }
    });

    test('arguments override the platform defaults', () {
      debugOnPlatformOverride = 'windows';
      final ui = MaterialSettingsUi(
        density: VisualDensity.comfortable,
        alwaysShowScrollbar: false,
        pointerHints: false,
      );
      expect(ui.density, VisualDensity.comfortable);
      expect(ui.alwaysShowScrollbar, isFalse);
      expect(ui.pointerHints, isFalse);
    });

    testWidgets('pages use the framework density and scrollbar setting', (
      tester,
    ) async {
      SettingsUi.framework = MaterialSettingsUi(
        density: VisualDensity.comfortable,
        alwaysShowScrollbar: false,
      );
      await _pump(tester, [
        const SettingTile<bool>(
          type: SettingTileType.toggle,
          id: 't',
          title: 'T',
          defaultval: false,
        ),
      ]);
      final context = tester.element(find.byType(SwitchListTile));
      expect(Theme.of(context).visualDensity, VisualDensity.comfortable);
      expect(
        tester.widget<Scrollbar>(find.byType(Scrollbar).last).thumbVisibility,
        isFalse,
      );
    });
  });

  testWidgets('a new revision shows the value again in a text field', (
    tester,
  ) async {
    Future<void> pumpWith(int revision) => _pump(tester, [
      SettingTile<String>(
        type: SettingTileType.text,
        id: 'name',
        title: 'Name',
        defaultval: 'alpha',
        revision: revision,
        onChanged: (_) => false, // the screen keeps 'alpha'
      ),
    ]);
    await pumpWith(0);
    final field = find.widgetWithText(TextField, 'Name');
    await tester.enterText(field, 'typed');
    await tester.pump();
    await pumpWith(0);
    expect(
      tester.widget<TextField>(field).controller!.text,
      'typed',
    ); // keeps the typing
    await pumpWith(1);
    expect(tester.widget<TextField>(field).controller!.text, 'alpha');
  });

  testWidgets('multiChoice keeps the choice order and minSelected', (
    tester,
  ) async {
    final committed = <Object?>[];
    await _pump(tester, [
      SettingTile<List<String>>(
        type: SettingTileType.multiChoice,
        id: 'days',
        key: 'daysKey',
        title: 'Days',
        defaultval: const ['tue'],
        minSelected: 1,
        choices: const {'mon': 'Mon', 'tue': 'Tue', 'wed': 'Wed'},
        onChanged: (v) {
          committed.add(v);
          return true;
        },
      ),
    ]);
    // The last selected chip cannot be turned off.
    expect(
      tester
          .widget<FilterChip>(find.widgetWithText(FilterChip, 'Tue'))
          .onSelected,
      isNull,
    );
    await tester.tap(find.text('Mon'));
    await tester.pump();
    expect(committed.last, ['mon', 'tue']);
    expect(storage.get('daysKey'), ['mon', 'tue']);
  });

  testWidgets('floating action runs after its confirmation', (tester) async {
    var applied = 0;
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SettingsActivity(
            settings: [
              SettingCategory(
                id: 'page',
                description: 'About this page',
                floatingAction: SettingAction(
                  label: 'Apply',
                  icon: Icons.check,
                  onPressed: () => applied++,
                  confirm: const SettingConfirmation(
                    title: 'Apply now?',
                    message: 'Sends the values.',
                  ),
                ),
                tiles: const [
                  SettingTile.description('pageText', subtitle: 'Hello'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('About this page'), findsOneWidget);
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(applied, 1);
  });

  testWidgets('narrow screens show one pane with a back button', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var opened = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SettingsActivity(
            settings: [
              SettingCategory(
                id: 'first',
                title: 'First',
                onTap: () => opened++,
                tiles: const [
                  SettingTile.description('firstText', subtitle: 'First page'),
                ],
              ),
              const SettingCategory(
                id: 'hidden',
                title: 'Hidden',
                isVisible: false,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Hidden'), findsNothing);
    await tester.tap(find.text('First'));
    await tester.pumpAndSettle();
    expect(opened, 1);
    expect(find.text('First page'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('First page'), findsNothing);
  });

  for (final (name, size) in [
    ('wide', const Size(1200, 900)),
    ('narrow', const Size(400, 800)),
  ]) {
    testWidgets(
      'a subcategory row opens its page, which goes back to the parent ($name)',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        var opened = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SettingsActivity(
                settings: [
                  SettingCategory(
                    id: 'camera',
                    title: 'Camera',
                    tiles: [
                      const SettingTile.description(
                        'cameraText',
                        subtitle: 'Camera page',
                      ),
                      SettingTile.subcategory(
                        SettingCategory(
                          id: 'cameraAdvanced',
                          title: 'Advanced',
                          icon: Icons.tune,
                          onTap: () => opened++,
                          tiles: const [
                            SettingTile<bool>(
                              type: .toggle,
                              id: 'cameraAdvancedHdr',
                              key: 'hdr',
                              title: 'HDR',
                              defaultval: false,
                            ),
                          ],
                        ),
                        subtitle: 'Sensor timing',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        if (name == 'narrow') {
          await tester.tap(find.text('Camera'));
          await tester.pumpAndSettle();
        }
        expect(find.text('Sensor timing'), findsOneWidget);
        expect(find.byIcon(Icons.tune), findsOneWidget);
        await tester.tap(find.text('Advanced'));
        await tester.pumpAndSettle();
        expect(opened, 1);
        expect(find.text('HDR'), findsOneWidget);
        expect(find.text('Camera page'), findsNothing);
        await tester.tap(find.text('HDR'));
        await tester.pumpAndSettle();
        expect(storage.get('hdr'), isTrue);

        await tester.tap(find.byTooltip('Back to Camera'));
        await tester.pumpAndSettle();
        expect(find.text('Camera page'), findsOneWidget);
        expect(find.text('HDR'), findsNothing);
      },
    );
  }

  testWidgets('a disabled subcategory row does not open', (tester) async {
    await _pump(tester, [
      SettingTile.subcategory(
        const SettingCategory(
          id: 'pageMore',
          title: 'More',
          tiles: [
            SettingTile.description('pageMoreText', subtitle: 'More page'),
          ],
        ),
        enabled: false,
      ),
    ]);
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('More page'), findsNothing);
  });

  testWidgets('one tile type can be replaced after selecting the framework', (
    tester,
  ) async {
    SettingTileType.toggle.builder = _CheckboxToggle.new;
    addTearDown(() => SettingsUi.framework = MaterialSettingsUi());
    await _pump(tester, [
      const SettingTile<bool>(
        type: SettingTileType.toggle,
        id: 't',
        key: 't',
        title: 'T',
        defaultval: false,
      ),
      const SettingTile.heading('h', title: 'Heading'),
    ]);
    expect(find.byType(SwitchListTile), findsNothing);
    expect(
      find.text('HEADING'),
      findsOneWidget,
    ); // the other types keep the Material builders
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    expect(SettingsStorage.instance.get('t'), isTrue);
  });

  testWidgets('integer field commits whole numbers and refuses decimals', (
    tester,
  ) async {
    await _pump(tester, [
      const SettingTile<int?>(
        type: .integerField,
        id: 'n',
        key: 'n',
        title: 'Count',
        defaultval: 2,
        min: 1,
        max: 9,
      ),
    ]);
    expect(find.text('2'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '7');
    await tester.pump();
    expect(storage.get('n'), 7);
    expect(storage.get('n'), isA<int>());
    await tester.enterText(
      find.byType(TextField),
      '7.5',
    ); // the formatter drops the dot
    await tester.pump();
    expect(storage.get('n'), isNull);
    expect(find.text('Enter a value from 1 to 9'), findsOneWidget);
  });

  testWidgets(
    'text chips are added with Enter or the add button and removed with their delete button',
    (tester) async {
      await _pump(tester, [
        const SettingTile<List<String>>(
          type: .textChips,
          id: 'tags',
          key: 'tags',
          title: 'Rooms',
          defaultval: ['A101'],
        ),
      ]);
      expect(find.widgetWithText(InputChip, 'A101'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'B202');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(storage.get('tags'), ['A101', 'B202']);
      expect(find.widgetWithText(InputChip, 'B202'), findsOneWidget);
      expect(find.text('B202'), findsOneWidget); // the field was cleared

      await tester.enterText(find.byType(TextField), 'A101'); // duplicate
      await tester.tap(find.byTooltip('Add'));
      await tester.pump();
      expect(storage.get('tags'), ['A101', 'B202']);

      await tester.tap(
        find.descendant(
          of: find.widgetWithText(InputChip, 'A101'),
          matching: find.byTooltip('Remove'),
        ),
      );
      await tester.pump();
      expect(storage.get('tags'), ['B202']);
    },
  );

  testWidgets('time range commits typed times and ignores invalid ones', (
    tester,
  ) async {
    await _pump(tester, [
      const SettingTile<SettingTimeRange>(
        type: .timeRange,
        id: 'hours',
        key: 'hours',
        title: 'Hours',
        defaultval: SettingTimeRange(8 * 60, 17 * 60),
      ),
    ]);
    expect(find.text('08:00'), findsOneWidget);
    expect(find.text('17:00'), findsOneWidget);
    final start = find.widgetWithText(TextField, 'Start');
    await tester.enterText(start, '930');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(storage.get('hours'), const SettingTimeRange(9 * 60 + 30, 17 * 60));
    expect(find.text('09:30'), findsOneWidget); // shown as HH:MM

    await tester.enterText(find.widgetWithText(TextField, 'End'), '25:00');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(
      storage.get('hours'),
      const SettingTimeRange(9 * 60 + 30, 17 * 60),
    ); // not committed
  });

  testWidgets('time range picker sets a time', (tester) async {
    await _pump(tester, [
      const SettingTile<SettingTimeRange>(
        type: .timeRange,
        id: 'hours',
        key: 'hours',
        title: 'Hours',
        defaultval: SettingTimeRange(8 * 60, 17 * 60),
      ),
    ]);
    await tester.tap(find.byTooltip('Pick a time').first);
    await tester.pumpAndSettle();
    expect(find.byType(TimePickerDialog), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byType(TimePickerDialog), findsNothing);
    expect(storage.get('hours'), isNull); // same time picked: nothing changed
  });

  testWidgets('choiceBuilder draws each drop-down item as any widget', (
    tester,
  ) async {
    await _pump(tester, [
      SettingTile<String>(
        type: .dropdown,
        id: 'subject',
        key: 'subject',
        title: 'Subject',
        defaultval: 'math',
        choices: const {'any': 'Any', 'math': 'MATH101', 'phys': 'PHYS101'},
        choiceBuilder: (context, value, label) => value == 'any'
            ? Text(label)
            : Row(
                key: ValueKey('item-$value'),
                mainAxisSize: MainAxisSize.min,
                children: [const Icon(Icons.book), Text('$label (custom)')],
              ),
      ),
    ]);
    expect(find.text('MATH101 (custom)'), findsOneWidget); // the selected item
    expect(find.text('MATH101'), findsNothing);
    await tester.tap(find.text('MATH101 (custom)'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('item-phys')), findsWidgets);
    expect(find.text('Any'), findsWidgets);
    await tester.tap(find.text('PHYS101 (custom)').last);
    await tester.pumpAndSettle();
    expect(storage.get('subject'), 'phys');
  });

  testWidgets('choiceBuilder also draws radio rows, segments and chips', (
    tester,
  ) async {
    Widget custom(BuildContext context, String value, String label) =>
        Text('<$label>');
    await _pump(tester, [
      SettingTile<String?>(
        type: .radioList,
        id: 'r',
        defaultval: 'a',
        choices: const {'a': 'A'},
        choiceBuilder: custom,
      ),
      SettingTile<String>(
        type: .segmentedChoice,
        id: 's',
        defaultval: 'b',
        choices: const {'b': 'B'},
        choiceBuilder: custom,
      ),
      SettingTile<String>(
        type: .choiceChips,
        id: 'c',
        defaultval: 'c',
        choices: const {'c': 'C'},
        choiceBuilder: custom,
      ),
      SettingTile<List<String>>(
        type: .multiChoice,
        id: 'm',
        defaultval: const [],
        choices: const {'d': 'D'},
        choiceBuilder: custom,
      ),
    ]);
    for (final label in ['<A>', '<B>', '<C>', '<D>']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
  });

  testWidgets(
    'a tile reset button goes back to the default and is disabled there',
    (tester) async {
      await _pump(tester, [
        const SettingTile<bool>(
          type: .toggle,
          id: 't',
          key: 't',
          title: 'T',
          defaultval: false,
          showReset: true,
        ),
        const SettingTile<bool>(
          type: .toggle,
          id: 'u',
          key: 'u',
          title: 'U',
          defaultval: false,
        ),
      ]);
      expect(
        find.byTooltip('At default'),
        findsOneWidget,
      ); // only the tile with showReset
      await tester.tap(find.widgetWithText(SwitchListTile, 'T'));
      await tester.pump();
      expect(storage.get('t'), isTrue);
      await tester.tap(find.byTooltip('Reset to default'));
      await tester.pump();
      expect(storage.containsKey('t'), isFalse);
      expect(find.byTooltip('At default'), findsOneWidget);
    },
  );

  testWidgets('the category reset button asks, then resets the page', (
    tester,
  ) async {
    var resets = 0;
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SettingsActivity(
            settings: [
              SettingCategory(
                id: 'page',
                title: 'Filters',
                showReset: true,
                onReset: () => resets++,
                tiles: const [
                  SettingTile<int?>(
                    type: .integerField,
                    id: 'n',
                    key: 'n',
                    title: 'N',
                    defaultval: 1,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    await storage.set('n', 7);
    await tester.pump();
    await tester.tap(find.text('Reset to defaults'));
    await tester.pumpAndSettle();
    expect(find.text('Reset Filters?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(storage.get('n'), 7);
    await tester.tap(find.text('Reset to defaults'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Reset').last);
    await tester.pumpAndSettle();
    expect(storage.containsKey('n'), isFalse);
    expect(resets, 1);
    expect(find.text('1'), findsOneWidget); // the field shows the default again
  });

  testWidgets('toggle and compact slider titles use the same font size', (
    tester,
  ) async {
    await _pump(tester, [
      const SettingTile<bool>(
        type: .toggle,
        id: 't',
        title: 'Toggle title',
        defaultval: false,
      ),
      const SettingTile<int>(
        type: .integerSlider,
        id: 's',
        title: 'Slider title',
        defaultval: 3,
        max: 10,
      ),
    ]);
    double? size(String text) => tester
        .renderObject<RenderParagraph>(find.text(text))
        .text
        .style
        ?.fontSize;
    expect(size('Slider title'), isNotNull);
    expect(size('Slider title'), size('Toggle title'));
  });

  group('chart touch gestures inside a tab view', () {
    late Rect view;
    const bounds = Rect.fromLTRB(0, 0, 100, 10);

    Future<TabController> pumpTabs(WidgetTester tester) async {
      view = bounds;
      tester.view.physicalSize = const Size(600, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: DefaultTabController(
            length: 2,
            child: Scaffold(
              body: TabBarView(
                children: [
                  Center(
                    child: ZoomableChart(
                      bounds: bounds,
                      height: 300,
                      pointerHints: false,
                      chart: (visible) {
                        view = visible;
                        return const ColoredBox(
                          color: Colors.white,
                          child: SizedBox.expand(key: Key('plot')),
                        );
                      },
                    ),
                  ),
                  const Text('Second tab'),
                ],
              ),
            ),
          ),
        ),
      );
      return DefaultTabController.of(
        tester.element(find.byKey(const Key('plot'))),
      );
    }

    testWidgets(
      'a horizontal two-finger pinch zooms x and does not change tabs',
      (tester) async {
        final tabs = await pumpTabs(tester);
        final center = tester.getCenter(find.byKey(const Key('plot')));
        final a = await tester.startGesture(
          center - const Offset(40, 0),
          kind: PointerDeviceKind.touch,
          pointer: 1,
        );
        final b = await tester.startGesture(
          center + const Offset(40, 0),
          kind: PointerDeviceKind.touch,
          pointer: 2,
        );
        for (var i = 0; i < 6; i++) {
          await a.moveBy(const Offset(-15, 0));
          await b.moveBy(const Offset(15, 0));
          await tester.pump();
        }
        await a.up();
        await b.up();
        await tester.pumpAndSettle();
        expect(tabs.index, 0);
        expect(view.width, lessThan(bounds.width * 0.8)); // x zoomed in
        expect(view.height, closeTo(bounds.height, 0.01)); // y unchanged
      },
    );

    testWidgets('a one-finger swipe still changes tabs', (tester) async {
      final tabs = await pumpTabs(tester);
      await tester.fling(
        find.byKey(const Key('plot')),
        const Offset(-400, 0),
        1500,
      );
      await tester.pumpAndSettle();
      expect(tabs.index, 1);
      expect(view, bounds);
    });
  });
}

/// A replacement toggle, as an app would write one.
class _CheckboxToggle extends StatelessWidget with SettingTileWidget<bool> {
  const _CheckboxToggle({
    required this.tile,
    required this.value,
    required this.enabled,
    this.onChanged,
    this.onChanging,
  });

  @override
  final SettingTile tile;
  @override
  final bool value;
  @override
  final bool enabled;
  @override
  final ValueChanged<bool>? onChanged;
  @override
  final ValueChanged<bool>? onChanging;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    return CheckboxListTile(
      title: Text(tile.title),
      value: value,
      onChanged: onChanged == null ? null : (v) => onChanged(v ?? false),
    );
  }
}
