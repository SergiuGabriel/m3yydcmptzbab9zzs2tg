import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// While the page around it scrolls, [child] is moved as one finished picture instead of being
/// drawn again on every frame. The picture is made ahead of time, once the page is at rest, and
/// kept until [child] changes.
class ScrollStill extends StatefulWidget {
  const ScrollStill({super.key, required this.child});

  final Widget child;

  @override
  State<ScrollStill> createState() => _ScrollStillState();
}

class _ScrollStillState extends State<ScrollStill> {
  ValueNotifier<bool>? _scrolling;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scrolling = Scrollable.maybeOf(context, axis: Axis.vertical)?.position.isScrollingNotifier;
    if (scrolling != _scrolling) setState(() => _scrolling = scrolling);
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: _Still(
          scrolling: _scrolling,
          pixelRatio: MediaQuery.devicePixelRatioOf(context),
          child: widget.child,
        ),
      );
}

class _Still extends SingleChildRenderObjectWidget {
  const _Still({required this.scrolling, required this.pixelRatio, required super.child});

  final ValueNotifier<bool>? scrolling;
  final double pixelRatio;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderStill(scrolling, pixelRatio);

  @override
  void updateRenderObject(BuildContext context, _RenderStill object) => object
    ..scrolling = scrolling
    ..pixelRatio = pixelRatio;
}

class _RenderStill extends RenderProxyBox {
  _RenderStill(this._scrolling, this._pixelRatio);

  // Shadows and tilted cards reach a little outside their box.
  static const _margin = 20.0;

  // Only one picture is made at a time, so resting never turns into one long pause.
  static DateTime _nextTurn = DateTime(0);

  ValueNotifier<bool>? _scrolling;
  set scrolling(ValueNotifier<bool>? value) {
    if (value == _scrolling) return;
    if (attached) _scrolling?.removeListener(_moved);
    _scrolling = value;
    if (attached) _scrolling?.addListener(_moved);
  }

  double _pixelRatio;
  set pixelRatio(double value) {
    if (value == _pixelRatio) return;
    _pixelRatio = value;
    markNeedsPaint();
  }

  ui.Image? _picture;
  Timer? _timer;
  // Set when this object asks to be painted. Any other paint means the child changed.
  bool _own = false;
  bool _make = false;

  bool get _busy => _scrolling?.value ?? false;

  void _moved() {
    if (_picture != null) {
      _own = true;
      markNeedsPaint();
    } else if (!_busy) {
      _plan();
    }
  }

  void _plan() {
    _timer?.cancel();
    final now = DateTime.now();
    final earliest = now.add(const Duration(milliseconds: 500));
    final at = _nextTurn.isAfter(earliest) ? _nextTurn : earliest;
    _nextTurn = at.add(const Duration(milliseconds: 90));
    _timer = Timer(at.difference(now), () {
      if (!attached || _busy || _picture != null) return;
      _own = _make = true;
      markNeedsPaint();
    });
  }

  void _drop() {
    _picture?.dispose();
    _picture = null;
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _scrolling?.addListener(_moved);
  }

  @override
  void detach() {
    _scrolling?.removeListener(_moved);
    _timer?.cancel();
    _drop();
    super.detach();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _drop();
    super.dispose();
  }

  Rect get _area => (Offset.zero & size).inflate(_margin);

  ui.Image? _take() {
    final layer = OffsetLayer();
    final context = PaintingContext(layer, _area);
    super.paint(context, Offset.zero);
    // ignore: invalid_use_of_protected_member
    context.stopRecordingIfNeeded();
    final image = layer.supportsRasterization() ? layer.toImageSync(_area, pixelRatio: _pixelRatio) : null;
    layer.dispose();
    return image;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final own = _own, make = _make;
    _own = _make = false;
    if (size.isEmpty) return;
    if (!own) _drop();
    if (make && _picture == null) _picture = _take();
    final picture = _picture;
    if (picture != null && _busy) {
      paintImage(
        canvas: context.canvas,
        rect: _area.shift(offset),
        image: picture,
        fit: BoxFit.fill,
        filterQuality: FilterQuality.low,
      );
      return;
    }
    super.paint(context, offset);
    if (picture == null) _plan();
  }
}
