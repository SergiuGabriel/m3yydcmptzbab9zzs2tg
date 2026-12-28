import 'package:flutter/material.dart';

/// While the page around it scrolls, [child] is moved as one finished picture instead of being
/// drawn again on every frame.
class ScrollStill extends StatefulWidget {
  const ScrollStill({super.key, required this.child});

  final Widget child;

  @override
  State<ScrollStill> createState() => _ScrollStillState();
}

class _ScrollStillState extends State<ScrollStill> {
  final _snapshot = SnapshotController();
  ValueNotifier<bool>? _scrolling;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scrolling = Scrollable.maybeOf(context, axis: Axis.vertical)?.position.isScrollingNotifier;
    if (scrolling == _scrolling) return;
    _scrolling?.removeListener(_sync);
    _scrolling = scrolling?..addListener(_sync);
  }

  void _sync() => _snapshot.allowSnapshotting = _scrolling?.value ?? false;

  @override
  void didUpdateWidget(ScrollStill old) {
    super.didUpdateWidget(old);
    _snapshot.clear();
  }

  @override
  void dispose() {
    _scrolling?.removeListener(_sync);
    _snapshot.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: SnapshotWidget(
          controller: _snapshot,
          mode: SnapshotMode.permissive,
          child: widget.child,
        ),
      );
}
