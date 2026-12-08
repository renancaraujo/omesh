import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/mesh.dart';

final _mesh = OMeshRect(
  width: 2,
  height: 2,
  vertices: [
    (0.0, 0.0).v, (1.0, 0.0).v, //
    (0.0, 1.0).v, (1.0, 1.0).v, //
  ],
  colors: const [
    Color(0xffff0000), Color(0xff00ff00), //
    Color(0xff0000ff), Color(0xffffff00), //
  ],
);

Widget _gradient() => OMeshGradient(mesh: _mesh, size: const Size(100, 100));

Finder get _meshPaint => find.descendant(
      of: find.byType(OMeshGradient),
      matching: find.byType(CustomPaint),
    );

/// The paint of the only mesh on screen.
OMeshRectPaint _paintOf(WidgetTester tester) {
  final painter = tester.widget<CustomPaint>(_meshPaint).painter;
  // The painter is private to the widget.
  return (painter! as dynamic).draw as OMeshRectPaint;
}

PageRoute<T> _route<T>(WidgetBuilder builder, {RouteSettings? settings}) {
  return PageRouteBuilder<T>(
    settings: settings,
    pageBuilder: (context, animation, secondaryAnimation) => builder(context),
  );
}

Widget _app({
  required Widget home,
  GlobalKey<NavigatorState>? navigatorKey,
  List<NavigatorObserver> navigatorObservers = const [],
}) {
  return WidgetsApp(
    color: const Color(0xff000000),
    navigatorKey: navigatorKey,
    navigatorObservers: navigatorObservers,
    pageRouteBuilder: <T>(settings, builder) {
      return _route<T>(builder, settings: settings);
    },
    home: home,
  );
}

void _expectAllMeshesPainted({required String reason}) {
  final meshes = find.byType(OMeshGradient).evaluate().length;
  expect(meshes, greaterThan(0), reason: reason);
  expect(_meshPaint, findsNWidgets(meshes), reason: reason);
}

void main() {
  group('$OMeshGradient', () {
    testWidgets(
      'paints on the first frame once the shader program is cached',
      (tester) async {
        await tester.pumpWidget(_app(home: _gradient()));
        await tester.pump();
        expect(_meshPaint, findsOneWidget);

        await tester.pumpWidget(_app(home: Center(child: _gradient())));

        expect(find.byType(OMeshGradient), findsOneWidget);
        expect(_meshPaint, findsOneWidget);
      },
    );

    testWidgets('does not flash during a hero flight', (tester) async {
      const tag = 'mesh';
      final navigatorKey = GlobalKey<NavigatorState>();
      final heroController = HeroController();
      addTearDown(heroController.dispose);

      await tester.pumpWidget(
        _app(
          navigatorKey: navigatorKey,
          navigatorObservers: [heroController],
          home: Hero(tag: tag, child: _gradient()),
        ),
      );
      await tester.pump();
      expect(_meshPaint, findsOneWidget);

      navigatorKey.currentState!.push(
        _route<void>(
          (_) => Center(child: Hero(tag: tag, child: _gradient())),
        ),
      );

      await tester.pump();

      await tester.pump();
      expect(find.byType(OMeshGradient), findsOneWidget);
      expect(_meshPaint, findsOneWidget, reason: 'shuttle should be painted');

      final destinationMesh = find.descendant(
        of: find.byType(Hero),
        matching: find.byType(OMeshGradient),
      );
      var frame = 2;
      while (destinationMesh.evaluate().isEmpty) {
        expect(frame, lessThan(200), reason: 'flight should have ended');
        await tester.pump(const Duration(milliseconds: 16));
        frame++;
        _expectAllMeshesPainted(reason: 'frame $frame should be painted');
      }
      expect(_meshPaint, findsOneWidget, reason: 'destination painted');

      await tester.pumpAndSettle();
      expect(_meshPaint, findsOneWidget);
    });

    group('tessellation', () {
      testWidgets('is automatic unless given, for the pixels of the screen',
          (tester) async {
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(_app(home: _gradient()));
        await tester.pump();

        final paint = _paintOf(tester);
        expect(paint.adaptiveTessellation, isTrue);
        expect(paint.tessellation, 12);
        expect(paint.devicePixelRatio, 2);
      });

      testWidgets('is the same for every patch when given', (tester) async {
        await tester.pumpWidget(
          _app(
            home: OMeshGradient(
              mesh: _mesh,
              tessellation: 20,
              size: const Size(100, 100),
            ),
          ),
        );
        await tester.pump();

        final paint = _paintOf(tester);
        expect(paint.adaptiveTessellation, isFalse);
        expect(paint.tessellation, 20);
      });

      testWidgets('follows the widget from given to automatic and back',
          (tester) async {
        Widget gradient({int? tessellation}) => _app(
              home: OMeshGradient(
                mesh: _mesh,
                tessellation: tessellation,
                size: const Size(100, 100),
              ),
            );

        await tester.pumpWidget(gradient(tessellation: 20));
        await tester.pump();
        final paint = _paintOf(tester);
        expect(paint.adaptiveTessellation, isFalse);

        await tester.pumpWidget(gradient());
        expect(_paintOf(tester), same(paint));
        expect(paint.adaptiveTessellation, isTrue);
        expect(paint.tessellation, 12);

        await tester.pumpWidget(gradient(tessellation: 8));
        expect(paint.adaptiveTessellation, isFalse);
        expect(paint.tessellation, 8);
      });

      testWidgets('follows the pixel ratio of the screen', (tester) async {
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(_app(home: _gradient()));
        await tester.pump();
        final paint = _paintOf(tester);
        expect(paint.devicePixelRatio, 2);

        tester.view.devicePixelRatio = 3;
        await tester.pump();
        expect(paint.devicePixelRatio, 3);
      });

      testWidgets('takes the pixel ratio of the view with no media query',
          (tester) async {
        tester.view.devicePixelRatio = 2.5;
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: _gradient(),
          ),
        );
        await tester.pump();

        expect(_paintOf(tester).devicePixelRatio, 2.5);
      });
    });
  });
}
