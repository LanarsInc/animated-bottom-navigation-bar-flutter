import 'package:animated_bottom_navigation_bar/animated_bottom_navigation_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

const _icons = [Icons.home, Icons.search, Icons.favorite, Icons.person];

Widget _bar() => AnimatedBottomNavigationBar(
      icons: _icons,
      activeIndex: 0,
      gapLocation: GapLocation.center,
      onTap: (_) {},
    );

/// Whether the bar's clip keeps the point at the horizontal center, right
/// below the top edge, which is where the notch is cut out.
bool _clipKeepsTopCenter(WidgetTester tester) {
  final renderShape = tester.renderObject<RenderPhysicalShape>(find.byType(PhysicalShape).first);
  final size = renderShape.size;
  final path = renderShape.clipper!.getClip(size);
  return path.contains(Offset(size.width / 2, 2));
}

/// Mimics a `Scaffold` from a package other than `flutter/material`, such as
/// `material_ui`: it exposes its geometry through a `geometryNotifier` of an
/// inherited widget of its own.
class _OtherScaffoldScope extends InheritedWidget {
  final ValueNotifier<_OtherScaffoldGeometry> geometryNotifier;

  const _OtherScaffoldScope({required this.geometryNotifier, required super.child});

  @override
  bool updateShouldNotify(_OtherScaffoldScope oldWidget) => geometryNotifier != oldWidget.geometryNotifier;
}

class _OtherScaffoldGeometry {
  final double? bottomNavigationBarTop;
  final Rect? floatingActionButtonArea;

  const _OtherScaffoldGeometry({this.bottomNavigationBarTop, this.floatingActionButtonArea});
}

void main() {
  testWidgets('cuts a notch around the button of a material Scaffold', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        floatingActionButton: FloatingActionButton(onPressed: () {}, child: const Icon(Icons.add)),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        bottomNavigationBar: _bar(),
      ),
    ));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(_clipKeepsTopCenter(tester), isFalse);
  });

  testWidgets('cuts a notch around the button of a Scaffold from another package', (tester) async {
    final geometry = ValueNotifier(const _OtherScaffoldGeometry());
    addTearDown(geometry.dispose);

    await tester.pumpWidget(MaterialApp(
      home: _OtherScaffoldScope(
        geometryNotifier: geometry,
        child: Column(
          children: [const Spacer(), _bar()],
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(_clipKeepsTopCenter(tester), isTrue);

    final barTop = tester.getTopLeft(find.byType(AnimatedBottomNavigationBar)).dy;
    final screenWidth = tester.getSize(find.byType(Column)).width;
    geometry.value = _OtherScaffoldGeometry(
      bottomNavigationBarTop: barTop,
      floatingActionButtonArea: Rect.fromCenter(center: Offset(screenWidth / 2, barTop), width: 56, height: 56),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(_clipKeepsTopCenter(tester), isFalse);
  });

  testWidgets('is drawn without a notch when there is no Scaffold', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Column(
        children: [const Spacer(), _bar()],
      ),
    ));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(_clipKeepsTopCenter(tester), isTrue);
  });
}
