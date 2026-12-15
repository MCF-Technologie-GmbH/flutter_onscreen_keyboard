import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_onscreen_keyboard/flutter_onscreen_keyboard.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final turns in [0, 1, 2, 3]) {
    for (final scale in [1.0, 0.75]) {
      testWidgets(
        'popups use overlay coordinates: rotation $turns scale $scale',
        (tester) async {
          tester.view.physicalSize = const Size(1080, 1080);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final controller = TextEditingController();
          addTearDown(controller.dispose);
          await tester.pumpWidget(
            MaterialApp(
              home: Padding(
                padding: const EdgeInsets.fromLTRB(40, 60, 100, 80),
                child: RotatedBox(
                  quarterTurns: turns,
                  child: Transform.scale(
                    scale: scale,
                    child: OnscreenKeyboard(
                      presentation: OnscreenKeyboardPresentation.overlay,
                      feedback: const OnscreenKeyboardFeedback(
                        enableHaptics: false,
                      ),
                      child: Scaffold(
                        body: OnscreenKeyboardTextField(controller: controller),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.tap(find.byType(OnscreenKeyboardTextField));
          await tester.pumpAndSettle();
          final key = find.byWidgetPredicate(
            (widget) => widget is Semantics && widget.properties.label == 'g',
          );
          final overlay =
              Overlay.of(tester.element(key)).context.findRenderObject()!
                  as RenderBox;
          Rect inOverlay(Finder finder) {
            final box = tester.renderObject<RenderBox>(finder);
            return MatrixUtils.transformRect(
              box.getTransformTo(overlay),
              Offset.zero & box.size,
            );
          }

          final keyRect = inOverlay(key);
          final press = await tester.startGesture(tester.getCenter(key));
          await tester.pump();
          final preview = find.byWidgetPredicate(
            (widget) => widget is Material && widget.elevation == 5,
          );
          final previewRect = inOverlay(preview);
          expect(previewRect.center.dx, closeTo(keyRect.center.dx, 1));
          expect(previewRect.bottom, closeTo(keyRect.top - 5, 1));
          await press.up();
          await tester.pump();
          expect(controller.text, 'g');
          expect(preview, findsNothing);

          final accentKey = find.byWidgetPredicate(
            (widget) => widget is Semantics && widget.properties.label == 'a',
          );
          final accentRect = inOverlay(accentKey);
          final hold = await tester.startGesture(tester.getCenter(accentKey));
          await tester.pump(const Duration(milliseconds: 460));
          final alternates = find.byWidgetPredicate(
            (widget) => widget is Material && widget.elevation == 6,
          );
          final alternatesRect = inOverlay(alternates);
          expect(alternatesRect.bottom, closeTo(accentRect.top - 8, 1));
          expect(alternatesRect.left, greaterThanOrEqualTo(4));
          expect(
            alternatesRect.right,
            lessThanOrEqualTo(overlay.size.width - 4),
          );
          await hold.moveTo(tester.getCenter(find.text('á')));
          await tester.pump();
          await hold.up();
          await tester.pump();
          expect(controller.text, 'gá');
          expect(alternates, findsNothing);
        },
      );
    }
  }

  testWidgets('docked presentation retains the app-level overlay', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => OnscreenKeyboard(
          presentation: OnscreenKeyboardPresentation.docked,
          child: Tooltip(message: 'Global action', child: child),
        ),
        home: const Scaffold(body: Text('App')),
      ),
    );

    expect(find.byTooltip('Global action'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('docked keyboard reserves an animated bottom inset', (
    tester,
  ) async {
    final childKey = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: OnscreenKeyboard(
          presentation: OnscreenKeyboardPresentation.docked,
          child: SizedBox.expand(
            key: childKey,
            child: const Scaffold(body: OnscreenKeyboardTextField()),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(OnscreenKeyboardTextField));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 180));

    final child = tester.getRect(find.byKey(childKey));
    final keyboard = tester.getRect(find.byType(RawOnscreenKeyboard));
    expect(child.bottom, lessThanOrEqualTo(keyboard.top));
    expect(find.byType(RawOnscreenKeyboard), findsOneWidget);
  });

  testWidgets('overlay phone keyboard covers content without resizing it', (
    tester,
  ) async {
    final childKey = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: OnscreenKeyboard(
          presentation: OnscreenKeyboardPresentation.overlay,
          child: SizedBox.expand(
            key: childKey,
            child: const Scaffold(body: OnscreenKeyboardTextField()),
          ),
        ),
      ),
    );
    final before = tester.getRect(find.byKey(childKey));

    await tester.tap(find.byType(OnscreenKeyboardTextField));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 180));

    final after = tester.getRect(find.byKey(childKey));
    final keyboard = tester.getRect(find.byType(RawOnscreenKeyboard));
    expect(after, before);
    expect(keyboard.bottom, lessThanOrEqualTo(after.bottom));
    expect(keyboard.bottom, greaterThan(after.bottom - 24));
    expect(keyboard.top, lessThan(after.bottom));
    expect(after.bottom, greaterThan(keyboard.top));
  });

  testWidgets('overlay keyboard scrolls a covered field above its panel', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: OnscreenKeyboard(
          presentation: OnscreenKeyboardPresentation.overlay,
          child: Scaffold(
            body: ListView(
              children: [
                const SizedBox(height: 400),
                OnscreenKeyboardTextField(focusNode: focusNode),
                const SizedBox(height: 700),
              ],
            ),
          ),
        ),
      ),
    );

    focusNode.requestFocus();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 190));
    // The field is checked one frame after the keyboard stands still.
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 180));

    final field = tester.getRect(find.byType(OnscreenKeyboardTextField));
    final keyboard = tester.getRect(find.byType(RawOnscreenKeyboard));
    final scrollable = tester.getRect(find.byType(ListView));
    expect(field.bottom, lessThanOrEqualTo(keyboard.top - 11));
    expect(scrollable.bottom, greaterThan(keyboard.top));
  });

  testWidgets(
    'overlay keyboard never scrolls a field past the top of its own list',
    (tester) async {
      // A short list at the bottom of the page whose first entry is the
      // field (the Test Editor's settings under their tabs): scrolling the
      // field above the keyboard would push it out of its list, under what
      // stands above the list (tapx-main-frontend nightly 2026-12-10).
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(420, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      const listKey = ValueKey('short-list');
      await tester.pumpWidget(
        MaterialApp(
          home: OnscreenKeyboard(
            presentation: OnscreenKeyboardPresentation.overlay,
            child: Scaffold(
              body: Column(
                children: [
                  const Expanded(child: SizedBox.expand()),
                  SizedBox(
                    height: 120,
                    child: SingleChildScrollView(
                      key: listKey,
                      child: Column(
                        children: [
                          OnscreenKeyboardTextField(focusNode: focusNode),
                          const SizedBox(height: 700),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      focusNode.requestFocus();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 190));
      await tester.pump();
      await tester.pump();
      await tester.pumpAndSettle();

      final field = tester.getRect(find.byType(OnscreenKeyboardTextField));
      final list = tester.getRect(find.byKey(listKey));
      final keyboard = tester.getRect(find.byType(RawOnscreenKeyboard));
      expect(
        field.top,
        greaterThanOrEqualTo(list.top),
        reason: 'the field $field must stay inside its list $list',
      );
      expect(
        field.bottom <= keyboard.top || field.top >= keyboard.bottom,
        isTrue,
        reason: 'the keyboard $keyboard must not cover the field $field',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'overlay keyboard jumps a covered field above its panel with reduced '
    'motion (tapx-main-frontend#4223)',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(420, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: OnscreenKeyboard(
            presentation: OnscreenKeyboardPresentation.overlay,
            child: Scaffold(
              body: ListView(
                children: [
                  const SizedBox(height: 400),
                  OnscreenKeyboardTextField(focusNode: focusNode),
                  const SizedBox(height: 700),
                ],
              ),
            ),
          ),
        ),
      );

      focusNode.requestFocus();
      // Reduced motion: no slide-in and no scroll animation, so a few frames
      // run the zero-length timer, the frame after the keyboard stands
      // still and the post-frame scroll.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 1));

      expect(tester.takeException(), isNull);
      final field = tester.getRect(find.byType(OnscreenKeyboardTextField));
      final keyboard = tester.getRect(find.byType(RawOnscreenKeyboard));
      expect(field.bottom, lessThanOrEqualTo(keyboard.top - 11));
    },
  );

  group('overlay keyboard and a field fixed near the bottom (#3339)', () {
    // A 1920x1080 landscape screen with a search field in a bar fixed to the
    // bottom of the page, like the HMI's log search under the Test Editor:
    // nothing can scroll it above the keyboard.
    Future<({FocusNode fixed, FocusNode top})> pumpFixedField(
      WidgetTester tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1920, 1080);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final fixed = FocusNode();
      final top = FocusNode();
      addTearDown(fixed.dispose);
      addTearDown(top.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: OnscreenKeyboard(
            presentation: OnscreenKeyboardPresentation.overlay,
            overlayDragEnabled: true,
            suggestionBarHeight: 56,
            child: Scaffold(
              body: Column(
                children: [
                  OnscreenKeyboardTextField(
                    key: const ValueKey('top-field'),
                    focusNode: top,
                  ),
                  const Expanded(child: SizedBox.expand()),
                  OnscreenKeyboardTextField(
                    key: const ValueKey('fixed-field'),
                    focusNode: fixed,
                  ),
                  const SizedBox(height: 330),
                ],
              ),
            ),
          ),
        ),
      );
      return (fixed: fixed, top: top);
    }

    Rect fixedField(WidgetTester tester) =>
        tester.getRect(find.byKey(const ValueKey('fixed-field')));
    Rect keyboard(WidgetTester tester) =>
        tester.getRect(find.byType(RawOnscreenKeyboard));

    testWidgets('the keyboard moves off the focused fixed field', (
      tester,
    ) async {
      await pumpFixedField(tester);
      final fieldBefore = fixedField(tester);

      await tester.tap(find.byKey(const ValueKey('fixed-field')));
      await tester.pumpAndSettle();

      final field = fixedField(tester);
      final panel = keyboard(tester);
      expect(field, fieldBefore, reason: 'the page is not resized or moved');
      expect(
        panel.bottom,
        lessThanOrEqualTo(field.top - 11),
        reason: 'the keyboard sits above the field, not over it',
      );
      expect(panel.top, greaterThanOrEqualTo(0));
      expect(
        tester
            .hitTestOnBinding(field.center)
            .path
            .any(
              (entry) =>
                  entry.target ==
                  tester.renderObject(find.byType(RawOnscreenKeyboard)),
            ),
        isFalse,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('the operator position comes back for an uncovered field', (
      tester,
    ) async {
      final nodes = await pumpFixedField(tester);
      await tester.tap(find.byKey(const ValueKey('top-field')));
      await tester.pumpAndSettle();
      final restingTop = keyboard(tester).top;
      expect(
        restingTop,
        lessThan(fixedField(tester).bottom),
        reason: 'where the operator keeps it, the keyboard covers the field',
      );

      nodes.fixed.requestFocus();
      await tester.pumpAndSettle();
      expect(
        keyboard(tester).bottom,
        lessThanOrEqualTo(fixedField(tester).top),
      );

      nodes.top.requestFocus();
      await tester.pumpAndSettle();
      expect(keyboard(tester).top, closeTo(restingTop, .1));

      nodes.fixed.requestFocus();
      await tester.pumpAndSettle();
      final keyboardState = OnscreenKeyboard.of(
        tester.element(find.byKey(const ValueKey('fixed-field'))),
      )..hide();
      await tester.pumpAndSettle();
      keyboardState.open();
      await tester.pump();
      expect(
        keyboard(tester).bottom,
        greaterThan(fixedField(tester).top),
        reason: 'reopening starts from the operator position, then clears',
      );
      await tester.pumpAndSettle();
      expect(
        keyboard(tester).bottom,
        lessThanOrEqualTo(fixedField(tester).top),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('dragging keeps the place the operator dragged to', (
      tester,
    ) async {
      await pumpFixedField(tester);
      await tester.tap(find.byKey(const ValueKey('fixed-field')));
      await tester.pumpAndSettle();
      final handle = find.byKey(
        const ValueKey('onscreen_keyboard_overlay_drag_handle'),
      );
      final clearedTop = keyboard(tester).top;

      await tester.drag(handle, const Offset(0, -40));
      await tester.pumpAndSettle();

      expect(keyboard(tester).top, lessThan(clearedTop - 20));
      expect(keyboard(tester).top, greaterThan(clearedTop - 60));
      expect(tester.takeException(), isNull);
    });
  });

  // Nightly 2026-12-10 (tapx-main-frontend): the HMI's AI assistant keeps its
  // question field above the keyboard itself, by making room for the area
  // the keyboard covers. On a slow HMI the first frame after the tap took
  // longer than the keyboard's opening animation; the keyboard then checked
  // the field before it had even moved in, found it covered and jumped above
  // it. The panel made room for the jumped keyboard too and pushed its
  // question field out of reach.
  group('a field whose page makes room for the overlay keyboard', () {
    Future<void> pumpRoomMakingPage(
      WidgetTester tester, {
      required bool late,
    }) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1080, 1920);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: OnscreenKeyboard(
            presentation: OnscreenKeyboardPresentation.overlay,
            overlayDragEnabled: true,
            suggestionBarHeight: 56,
            child: _RoomForKeyboard(
              late: late,
              builder: (context, covered) {
                return Scaffold(
                  body: Padding(
                    // The page reserves what the keyboard covers, so its
                    // field fixed at the bottom moves above the keyboard.
                    padding: EdgeInsets.only(
                      bottom: covered.isEmpty ? 0 : 1920 - covered.top,
                    ),
                    child: const Column(
                      children: [
                        Expanded(child: SizedBox.expand()),
                        OnscreenKeyboardTextField(
                          key: ValueKey('room-field'),
                        ),
                        SizedBox(height: 40),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );
    }

    Rect field(WidgetTester tester) =>
        tester.getRect(find.byKey(const ValueKey('room-field')));
    Rect keyboard(WidgetTester tester) =>
        tester.getRect(find.byType(RawOnscreenKeyboard));

    for (final late in const [false, true]) {
      for (final firstFrame in const [16, 120, 200, 400]) {
        testWidgets('the keyboard stays at its place when the first frame '
            'after the tap takes $firstFrame ms (page makes room '
            '${late ? 'one frame late' : 'in the same frame'})', (
          tester,
        ) async {
          await pumpRoomMakingPage(tester, late: late);
          await tester.tap(find.byKey(const ValueKey('room-field')));
          await tester.pump(Duration(milliseconds: firstFrame));
          for (var i = 0; i < 40; i++) {
            await tester.pump(const Duration(milliseconds: 16));
          }
          await tester.pumpAndSettle();

          expect(
            keyboard(tester).bottom,
            closeTo(1920, 12),
            reason:
                'the keyboard stays at the bottom, where the operator '
                'keeps it',
          );
          expect(
            field(tester).bottom,
            lessThanOrEqualTo(keyboard(tester).top),
            reason: 'the page moved its field above the keyboard',
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  testWidgets('overlay transition retargets without resizing the application', (
    tester,
  ) async {
    final childKey = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: OnscreenKeyboard(
          presentation: OnscreenKeyboardPresentation.overlay,
          child: SizedBox.expand(
            key: childKey,
            child: const Scaffold(body: OnscreenKeyboardTextField()),
          ),
        ),
      ),
    );
    final initialSize = tester.getSize(find.byKey(childKey));
    final keyboard = OnscreenKeyboard.of(
      tester.element(find.byType(OnscreenKeyboardTextField)),
    );

    await tester.tap(find.byType(OnscreenKeyboardTextField));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final openingTop = tester.getTopLeft(find.byType(RawOnscreenKeyboard)).dy;

    keyboard.hide();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    final closingTop = tester.getTopLeft(find.byType(RawOnscreenKeyboard)).dy;
    expect(closingTop, greaterThan(openingTop));

    keyboard.open();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    final reopenedTop = tester.getTopLeft(find.byType(RawOnscreenKeyboard)).dy;
    expect(reopenedTop, lessThan(closingTop));

    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(childKey)), initialSize);
    expect(keyboard.isVisible, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('overlay handle moves vertically without resizing application', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 700);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final childKey = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: OnscreenKeyboard(
          presentation: OnscreenKeyboardPresentation.overlay,
          overlayDragEnabled: true,
          suggestionBarHeight: 56,
          child: SizedBox.expand(
            key: childKey,
            child: const Scaffold(body: OnscreenKeyboardTextField()),
          ),
        ),
      ),
    );
    final childBefore = tester.getRect(find.byKey(childKey));

    await tester.tap(find.byType(OnscreenKeyboardTextField));
    await tester.pumpAndSettle();

    final handle = find.byKey(
      const ValueKey('onscreen_keyboard_overlay_drag_handle'),
    );
    expect(handle.hitTestable(), findsOneWidget);
    expect(find.bySemanticsLabel('Move keyboard'), findsOneWidget);
    expect(
      tester.getCenter(handle).dy,
      closeTo(tester.getCenter(find.byIcon(Icons.keyboard_hide_rounded)).dy, 1),
    );
    expect(tester.getSize(handle).height, 56);
    expect(
      tester.getCenter(handle).dx,
      closeTo(tester.getCenter(find.byType(RawOnscreenKeyboard)).dx, 1),
    );
    final handleTopBefore = tester.getTopLeft(handle).dy;
    final keyboardTopBefore = tester.getTopLeft(
      find.byType(RawOnscreenKeyboard),
    );

    await tester.drag(handle, const Offset(0, -100));
    await tester.pump();
    final keyboardTopAfterUp = tester.getTopLeft(
      find.byType(RawOnscreenKeyboard),
    );
    expect(keyboardTopAfterUp.dy, lessThan(keyboardTopBefore.dy - 60));

    await tester.drag(handle, const Offset(0, 55));
    await tester.pump();
    final keyboardTopAfterDown = tester.getTopLeft(
      find.byType(RawOnscreenKeyboard),
    );
    expect(keyboardTopAfterDown.dy, greaterThan(keyboardTopAfterUp.dy + 25));
    expect(tester.getRect(find.byKey(childKey)), childBefore);

    final hideKeyboard = OnscreenKeyboard.of(
      tester.element(find.byType(OnscreenKeyboardTextField)),
    ).hide;
    final openKeyboard = OnscreenKeyboard.of(
      tester.element(find.byType(OnscreenKeyboardTextField)),
    ).open;
    hideKeyboard();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(handle).dy, greaterThanOrEqualTo(700));
    openKeyboard();
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byType(RawOnscreenKeyboard)).dy,
      closeTo(keyboardTopAfterDown.dy, .1),
    );

    final moveKeyboardToTop = OnscreenKeyboard.of(
      tester.element(find.byType(OnscreenKeyboardTextField)),
    ).moveToTop;
    moveKeyboardToTop();
    await tester.pump();
    expect(tester.getTopLeft(handle).dy, lessThanOrEqualTo(2.1));

    OnscreenKeyboard.of(
      tester.element(find.byType(OnscreenKeyboardTextField)),
    ).moveToBottom();
    await tester.pump();
    expect(tester.getTopLeft(handle).dy, closeTo(handleTopBefore, .1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('phone suggestion bar supports a larger configured height', (
    tester,
  ) async {
    const barKey = ValueKey('large-suggestion-bar');
    await tester.pumpWidget(
      MaterialApp(
        home: OnscreenKeyboard(
          presentation: OnscreenKeyboardPresentation.overlay,
          overlayDragEnabled: true,
          suggestionBarHeight: 56,
          suggestionBarBuilder: (_, _, _, _) =>
              const ColoredBox(key: barKey, color: Colors.black),
          child: const Scaffold(body: OnscreenKeyboardTextField()),
        ),
      ),
    );

    await tester.tap(find.byType(OnscreenKeyboardTextField));
    await tester.pumpAndSettle();

    expect(tester.getSize(find.byKey(barKey)).height, 56);
    expect(
      find.byKey(const ValueKey('onscreen_keyboard_overlay_drag_handle')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('overlay dragging remains opt-in for compatibility', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: OnscreenKeyboard(
          presentation: OnscreenKeyboardPresentation.overlay,
          child: Scaffold(body: OnscreenKeyboardTextField()),
        ),
      ),
    );

    await tester.tap(find.byType(OnscreenKeyboardTextField));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('onscreen_keyboard_overlay_drag_handle')),
      findsNothing,
    );
  });

  testWidgets('docked keyboard remains valid in a short landscape viewport', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(640, 320);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = TextEditingController();
    await _pumpKeyboard(tester, controller: controller);

    expect(tester.takeException(), isNull);
    expect(find.byType(RawOnscreenKeyboard), findsOneWidget);
  });

  testWidgets('docked keyboard keeps every row inside a desktop viewport', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 720);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = TextEditingController();
    await _pumpKeyboard(tester, controller: controller);

    final keyboard = tester.getRect(find.byType(RawOnscreenKeyboard));
    final bottomRow = tester.getRect(find.text('?123'));
    expect(keyboard.height, greaterThan(250));
    expect(bottomRow.bottom, lessThanOrEqualTo(720));
    expect(bottomRow.top, greaterThan(keyboard.top));
    expect(tester.takeException(), isNull);
  });

  testWidgets('docked keyboard scrolls the focused field above its panel', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: OnscreenKeyboard(
          presentation: OnscreenKeyboardPresentation.docked,
          child: Scaffold(
            body: ListView(
              children: [
                const SizedBox(height: 400),
                OnscreenKeyboardTextField(focusNode: focusNode),
                const SizedBox(height: 700),
              ],
            ),
          ),
        ),
      ),
    );

    focusNode.requestFocus();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 190));
    // The field is checked one frame after the keyboard stands still.
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 180));

    final field = tester.getRect(find.byType(OnscreenKeyboardTextField));
    final keyboard = tester.getRect(find.byType(RawOnscreenKeyboard));
    final scrollable = tester.getRect(find.byType(ListView));
    final fieldMedia = MediaQuery.of(
      tester.element(find.byType(OnscreenKeyboardTextField)),
    );
    expect(
      field.bottom,
      lessThanOrEqualTo(keyboard.top),
      reason:
          'field=$field keyboard=$keyboard scrollable=$scrollable '
          'inset=${fieldMedia.viewInsets.bottom}',
    );
  });

  testWidgets('programmatic focus tolerates an unset selection', (
    tester,
  ) async {
    final controller = TextEditingController();
    final focusNode = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focusNode.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: OnscreenKeyboard(
          presentation: OnscreenKeyboardPresentation.docked,
          languageModel: const _StaticLanguageModel(),
          typingMode: OnscreenKeyboardTypingMode.suggestions,
          child: Scaffold(
            body: OnscreenKeyboardTextField(
              controller: controller,
              focusNode: focusNode,
            ),
          ),
        ),
      ),
    );

    expect(controller.selection.start, -1);
    focusNode.requestFocus();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 180));

    expect(tester.takeException(), isNull);
    expect(find.text('hello'), findsOneWidget);
  });

  testWidgets('reduced motion applies the dock inset without translation', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: const OnscreenKeyboard(
              presentation: OnscreenKeyboardPresentation.docked,
              child: Scaffold(body: OnscreenKeyboardTextField()),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(OnscreenKeyboardTextField));
    await tester.pump();

    final animation = tester.widget<TweenAnimationBuilder<double>>(
      find.byWidgetPredicate(
        (widget) => widget is TweenAnimationBuilder<double>,
      ),
    );
    expect(animation.duration, Duration.zero);
    expect(animation.tween.end, greaterThan(200));
  });

  testWidgets('reduced motion shows the overlay without resizing content', (
    tester,
  ) async {
    final childKey = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: OnscreenKeyboard(
              presentation: OnscreenKeyboardPresentation.overlay,
              child: SizedBox.expand(
                key: childKey,
                child: const Scaffold(body: OnscreenKeyboardTextField()),
              ),
            ),
          ),
        ),
      ),
    );
    final before = tester.getRect(find.byKey(childKey));

    await tester.tap(find.byType(OnscreenKeyboardTextField));
    await tester.pump();

    final animation = tester.widget<TweenAnimationBuilder<double>>(
      find.byWidgetPredicate(
        (widget) => widget is TweenAnimationBuilder<double>,
      ),
    );
    expect(animation.duration, Duration.zero);
    expect(animation.tween.end, 1);
    expect(tester.getRect(find.byKey(childKey)), before);
    final keyboardBottom = tester
        .getBottomRight(find.byType(RawOnscreenKeyboard))
        .dy;
    expect(keyboardBottom, lessThanOrEqualTo(before.bottom));
    expect(keyboardBottom, greaterThan(before.bottom - 24));
  });

  testWidgets('docked transition retargets cleanly when interrupted', (
    tester,
  ) async {
    final controller = TextEditingController();
    final childKey = GlobalKey();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: OnscreenKeyboard(
          presentation: OnscreenKeyboardPresentation.docked,
          child: SizedBox.expand(
            key: childKey,
            child: Scaffold(
              body: OnscreenKeyboardTextField(controller: controller),
            ),
          ),
        ),
      ),
    );
    final keyboard = OnscreenKeyboard.of(
      tester.element(find.byType(OnscreenKeyboardTextField)),
    );

    await tester.tap(find.byType(OnscreenKeyboardTextField));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final openingHeight = tester.getSize(find.byKey(childKey)).height;

    keyboard.hide();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    final closingHeight = tester.getSize(find.byKey(childKey)).height;
    expect(closingHeight, greaterThan(openingHeight));

    keyboard.open();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    final reopenedHeight = tester.getSize(find.byKey(childKey)).height;
    expect(reopenedHeight, lessThan(closingHeight));

    await tester.pumpAndSettle();
    expect(keyboard.isVisible, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('runtime configuration updates locale and typing mode', (
    tester,
  ) async {
    var locale = const Locale('en');
    var typingMode = OnscreenKeyboardTypingMode.suggestions;
    late StateSetter update;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            update = setState;
            return OnscreenKeyboard(
              presentation: OnscreenKeyboardPresentation.docked,
              locale: locale,
              typingMode: typingMode,
              child: const Scaffold(body: OnscreenKeyboardTextField()),
            );
          },
        ),
      ),
    );
    final controller = OnscreenKeyboard.of(
      tester.element(find.byType(OnscreenKeyboardTextField)),
    );

    update(() {
      locale = const Locale('de');
      typingMode = OnscreenKeyboardTypingMode.autocorrect;
    });
    await tester.pump();

    expect(controller.locale, const Locale('de'));
    expect(controller.typingMode, OnscreenKeyboardTypingMode.autocorrect);
    expect(controller.layout, isA<PhoneKeyboardLayout>());
  });

  testWidgets(
    'runtime disable closes the keyboard and blocks controller open',
    (tester) async {
      var enabled = true;
      late StateSetter update;
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return OnscreenKeyboard(
                enabled: enabled,
                presentation: OnscreenKeyboardPresentation.docked,
                child: const Scaffold(body: OnscreenKeyboardTextField()),
              );
            },
          ),
        ),
      );
      final controller = OnscreenKeyboard.of(
        tester.element(find.byType(OnscreenKeyboardTextField)),
      );

      await tester.tap(find.byType(OnscreenKeyboardTextField));
      await tester.pump();
      expect(controller.isVisible, isTrue);

      update(() => enabled = false);
      await tester.pump();
      expect(controller.isVisible, isFalse);

      controller.open();
      await tester.pump();
      expect(controller.isVisible, isFalse);
    },
  );

  testWidgets('shift is one-shot and double tap enables caps lock', (
    tester,
  ) async {
    final controller = TextEditingController();
    await _pumpKeyboard(tester, controller: controller);
    Finder semantics(String label) => find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.label == label,
    );

    expect(semantics('Shift off'), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_capslock_rounded), findsNothing);

    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pump();
    expect(semantics('Shift on'), findsOneWidget);
    await tester.tap(find.text('Q'));
    await tester.pump();
    expect(semantics('Shift off'), findsOneWidget);
    await tester.tap(find.text('w'));
    expect(controller.text, 'Qw');

    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pump();
    expect(semantics('Caps Lock on'), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_capslock_rounded), findsOneWidget);
    await tester.tap(find.text('E'));
    await tester.tap(find.text('R'));
    expect(controller.text, 'QwER');

    await tester.tap(find.byIcon(Icons.keyboard_capslock_rounded));
    await tester.pump();
    expect(semantics('Shift off'), findsOneWidget);
    await tester.tap(find.text('t'));
    expect(controller.text, 'QwERt');
  });

  testWidgets('two shift taps up to a second apart engage caps lock', (
    tester,
  ) async {
    final controller = TextEditingController();
    await _pumpKeyboard(tester, controller: controller);
    Finder semantics(String label) => find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.label == label,
    );

    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pump();
    expect(semantics('Caps Lock on'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('onscreen-keyboard-caps-lock-bar')),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(Icons.keyboard_capslock_rounded));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pump();
    expect(semantics('Shift off'), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_capslock_rounded), findsNothing);
  });

  testWidgets('disarming and quickly re-arming shift never locks caps', (
    tester,
  ) async {
    final controller = TextEditingController();
    await _pumpKeyboard(tester, controller: controller);
    Finder semantics(String label) => find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.label == label,
    );

    // Arm, change your mind after a while, arm again quickly.
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pump();
    expect(semantics('Shift on'), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_capslock_rounded), findsNothing);

    // Only an arming tap followed by a second tap locks.
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pump(const Duration(milliseconds: 200));
    expect(semantics('Shift off'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pump();
    expect(semantics('Caps Lock on'), findsOneWidget);
  });

  testWidgets('holding shift types capitals until it is released', (
    tester,
  ) async {
    final controller = TextEditingController();
    await _pumpKeyboard(tester, controller: controller);
    Finder semantics(String label) => find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.label == label,
    );

    final shift = await tester.startGesture(
      tester.getCenter(find.byIcon(Icons.arrow_upward_rounded)),
    );
    await tester.pump();
    expect(semantics('Shift on'), findsOneWidget);
    await tester.tap(find.text('Q'));
    await tester.pump();
    await tester.tap(find.text('W'));
    await tester.pump();
    expect(controller.text, 'QW');
    expect(semantics('Shift on'), findsOneWidget);

    await shift.up();
    await tester.pump();
    expect(semantics('Shift off'), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_capslock_rounded), findsNothing);
    await tester.tap(find.text('e'));
    expect(controller.text, 'QWe');
  });

  testWidgets('typing mode off never arms shift automatically', (tester) async {
    final controller = TextEditingController();
    await _pumpKeyboard(tester, controller: controller);
    Finder semantics(String label) => find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.label == label,
    );

    expect(semantics('Shift off'), findsOneWidget);
    await tester.tap(find.text('q'));
    expect(controller.text, 'q');
  });

  testWidgets('an active typing mode shifts at field and sentence starts', (
    tester,
  ) async {
    final controller = TextEditingController();
    await _pumpKeyboard(
      tester,
      controller: controller,
      typingMode: OnscreenKeyboardTypingMode.suggestions,
    );
    Finder semantics(String label) => find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.label == label,
    );

    expect(semantics('Shift on'), findsOneWidget);
    await tester.tap(find.text('Q'));
    await tester.pump();
    expect(semantics('Shift off'), findsOneWidget);
    await tester.tap(find.text('w'));
    await tester.tap(find.text('.'));
    await tester.pump();
    expect(semantics('Shift off'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.space_bar_rounded));
    await tester.pump();
    expect(semantics('Shift on'), findsOneWidget);
    await tester.tap(find.text('E'));
    await tester.pump();
    expect(controller.text, 'Qw. E');

    // A manual tap disarms the automatic shift; typing keeps it off.
    await tester.tap(find.byIcon(Icons.backspace_outlined));
    await tester.pump();
    expect(semantics('Shift on'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pump();
    expect(semantics('Shift off'), findsOneWidget);
    await tester.tap(find.text('r'));
    expect(controller.text, 'Qw. r');
  });

  testWidgets('accent alternates are drawn larger than the key label', (
    tester,
  ) async {
    final controller = TextEditingController();
    await _pumpKeyboard(tester, controller: controller);
    final gesture = await tester.startGesture(tester.getCenter(find.text('a')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 451));

    final alternate = tester.widget<Text>(find.text('á'));
    final alternateStyle = DefaultTextStyle.of(
      tester.element(find.text('á')),
    ).style.merge(alternate.style);
    final key = tester.widget<Text>(
      find.descendant(
        of: find.byType(RawOnscreenKeyboard),
        matching: find.text('a'),
      ),
    );
    final keyStyle = DefaultTextStyle.of(
      tester.element(
        find.descendant(
          of: find.byType(RawOnscreenKeyboard),
          matching: find.text('a'),
        ),
      ),
    ).style.merge(key.style);
    expect(alternateStyle.fontSize, greaterThan(keyStyle.fontSize ?? 0));
    expect(alternateStyle.fontSize, greaterThanOrEqualTo(28));
    await gesture.up();
    await tester.pump();
  });

  testWidgets('multiline field shows Return and inserts a newline', (
    tester,
  ) async {
    final controller = TextEditingController();
    await _pumpKeyboard(
      tester,
      controller: controller,
      keyboardType: TextInputType.multiline,
      textInputAction: TextInputAction.newline,
      minLines: 2,
      maxLines: 3,
    );

    expect(find.byIcon(Icons.keyboard_return_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.keyboard_return_rounded));
    expect(controller.text, '\n');
  });

  testWidgets('repeat backspace accelerates and cancels on release', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'abcdefghij')
      ..selection = const TextSelection.collapsed(offset: 10);
    await _pumpKeyboard(tester, controller: controller);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byIcon(Icons.backspace_outlined)),
    );
    await tester.pump(const Duration(milliseconds: 650));
    await gesture.up();
    final afterRelease = controller.text;
    await tester.pump(const Duration(milliseconds: 300));

    expect(afterRelease.length, lessThan(9));
    expect(controller.text, afterRelease);
  });

  testWidgets('long press defaults to the base key and supports sliding', (
    tester,
  ) async {
    final controller = TextEditingController();
    await _pumpKeyboard(tester, controller: controller);
    var gesture = await tester.startGesture(tester.getCenter(find.text('a')));
    // Render the pressed state before the hold threshold, as a real device
    // does on the frame immediately following pointer down.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 451));

    expect(find.text('á'), findsOneWidget);
    await gesture.up();
    await tester.pump();
    expect(controller.text, 'a');

    final keyboardA = find.descendant(
      of: find.byType(RawOnscreenKeyboard),
      matching: find.text('a'),
    );
    gesture = await tester.startGesture(tester.getCenter(keyboardA));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 451));
    await gesture.moveTo(tester.getCenter(find.text('á')));
    await gesture.up();
    await tester.pump();
    expect(controller.text, 'aá');
  });

  testWidgets('key previews are removed after every completed press', (
    tester,
  ) async {
    final controller = TextEditingController();
    await _pumpKeyboard(tester, controller: controller);
    final preview = find.byWidgetPredicate(
      (widget) => widget is Material && widget.elevation == 5,
    );

    for (final letter in ['t', 'u', 'f', 'g', 'h']) {
      final gesture = await tester.startGesture(
        tester.getCenter(find.text(letter)),
      );
      await tester.pump();
      expect(preview, findsOneWidget);
      await gesture.up();
      await tester.pump();
      expect(preview, findsNothing);
    }
  });

  testWidgets('rapid taps cannot mount stale key previews', (tester) async {
    final controller = TextEditingController();
    await _pumpKeyboard(tester, controller: controller);
    final preview = find.byWidgetPredicate(
      (widget) => widget is Material && widget.elevation == 5,
    );

    for (final letter in ['t', 'u', 'f', 'g', 'h']) {
      await tester.tap(find.text(letter));
    }
    await tester.pump();

    expect(controller.text, 'tufgh');
    expect(preview, findsNothing);
  });

  testWidgets('swipe wins over tap and inserts the decoded candidate', (
    tester,
  ) async {
    final controller = TextEditingController();
    final languageModel = _TrackingLanguageModel();
    await _pumpKeyboard(
      tester,
      controller: controller,
      languageModel: languageModel,
      typingMode: OnscreenKeyboardTypingMode.suggestions,
    );
    final gesture = await tester.startGesture(tester.getCenter(find.text('H')));
    await gesture.moveTo(tester.getCenter(find.text('E')));
    await gesture.moveTo(tester.getCenter(find.text('L')));
    await gesture.moveTo(tester.getCenter(find.text('O')));
    await tester.pump(const Duration(milliseconds: 33));

    expect(languageModel.decodeCount, 1);
    expect(controller.text, isEmpty);

    await gesture.up();
    await tester.pump();

    // The field start armed the automatic shift: the swiped word is
    // capitalised exactly as a typed first letter would be.
    expect(controller.text, 'Hello ');
    expect(languageModel.lastTrace, ['h', 'e', 'l', 'o']);
    expect(languageModel.lastPoints, isNotEmpty);
    expect(languageModel.lastKeyCenters, contains('h'));
  });

  testWidgets('swipe-disabled drags produce no trace and no text', (
    tester,
  ) async {
    final controller = TextEditingController();
    final languageModel = _TrackingLanguageModel();
    await _pumpKeyboard(
      tester,
      controller: controller,
      languageModel: languageModel,
      typingMode: OnscreenKeyboardTypingMode.suggestions,
      swipeTypingEnabled: false,
    );
    final gesture = await tester.startGesture(tester.getCenter(find.text('H')));
    await gesture.moveTo(tester.getCenter(find.text('E')));
    await gesture.moveTo(tester.getCenter(find.text('L')));
    await gesture.moveTo(tester.getCenter(find.text('O')));
    await tester.pump(const Duration(milliseconds: 40));
    await gesture.up();
    await tester.pump();

    expect(languageModel.decodeCount, 0);
    expect(controller.text, isEmpty);
  });

  testWidgets('phone keys stay compact and backspace sits opposite shift', (
    tester,
  ) async {
    final controller = TextEditingController();
    await _pumpKeyboard(tester, controller: controller);

    final q = tester.widget<Text>(find.text('q'));
    expect(q.style?.fontSize, 24);
    // Backspace shares the third letter row with Shift: Shift at the left
    // end, Backspace at the right end, the letters z..m between them.
    final backspace = tester.getCenter(find.byIcon(Icons.backspace_outlined));
    final shift = tester.getCenter(find.byIcon(Icons.arrow_upward_rounded));
    final z = tester.getCenter(find.text('z'));
    final m = tester.getCenter(find.text('m'));
    expect(backspace.dy, closeTo(shift.dy, 1));
    expect(z.dy, closeTo(shift.dy, 1));
    expect(shift.dx, lessThan(z.dx));
    expect(m.dx, lessThan(backspace.dx));
    expect(tester.getCenter(find.text('p')).dy, lessThan(backspace.dy));
  });

  testWidgets(
    'number keypad places backspace, zero, and confirm left to right',
    (
      tester,
    ) async {
      final controller = TextEditingController();
      await _pumpKeyboard(
        tester,
        controller: controller,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.done,
      );

      final backspace = tester.getCenter(find.byIcon(Icons.backspace_outlined));
      final zero = tester.getCenter(find.text('0'));
      final confirm = tester.getCenter(find.byIcon(Icons.done_rounded));

      expect(backspace.dx, lessThan(zero.dx));
      expect(zero.dx, lessThan(confirm.dx));
      expect(backspace.dy, closeTo(zero.dy, 1));
      expect(zero.dy, closeTo(confirm.dy, 1));
    },
  );

  testWidgets('signed decimal keypad puts editing actions on a new row', (
    tester,
  ) async {
    final controller = TextEditingController();
    await _pumpKeyboard(
      tester,
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
        signed: true,
      ),
      textInputAction: TextInputAction.done,
    );

    final minus = tester.getCenter(find.text('-'));
    final zero = tester.getCenter(find.text('0'));
    final decimal = tester.getCenter(find.text('.'));
    final backspace = tester.getCenter(find.byIcon(Icons.backspace_outlined));
    final confirm = tester.getCenter(find.byIcon(Icons.done_rounded));

    expect(minus.dy, closeTo(zero.dy, 1));
    expect(zero.dy, closeTo(decimal.dy, 1));
    expect(backspace.dy, greaterThan(decimal.dy));
    expect(backspace.dy, closeTo(confirm.dy, 1));
  });

  for (final separator in ['.', ',']) {
    testWidgets(
      'the signed decimal keypad shows and types the field separator '
      "'$separator' (#4816)",
      (tester) async {
        final controller = TextEditingController(text: '1')
          ..selection = const TextSelection.collapsed(offset: 1);
        await _pumpKeyboard(
          tester,
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
          decimalSeparator: separator,
        );

        final other = separator == '.' ? ',' : '.';
        expect(find.text(separator), findsOneWidget);
        expect(find.text(other), findsNothing);

        await tester.tap(find.text(separator));
        await tester.pump();
        await tester.tap(find.text('5'));
        await tester.pump();
        expect(controller.text, '1${separator}5');
      },
    );
  }

  for (final offersInfinity in [false, true]) {
    testWidgets(
      'long-pressing 0 on the signed decimal keypad '
      '${offersInfinity ? 'offers' : 'does not offer'} infinity',
      (tester) async {
        final controller = TextEditingController(text: '12')
          ..selection = const TextSelection.collapsed(offset: 2);
        await _pumpKeyboard(
          tester,
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
          offersInfinity: offersInfinity,
        );

        final hold = await tester.startGesture(
          tester.getCenter(find.text('0')),
        );
        await tester.pump(const Duration(milliseconds: 460));
        final choice = find.text(onscreenKeyboardInfinity);
        if (!offersInfinity) {
          expect(choice, findsNothing);
          await hold.up();
          await tester.pump();
          expect(controller.text, '120');
          return;
        }
        expect(choice, findsOneWidget);
        await hold.moveTo(tester.getCenter(choice));
        await tester.pump();
        await hold.up();
        await tester.pump();
        expect(controller.text, '12$onscreenKeyboardInfinity');
        expect(choice, findsNothing);
      },
    );
  }

  testWidgets('key press shows an immediate visual preview', (tester) async {
    final controller = TextEditingController();
    await _pumpKeyboard(tester, controller: controller);
    final gesture = await tester.startGesture(tester.getCenter(find.text('q')));
    await tester.pump();

    final preview = find.byWidgetPredicate(
      (widget) => widget is Material && widget.elevation == 5,
    );
    expect(preview, findsOneWidget);
    expect(
      find.descendant(of: preview, matching: find.text('q')),
      findsOneWidget,
    );

    await gesture.up();
    await tester.pump();
    expect(preview, findsNothing);
  });

  testWidgets('autocorrect applies at a boundary and backspace undoes it', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'helo')
      ..selection = const TextSelection.collapsed(offset: 4);
    await _pumpKeyboard(
      tester,
      controller: controller,
      languageModel: const _StaticLanguageModel(),
      typingMode: OnscreenKeyboardTypingMode.autocorrect,
    );
    await tester.pump();
    await tester.tap(find.byIcon(Icons.space_bar_rounded));
    expect(controller.text, 'hello ');

    await tester.tap(find.byIcon(Icons.backspace_outlined));
    expect(controller.text, 'helo');
  });

  testWidgets(
    'autocorrect preserves capitalization applied by automatic shift',
    (tester) async {
      final controller = TextEditingController();
      await _pumpKeyboard(
        tester,
        controller: controller,
        languageModel: const _StaticLanguageModel(),
        typingMode: OnscreenKeyboardTypingMode.autocorrect,
      );

      for (final letter in ['H', 'e', 'l', 'o']) {
        await tester.tap(find.text(letter));
        await tester.pump();
      }
      await tester.tap(find.byIcon(Icons.space_bar_rounded));
      await tester.pump();
      expect(controller.text, 'Hello ');

      await tester.tap(find.byIcon(Icons.backspace_outlined));
      expect(controller.text, 'Helo');
    },
  );

  testWidgets('autocorrect still protects manually capitalized words', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'say Helo')
      ..selection = const TextSelection.collapsed(offset: 8);
    await _pumpKeyboard(
      tester,
      controller: controller,
      languageModel: const _StaticLanguageModel(),
      typingMode: OnscreenKeyboardTypingMode.autocorrect,
    );

    await tester.tap(find.byIcon(Icons.space_bar_rounded));
    await tester.pump();
    expect(controller.text, 'say Helo ');
  });

  testWidgets('boundary waits for the current asynchronous correction', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'helo')
      ..selection = const TextSelection.collapsed(offset: 4);
    final model = _DelayedLanguageModel();
    await _pumpKeyboard(
      tester,
      controller: controller,
      languageModel: model,
      typingMode: OnscreenKeyboardTypingMode.autocorrect,
    );

    await tester.tap(find.byIcon(Icons.space_bar_rounded));
    expect(controller.text, 'helo ');
    model.complete();
    await tester.pump();
    expect(controller.text, 'hello ');

    await tester.tap(find.byIcon(Icons.backspace_outlined));
    expect(controller.text, 'helo');
  });

  testWidgets('later input cancels a pending boundary correction', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'helo')
      ..selection = const TextSelection.collapsed(offset: 4);
    final model = _DelayedLanguageModel();
    await _pumpKeyboard(
      tester,
      controller: controller,
      languageModel: model,
      typingMode: OnscreenKeyboardTypingMode.autocorrect,
    );

    await tester.tap(find.byIcon(Icons.space_bar_rounded));
    await tester.tap(find.text('w'));
    expect(controller.text, 'helo w');
    model.complete();
    await tester.pump();
    expect(controller.text, 'helo w');
  });

  testWidgets('correction learning waits for continuation and records undo', (
    tester,
  ) async {
    final rejectedController = TextEditingController(text: 'helo')
      ..selection = const TextSelection.collapsed(offset: 4);
    final rejectedModel = _CorrectionTrackingLanguageModel();
    await _pumpKeyboard(
      tester,
      controller: rejectedController,
      languageModel: rejectedModel,
      typingMode: OnscreenKeyboardTypingMode.autocorrect,
    );
    await tester.pump();
    await tester.tap(find.byIcon(Icons.space_bar_rounded));
    expect(rejectedModel.accepted, 0);
    await tester.tap(find.byIcon(Icons.backspace_outlined));
    await tester.pump();
    expect(rejectedModel.rejected, 1);

    final acceptedController = TextEditingController(text: 'helo')
      ..selection = const TextSelection.collapsed(offset: 4);
    final acceptedModel = _CorrectionTrackingLanguageModel();
    await _pumpKeyboard(
      tester,
      controller: acceptedController,
      languageModel: acceptedModel,
      typingMode: OnscreenKeyboardTypingMode.autocorrect,
    );
    await tester.pump();
    await tester.tap(find.byIcon(Icons.space_bar_rounded));
    await tester.tap(find.text('w'));
    await tester.pump();
    expect(acceptedModel.accepted, 1);
    expect(acceptedModel.rejected, 0);
  });

  testWidgets('tap suggestions receive complete live key geometry', (
    tester,
  ) async {
    final controller = TextEditingController();
    final model = _SuggestionGeometryLanguageModel();
    await _pumpKeyboard(
      tester,
      controller: controller,
      languageModel: model,
      typingMode: OnscreenKeyboardTypingMode.suggestions,
    );

    await tester.tap(find.text('H'));
    await tester.pumpAndSettle();

    expect(model.lastTapSamples, hasLength(1));
    expect(model.lastKeyCenters.keys, containsAll('qwertyuiop'.split('')));
    expect(model.lastKeyCenters.keys, containsAll('asdfghjkl'.split('')));
    expect(model.lastKeyCenters.keys, containsAll('zxcvbnm'.split('')));
  });

  testWidgets('holding space moves the cursor without inserting a space', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'hello')
      ..selection = const TextSelection.collapsed(offset: 5);
    await _pumpKeyboard(tester, controller: controller);
    final center = tester.getCenter(find.byIcon(Icons.space_bar_rounded));
    final gesture = await tester.startGesture(center);
    await tester.pump(const Duration(milliseconds: 281));
    await gesture.moveTo(center.translate(-30, 0));
    await gesture.up();
    await tester.pump();

    expect(controller.text, 'hello');
    expect(controller.selection.baseOffset, 3);
  });

  testWidgets(
    'double space inserts a period and punctuation consumes spacing',
    (tester) async {
      final controller = TextEditingController(text: 'hello')
        ..selection = const TextSelection.collapsed(offset: 5);
      await _pumpKeyboard(tester, controller: controller);
      await tester.tap(find.byIcon(Icons.space_bar_rounded));
      await tester.tap(find.byIcon(Icons.space_bar_rounded));
      expect(controller.text, 'hello. ');

      controller.value = const TextEditingValue(
        text: 'hello ',
        selection: TextSelection.collapsed(offset: 6),
      );
      await tester.tap(find.text(','));
      expect(controller.text, 'hello,');
    },
  );

  testWidgets('dragging backspace left deletes the previous word', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'hello world')
      ..selection = const TextSelection.collapsed(offset: 11);
    await _pumpKeyboard(tester, controller: controller);
    final center = tester.getCenter(find.byIcon(Icons.backspace_outlined));
    final gesture = await tester.startGesture(center);
    await tester.pump();
    await gesture.moveTo(center.translate(-32, 0));
    await gesture.up();
    await tester.pump();

    expect(controller.text, 'hello ');
  });

  testWidgets('backspace immediately restores the last swiped text', (
    tester,
  ) async {
    final controller = TextEditingController();
    await _pumpKeyboard(
      tester,
      controller: controller,
      languageModel: const _StaticLanguageModel(),
      typingMode: OnscreenKeyboardTypingMode.suggestions,
    );
    final gesture = await tester.startGesture(tester.getCenter(find.text('H')));
    await gesture.moveTo(tester.getCenter(find.text('E')));
    await gesture.moveTo(tester.getCenter(find.text('L')));
    await gesture.moveTo(tester.getCenter(find.text('O')));
    await gesture.up();
    await tester.pump();
    expect(controller.text, 'Hello ');

    await tester.tap(find.byIcon(Icons.backspace_outlined));
    expect(controller.text, isEmpty);
  });

  testWidgets('a low confidence swipe stays as suggestions', (tester) async {
    final controller = TextEditingController();
    await _pumpKeyboard(
      tester,
      controller: controller,
      languageModel: const _LowConfidenceLanguageModel(),
      typingMode: OnscreenKeyboardTypingMode.suggestions,
    );
    final gesture = await tester.startGesture(tester.getCenter(find.text('H')));
    await gesture.moveTo(tester.getCenter(find.text('E')));
    await gesture.moveTo(tester.getCenter(find.text('L')));
    await gesture.moveTo(tester.getCenter(find.text('O')));
    await gesture.up();
    await tester.pump();

    expect(controller.text, isEmpty);
    expect(find.text('hello'), findsOneWidget);
    expect(find.text('help'), findsOneWidget);
  });
}

Future<void> _pumpKeyboard(
  WidgetTester tester, {
  required TextEditingController controller,
  OnscreenKeyboardLanguageModel? languageModel,
  OnscreenKeyboardTypingMode typingMode = OnscreenKeyboardTypingMode.off,
  TextInputType? keyboardType,
  TextInputAction? textInputAction,
  int? minLines,
  int? maxLines = 1,
  bool swipeTypingEnabled = true,
  bool offersInfinity = false,
  String decimalSeparator = '.',
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: OnscreenKeyboard(
        presentation: OnscreenKeyboardPresentation.docked,
        languageModel: languageModel,
        typingMode: typingMode,
        swipeTypingEnabled: swipeTypingEnabled,
        feedback: const OnscreenKeyboardFeedback(enableHaptics: false),
        child: Scaffold(
          body: OnscreenKeyboardTextField(
            controller: controller,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            minLines: minLines,
            maxLines: maxLines,
            onscreenKeyboardOffersInfinity: offersInfinity,
            onscreenKeyboardDecimalSeparator: decimalSeparator,
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.byType(OnscreenKeyboardTextField));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 180));
}

class _StaticLanguageModel implements OnscreenKeyboardLanguageModel {
  const _StaticLanguageModel();

  @override
  Future<List<OnscreenKeyboardSuggestion>> decodeSwipe(
    OnscreenKeyboardSwipeRequest request,
  ) async => const [
    OnscreenKeyboardSuggestion(word: 'hello', score: 10, confidence: .99),
  ];

  @override
  Future<void> learnAcceptedWord({
    required Locale locale,
    required String word,
    String? previousWord,
  }) async {}

  @override
  Future<List<OnscreenKeyboardSuggestion>> suggestions(
    OnscreenKeyboardSuggestionRequest request,
  ) async => const [
    OnscreenKeyboardSuggestion(word: 'hello', score: 10, confidence: .99),
    OnscreenKeyboardSuggestion(word: 'help', score: 8, confidence: .8),
  ];
}

class _TrackingLanguageModel extends _StaticLanguageModel {
  int decodeCount = 0;
  List<String> lastTrace = const [];
  List<Offset> lastPoints = const [];
  Map<String, Offset> lastKeyCenters = const {};

  @override
  Future<List<OnscreenKeyboardSuggestion>> decodeSwipe(
    OnscreenKeyboardSwipeRequest request,
  ) async {
    decodeCount++;
    lastTrace = request.trace;
    lastPoints = request.points;
    lastKeyCenters = request.keyCenters;
    return super.decodeSwipe(request);
  }
}

class _SuggestionGeometryLanguageModel extends _StaticLanguageModel {
  List<OnscreenKeyboardTapSample> lastTapSamples = const [];
  Map<String, Offset> lastKeyCenters = const {};

  @override
  Future<List<OnscreenKeyboardSuggestion>> suggestions(
    OnscreenKeyboardSuggestionRequest request,
  ) async {
    if (request.tapSamples.isNotEmpty) {
      lastTapSamples = request.tapSamples;
      lastKeyCenters = request.keyCenters;
    }
    return super.suggestions(request);
  }
}

class _CorrectionTrackingLanguageModel extends _StaticLanguageModel
    implements OnscreenKeyboardCorrectionLearningModel {
  int accepted = 0;
  int rejected = 0;

  @override
  Future<void> recordCorrectionOutcome({
    required Locale locale,
    required String original,
    required String replacement,
    required bool accepted,
  }) async {
    if (accepted) {
      this.accepted++;
    } else {
      rejected++;
    }
  }
}

class _DelayedLanguageModel extends _StaticLanguageModel {
  final _completer = Completer<List<OnscreenKeyboardSuggestion>>();

  void complete() => _completer.complete(const [
    OnscreenKeyboardSuggestion(word: 'hello', score: 10, confidence: .99),
    OnscreenKeyboardSuggestion(word: 'help', score: 8, confidence: .8),
  ]);

  @override
  Future<List<OnscreenKeyboardSuggestion>> suggestions(
    OnscreenKeyboardSuggestionRequest request,
  ) => _completer.future;
}

class _LowConfidenceLanguageModel extends _StaticLanguageModel {
  const _LowConfidenceLanguageModel();

  @override
  Future<List<OnscreenKeyboardSuggestion>> decodeSwipe(
    OnscreenKeyboardSwipeRequest request,
  ) async => const [
    OnscreenKeyboardSuggestion(word: 'hello', score: 4, confidence: .4),
    OnscreenKeyboardSuggestion(word: 'help', score: 3.95, confidence: .38),
  ];
}

/// Hands the area the keyboard covers to [builder]: in the same frame, or
/// [late] by one frame, as a page that measures its own place after layout.
class _RoomForKeyboard extends StatefulWidget {
  const _RoomForKeyboard({required this.late, required this.builder});

  final bool late;
  final Widget Function(BuildContext context, Rect covered) builder;

  @override
  State<_RoomForKeyboard> createState() => _RoomForKeyboardState();
}

class _RoomForKeyboardState extends State<_RoomForKeyboard> {
  Rect _covered = Rect.zero;

  @override
  Widget build(BuildContext context) {
    final covered = OnscreenKeyboardObscuredArea.of(context);
    if (!widget.late) return widget.builder(context, covered);
    if (covered != _covered) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _covered = covered);
      });
    }
    return widget.builder(context, _covered);
  }
}
