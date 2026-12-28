import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/widgets/scroll_still.dart';

void main() {
  testWidgets('blocks become pictures while the page moves and stay true to their content', (tester) async {
    final word = ValueNotifier('one');
    final dot = ValueNotifier(Colors.red);
    final page = ScrollController();
    final row = ScrollController();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView(controller: page, cacheExtent: 6000, children: [
          ScrollStill(
            key: const Key('words'),
            child: SizedBox(
              height: 200,
              child: ValueListenableBuilder(valueListenable: word, builder: (_, v, _) => Text(v)),
            ),
          ),
          ScrollStill(
            key: const Key('row'),
            child: SizedBox(
              height: 200,
              child: ListView(controller: row, scrollDirection: Axis.horizontal, children: [
                for (var i = 0; i < 9; i++) SizedBox(width: 200, child: Text('item $i')),
              ]),
            ),
          ),
          ScrollStill(
            key: const Key('dot'),
            child: RepaintBoundary(
              child: ValueListenableBuilder(
                valueListenable: dot,
                builder: (_, c, _) => ColoredBox(color: c, child: const SizedBox(height: 200)),
              ),
            ),
          ),
          for (var i = 0; i < 6; i++) ScrollStill(key: Key('far $i'), child: const SizedBox(height: 300, child: Text('far'))),
        ]),
      ),
    ));

    RenderScrollStill still(String key) =>
        (tester.renderObject(find.byKey(Key(key), skipOffstage: false)) as RenderRepaintBoundary).child!
            as RenderScrollStill;

    Future<void> rest() async {
      for (var i = 0; i < 60; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 40));
      }
    }

    Future<TestGesture> hold() async {
      final g = await tester.startGesture(const Offset(300, 500));
      await g.moveBy(const Offset(0, -30));
      await tester.pump();
      await g.moveBy(const Offset(0, -30));
      await tester.pump();
      return g;
    }

    Future<void> letGo(TestGesture g) async {
      await tester.pump(const Duration(milliseconds: 200));
      await g.up();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      page.jumpTo(0);
      await tester.pump();
    }

    await rest();
    for (final k in ['words', 'row', 'dot', 'far 5']) {
      expect(still(k).ready, isTrue, reason: k);
      expect(still(k).shown, isFalse, reason: k);
    }

    var g = await hold();
    for (final k in ['words', 'row', 'dot', 'far 5']) {
      expect(still(k).shown, isTrue, reason: k);
    }
    word.value = 'two';
    await tester.pump();
    expect(still('words').shown, isFalse, reason: 'a change shows at once');
    await letGo(g);
    expect(still('row').shown, isFalse, reason: 'back to the real thing where it is seen');
    expect(still('far 5').shown, isTrue, reason: 'out of sight nothing has to be redrawn');

    // Parts that redraw on their own must not leave an old picture behind.
    row.jumpTo(300);
    dot.value = Colors.blue;
    await tester.pump();
    g = await hold();
    expect(still('row').shown, isFalse);
    expect(still('dot').shown, isFalse);
    await letGo(g);

    await rest();
    g = await hold();
    for (final k in ['words', 'row', 'dot']) {
      expect(still(k).shown, isTrue, reason: k);
    }
    await letGo(g);
    await tester.pumpWidget(const SizedBox());
  });
}
