// Regression suite for the public behaviour of the navigation bar.
//
// It only uses the Material library through the import below, so the very
// same suite also runs against an app built with the `material_ui` package by
// replacing that import with `package:material_ui/material_ui.dart`.
import 'package:material_ui/material_ui.dart';

import 'package:animated_bottom_navigation_bar/animated_bottom_navigation_bar.dart';
import 'package:animated_bottom_navigation_bar/src/around_custom_painter.dart';
import 'package:animated_bottom_navigation_bar/src/exceptions.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

const _icons = [Icons.home, Icons.search, Icons.favorite, Icons.person];
const _activeColor = Color(0xFFFF0000);
const _inactiveColor = Color(0xFF00FF00);

final _bar = find.byType(AnimatedBottomNavigationBar);

Future<void> _pumpHost(
  WidgetTester tester,
  Widget bar, {
  FloatingActionButtonLocation? fabLocation = FloatingActionButtonLocation.centerDocked,
  ThemeData? theme,
  TextDirection textDirection = TextDirection.ltr,
  bool extendBody = false,
}) async {
  await tester.pumpWidget(MaterialApp(
    theme: theme,
    home: Directionality(
      textDirection: textDirection,
      child: Scaffold(
        extendBody: extendBody,
        body: const SizedBox.expand(),
        floatingActionButton: fabLocation == null
            ? null
            : FloatingActionButton(onPressed: () {}, shape: const CircleBorder(), child: const Icon(Icons.add)),
        floatingActionButtonLocation: fabLocation,
        bottomNavigationBar: bar,
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

AnimatedBottomNavigationBar _iconsBar({
  int activeIndex = 0,
  ValueChanged<int>? onTap,
  GapLocation gapLocation = GapLocation.center,
  double? leftCornerRadius,
  double? rightCornerRadius,
  double? height,
  double? notchMargin,
  Animation<double>? notchAndCornersAnimation,
  AnimationController? hideAnimationController,
  Gradient? backgroundGradient,
  Color? backgroundColor,
  Color? borderColor,
  Shadow? shadow,
  bool blurEffect = false,
  SafeAreaValues safeAreaValues = const SafeAreaValues(),
}) {
  return AnimatedBottomNavigationBar(
    icons: _icons,
    activeIndex: activeIndex,
    onTap: onTap ?? (_) {},
    gapLocation: gapLocation,
    activeColor: _activeColor,
    inactiveColor: _inactiveColor,
    leftCornerRadius: leftCornerRadius,
    rightCornerRadius: rightCornerRadius,
    height: height,
    notchMargin: notchMargin,
    notchAndCornersAnimation: notchAndCornersAnimation,
    hideAnimationController: hideAnimationController,
    backgroundGradient: backgroundGradient,
    backgroundColor: backgroundColor,
    borderColor: borderColor,
    shadow: shadow,
    blurEffect: blurEffect,
    safeAreaValues: safeAreaValues,
  );
}

/// The clip path of the bar, in the bar's own coordinates.
({Path path, Size size}) _clip(WidgetTester tester) {
  final renderShape = tester.renderObject<RenderPhysicalShape>(
    find.descendant(of: _bar, matching: find.byType(PhysicalShape)).first,
  );
  return (path: renderShape.clipper!.getClip(renderShape.size), size: renderShape.size);
}

/// Whether the bar is cut out right below its top edge at [x].
bool _isNotchedAt(WidgetTester tester, double x) => !_clip(tester).path.contains(Offset(x, 2));

double _fabCenterX(WidgetTester tester) =>
    tester.getCenter(find.byType(FloatingActionButton)).dx - tester.getTopLeft(_bar).dx;

Iterable<BoxDecoration> _decorations(WidgetTester tester) => tester
    .widgetList<DecoratedBox>(find.descendant(of: _bar, matching: find.byType(DecoratedBox)))
    .map((box) => box.decoration)
    .whereType<BoxDecoration>();

Color? _iconColor(WidgetTester tester, IconData icon) => tester.widget<Icon>(find.byIcon(icon)).color;

void main() {
  group('items', () {
    testWidgets('renders one icon per item with active and inactive colors', (tester) async {
      await _pumpHost(tester, _iconsBar(activeIndex: 1));

      for (final icon in _icons) {
        expect(find.byIcon(icon), findsOneWidget);
      }
      expect(_iconColor(tester, Icons.search), _activeColor);
      expect(_iconColor(tester, Icons.home), _inactiveColor);
      expect(tester.takeException(), isNull);
    });

    testWidgets('reports the tapped index', (tester) async {
      final taps = <int>[];
      await _pumpHost(tester, _iconsBar(onTap: taps.add));

      for (final icon in _icons) {
        await tester.tap(find.byIcon(icon));
        await tester.pumpAndSettle();
      }
      expect(taps, [0, 1, 2, 3]);
    });

    testWidgets('changes the active item with the splash animation', (tester) async {
      var active = 0;
      await tester.pumpWidget(MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            floatingActionButton: FloatingActionButton(onPressed: () {}, child: const Icon(Icons.add)),
            floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
            bottomNavigationBar: _iconsBar(activeIndex: active, onTap: (i) => setState(() => active = i)),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.person));
      await tester.pump(const Duration(milliseconds: 100));
      expect(_iconColor(tester, Icons.person), _activeColor);
      await tester.pumpAndSettle();

      expect(_iconColor(tester, Icons.person), _activeColor);
      expect(_iconColor(tester, Icons.home), _inactiveColor);
      expect(tester.takeException(), isNull);
    });

    testWidgets('builder renders custom tabs and passes the active state', (tester) async {
      await _pumpHost(
        tester,
        AnimatedBottomNavigationBar.builder(
          itemCount: 4,
          activeIndex: 2,
          gapLocation: GapLocation.center,
          onTap: (_) {},
          tabBuilder: (index, isActive) => Text('tab $index ${isActive ? 'on' : 'off'}'),
        ),
      );

      expect(find.text('tab 0 off'), findsOneWidget);
      expect(find.text('tab 2 on'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('builder tabs get the text style of the app theme', (tester) async {
      await _pumpHost(
        tester,
        AnimatedBottomNavigationBar.builder(
          itemCount: 4,
          activeIndex: 0,
          gapLocation: GapLocation.center,
          onTap: (_) {},
          tabBuilder: (index, isActive) => Text('tab $index'),
        ),
        theme: ThemeData(
          textTheme: const TextTheme(bodyMedium: TextStyle(fontSize: 23, color: Color(0xFF123456))),
        ),
      );

      final style = DefaultTextStyle.of(tester.element(find.text('tab 0'))).style;
      expect(style.fontSize, 23);
      expect(style.color, const Color(0xFF123456));
    });

    testWidgets('builder tabs get the icon theme of the app theme', (tester) async {
      await _pumpHost(
        tester,
        AnimatedBottomNavigationBar.builder(
          itemCount: 4,
          activeIndex: 0,
          gapLocation: GapLocation.center,
          onTap: (_) {},
          tabBuilder: (index, isActive) => Icon(_icons[index]),
        ),
        theme: ThemeData(iconTheme: const IconThemeData(color: Color(0xFF654321), size: 31)),
      );

      final iconTheme = IconTheme.of(tester.element(find.byIcon(Icons.home)));
      expect(iconTheme.color, const Color(0xFF654321));
      expect(iconTheme.size, 31);
    });

    testWidgets('lays items out from the right in a right-to-left app', (tester) async {
      await _pumpHost(tester, _iconsBar(), textDirection: TextDirection.rtl);

      expect(tester.getCenter(find.byIcon(Icons.home)).dx, greaterThan(tester.getCenter(find.byIcon(Icons.person)).dx));
    });
  });

  group('notch', () {
    testWidgets('is cut around a center docked button', (tester) async {
      await _pumpHost(tester, _iconsBar());

      expect(_isNotchedAt(tester, _fabCenterX(tester)), isTrue);
      expect(_isNotchedAt(tester, 20), isFalse);
    });

    testWidgets('is cut around an end docked button', (tester) async {
      await _pumpHost(
        tester,
        _iconsBar(gapLocation: GapLocation.end),
        fabLocation: FloatingActionButtonLocation.endDocked,
      );

      expect(_isNotchedAt(tester, _fabCenterX(tester)), isTrue);
      expect(_isNotchedAt(tester, 20), isFalse);
    });

    testWidgets('is cut when the body extends behind the bar', (tester) async {
      await _pumpHost(tester, _iconsBar(), extendBody: true);

      expect(_isNotchedAt(tester, _fabCenterX(tester)), isTrue);
    });

    testWidgets('is not cut without a button', (tester) async {
      await _pumpHost(tester, _iconsBar(), fabLocation: null);

      final clip = _clip(tester);
      expect(_isNotchedAt(tester, clip.size.width / 2), isFalse);
    });

    testWidgets('grows with the notch margin', (tester) async {
      await _pumpHost(tester, _iconsBar(notchMargin: 0));
      final fabX = _fabCenterX(tester);
      final edge = 28 + 4;
      expect(_isNotchedAt(tester, fabX + edge), isFalse);

      await _pumpHost(tester, _iconsBar(notchMargin: 16));
      expect(_isNotchedAt(tester, fabX + edge), isTrue);
    });

    testWidgets('follows the notch and corners animation', (tester) async {
      final animation = AnimationController(vsync: const TestVSync(), value: 0);
      addTearDown(animation.dispose);

      await _pumpHost(tester, _iconsBar(notchAndCornersAnimation: animation, leftCornerRadius: 32));
      final fabX = _fabCenterX(tester);
      expect(_isNotchedAt(tester, fabX), isFalse);

      animation.value = 1;
      await tester.pumpAndSettle();
      expect(_isNotchedAt(tester, fabX), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('throws for a gap that does not match the button location', (tester) async {
      await _pumpHost(
        tester,
        _iconsBar(gapLocation: GapLocation.end),
        fabLocation: FloatingActionButtonLocation.centerDocked,
      );

      expect(tester.takeException(), isA<GapLocationException>());
    });
  });

  group('shape and decoration', () {
    testWidgets('rounds the top corners', (tester) async {
      await _pumpHost(tester, _iconsBar(leftCornerRadius: 32, rightCornerRadius: 32));

      final clip = _clip(tester);
      expect(clip.path.contains(const Offset(1, 1)), isFalse);
      expect(clip.path.contains(Offset(clip.size.width - 1, 1)), isFalse);
      expect(clip.path.contains(Offset(40, clip.size.height - 2)), isTrue);
    });

    testWidgets('has the default height plus the bottom system inset', (tester) async {
      tester.view.padding = const FakeViewPadding(bottom: 102);
      addTearDown(tester.view.resetPadding);
      final inset = 102 / tester.view.devicePixelRatio;

      await _pumpHost(tester, _iconsBar());
      expect(tester.getSize(_bar).height, kBottomNavigationBarHeight + inset);

      await _pumpHost(tester, _iconsBar(height: 70));
      expect(tester.getSize(_bar).height, 70 + inset);

      await _pumpHost(tester, _iconsBar(safeAreaValues: const SafeAreaValues(bottom: false)));
      expect(tester.getSize(_bar).height, kBottomNavigationBarHeight + inset);
    });

    testWidgets('paints the background color', (tester) async {
      await _pumpHost(tester, _iconsBar(backgroundColor: const Color(0xFF0000FF)));

      expect(_decorations(tester).map((d) => d.color), contains(const Color(0xFF0000FF)));
    });

    testWidgets('paints the background gradient', (tester) async {
      const gradient = LinearGradient(colors: [Color(0xFF000000), Color(0xFFFFFFFF)]);
      await _pumpHost(tester, _iconsBar(backgroundGradient: gradient));

      expect(_decorations(tester).map((d) => d.gradient), contains(gradient));
    });

    testWidgets('paints the border and the shadow', (tester) async {
      const borderColor = Color(0xFFABCDEF);
      const shadowColor = Color(0x80123456);
      await _pumpHost(
        tester,
        _iconsBar(borderColor: borderColor, shadow: const Shadow(color: shadowColor, blurRadius: 4)),
      );

      final painter = tester.renderObject(
        find.descendant(of: find.byType(AroundCustomPainter), matching: find.byType(CustomPaint)).first,
      );
      expect(
        painter,
        paints
          ..path(color: borderColor)
          ..path(color: shadowColor),
      );
    });

    testWidgets('does not paint a transparent border', (tester) async {
      await _pumpHost(tester, _iconsBar());

      final painter = tester.renderObject(
        find.descendant(of: find.byType(AroundCustomPainter), matching: find.byType(CustomPaint)).first,
      );
      expect(painter, isNot(paints..path()));
    });

    testWidgets('blurs what is behind the bar', (tester) async {
      await _pumpHost(tester, _iconsBar(blurEffect: true, backgroundColor: const Color(0x80FFFFFF)));

      expect(find.descendant(of: _bar, matching: find.byType(BackdropFilter)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('hide animation', () {
    testWidgets('collapses and expands the bar', (tester) async {
      final controller = AnimationController(vsync: const TestVSync(), duration: const Duration(milliseconds: 200));
      addTearDown(controller.dispose);

      await _pumpHost(tester, _iconsBar(hideAnimationController: controller));
      final fullHeight = tester.getSize(_bar).height;
      expect(fullHeight, greaterThan(0));

      controller.forward();
      await tester.pumpAndSettle();
      expect(tester.getSize(_bar).height, 0);

      controller.reverse();
      await tester.pumpAndSettle();
      expect(tester.getSize(_bar).height, fullHeight);
      expect(tester.takeException(), isNull);
    });

    testWidgets('keeps the top edge in place while collapsing', (tester) async {
      final controller = AnimationController(vsync: const TestVSync(), duration: const Duration(milliseconds: 200));
      addTearDown(controller.dispose);

      await _pumpHost(tester, _iconsBar(hideAnimationController: controller));
      final iconTop = tester.getTopLeft(find.byIcon(Icons.home)).dy;

      controller.value = 0.5;
      await tester.pump();
      expect(tester.getTopLeft(find.byIcon(Icons.home)).dy, greaterThanOrEqualTo(iconTop));
    });
  });

  group('lifecycle', () {
    testWidgets('does not rebuild after it is removed when the notch animation runs', (tester) async {
      final animation = AnimationController(vsync: const TestVSync(), value: 1);
      addTearDown(animation.dispose);

      await _pumpHost(tester, _iconsBar(notchAndCornersAnimation: animation));
      await tester.pumpWidget(const SizedBox());

      animation.value = 0.5;
      expect(tester.takeException(), isNull);
    });

    testWidgets('keeps a single listener on the notch animation', (tester) async {
      final animation = _CountingAnimation(AnimationController(vsync: const TestVSync(), value: 1));
      addTearDown((animation.parent! as AnimationController).dispose);

      await _pumpHost(tester, _iconsBar(notchAndCornersAnimation: animation));
      // Changing the system insets makes the bar resolve its dependencies again.
      addTearDown(tester.view.resetPadding);
      for (var i = 1; i <= 3; i++) {
        tester.view.padding = FakeViewPadding(bottom: i * 10.0);
        await tester.pumpAndSettle();
      }
      expect(animation.listeners, 1);

      await tester.pumpWidget(const SizedBox());
      expect(animation.listeners, 0);
    });
  });

  group('validation', () {
    test('throws for an odd item count with a center gap', () {
      expect(
        () => AnimatedBottomNavigationBar(
          icons: _icons.take(3).toList(),
          activeIndex: 0,
          onTap: (_) {},
          gapLocation: GapLocation.center,
        ),
        throwsA(isA<NonAppropriatePathException>()),
      );
    });

    test('throws for a right corner radius with an end gap', () {
      expect(
        () => AnimatedBottomNavigationBar(
          icons: _icons,
          activeIndex: 0,
          onTap: (_) {},
          gapLocation: GapLocation.end,
          rightCornerRadius: 16,
        ),
        throwsA(isA<NonAppropriatePathException>()),
      );
    });

    test('asserts between 2 and 5 items', () {
      expect(
        () => AnimatedBottomNavigationBar(icons: const [Icons.home], activeIndex: 0, onTap: (_) {}),
        throwsAssertionError,
      );
    });
  });
}

/// Keeps count of the listeners added to an animation.
class _CountingAnimation extends ProxyAnimation {
  int listeners = 0;

  _CountingAnimation(super.animation);

  @override
  void addListener(VoidCallback listener) {
    listeners++;
    super.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    listeners--;
    super.removeListener(listener);
  }
}
