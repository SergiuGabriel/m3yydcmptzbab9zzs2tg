import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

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

  // The WebAssembly build draws on a thread of its own, so pictures gain little there, and making
  // them while that thread is busy has cost letters of the text now and then.
  static const _own = bool.fromEnvironment('dart.tool.dart2wasm');

  @override
  Widget build(BuildContext context) => _own ? widget.child : RepaintBoundary(
        child: _Still(
          scrolling: _scrolling,
          pixelRatio: MediaQuery.devicePixelRatioOf(context),
          active: TickerMode.valuesOf(context).enabled,
          child: widget.child,
        ),
      );
}

class _Still extends SingleChildRenderObjectWidget {
  const _Still({required this.scrolling, required this.pixelRatio, required this.active, required super.child});

  final ValueNotifier<bool>? scrolling;
  final double pixelRatio;
  final bool active;

  @override
  RenderObject createRenderObject(BuildContext context) => RenderScrollStill(scrolling, pixelRatio, active);

  @override
  void updateRenderObject(BuildContext context, RenderScrollStill object) => object
    ..scrolling = scrolling
    ..pixelRatio = pixelRatio
    ..active = active;
}

@visibleForTesting
class RenderScrollStill extends RenderProxyBox {
  RenderScrollStill(this._scrolling, this._pixelRatio, this._active);

  // Shadows and tilted cards reach a little outside their box.
  static const _margin = 20.0;
  static const _rest = Duration(milliseconds: 500);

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

  // Off while the page is kept built behind another one.
  bool _active;
  set active(bool value) {
    if (value == _active) return;
    _active = value;
    if (!value) {
      _timer?.cancel();
    } else if (_picture == null) {
      _plan();
    }
  }

  ui.Image? _picture;
  // The parts of the child that can be redrawn without this object hearing of it.
  List<(ContainerLayer, Layer?, Layer?, Offset?)> _parts = const [];
  Timer? _timer;
  bool _shown = false;
  int _tries = 0;
  DateTime _made = DateTime(0);
  Duration _wait = _rest;

  /// Whether the picture stands in for the child right now.
  bool get shown => _shown;
  bool get ready => _picture != null;

  bool get _busy => _scrolling?.value ?? false;

  // Reached whenever something in the child looks different, also while it is out of sight.
  @override
  void markNeedsPaint() {
    _drop();
    super.markNeedsPaint();
    if (attached && !_busy) _plan();
  }

  // The child is as it was, only the way it is drawn differs.
  void _redraw() => super.markNeedsPaint();

  void _moved() {
    if (_busy) {
      if (_picture == null || _shown) return;
      if (_outdated) return _drop();
      _shown = true;
      _redraw();
    } else if (_shown) {
      // What is out of sight can stay a picture, so that stopping costs no more than what is seen.
      if (!_inView) return;
      _shown = false;
      _redraw();
    } else if (_picture == null) {
      _plan();
    }
  }

  bool get _outdated => _parts.any((part) {
        final (layer, first, last, offset) = part;
        return layer.firstChild != first ||
            layer.lastChild != last ||
            (layer is OffsetLayer && layer.offset != offset);
      });

  bool get _inView {
    final view = RenderAbstractViewport.maybeOf(this);
    if (view is! RenderBox || !hasSize || !(view as RenderBox).hasSize) return true;
    final seen = (Offset.zero & (view as RenderBox).size).inflate(120);
    return MatrixUtils.transformRect(getTransformTo(view), _area).overlaps(seen);
  }

  void _plan([Duration? after]) {
    _timer?.cancel();
    if (!_active) return;
    _timer = Timer(after ?? _wait, () {
      final now = DateTime.now();
      if (now.isBefore(_nextTurn)) return _plan(_nextTurn.difference(now));
      // With a frame on its way things may still be out of place. The last one has to be on screen
      // as well, because making a picture takes parts of it apart.
      final frames = SchedulerBinding.instance;
      if (frames.hasScheduledFrame || !frames.framesEnabled) return _plan(const Duration(milliseconds: 150));
      _nextTurn = now.add(const Duration(milliseconds: 90));
      _take();
    });
  }

  void _drop() {
    if (_picture == null) return;
    // Something that keeps moving is not worth a new picture every time.
    final lived = DateTime.now().difference(_made);
    _wait = lived < const Duration(seconds: 4) && _wait < const Duration(seconds: 30) ? _wait * 2 : _rest;
    _forget();
  }

  void _forget() {
    _picture?.dispose();
    _picture = null;
    _parts = const [];
    _shown = false;
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _scrolling?.addListener(_moved);
    _plan();
  }

  @override
  void detach() {
    _scrolling?.removeListener(_moved);
    _timer?.cancel();
    _forget();
    super.detach();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _forget();
    super.dispose();
  }

  Rect get _area => (Offset.zero & size).inflate(_margin);

  void _take() {
    if (!attached || !_active || _busy || _picture != null || !hasSize || size.isEmpty) return;
    if (_tries < 6 && _loading) {
      _tries++;
      return _plan();
    }
    _tries = 0;
    final layer = OffsetLayer();
    final context = PaintingContext(layer, _area);
    super.paint(context, Offset.zero);
    // ignore: invalid_use_of_protected_member
    context.stopRecordingIfNeeded();
    if (layer.supportsRasterization()) {
      _picture = layer.toImageSync(_area, pixelRatio: _pixelRatio);
      _made = DateTime.now();
      _note();
    }
    layer.dispose();
    // The picture borrowed layers of the child. Painting again puts them back on screen.
    _redraw();
  }

  bool get _loading {
    var found = false;
    void visit(RenderObject object) {
      if (found) return;
      if (object is RenderImage && object.image == null) found = true;
      object.visitChildren(visit);
    }

    visitChildren(visit);
    return found;
  }

  void _note() {
    final parts = <(ContainerLayer, Layer?, Layer?, Offset?)>[];
    void visit(RenderObject object) {
      // ignore: invalid_use_of_protected_member
      final layer = object.isRepaintBoundary ? object.layer : null;
      if (layer != null) {
        parts.add((layer, layer.firstChild, layer.lastChild, layer is OffsetLayer ? layer.offset : null));
      }
      object.visitChildren(visit);
    }

    visitChildren(visit);
    _parts = parts;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final picture = _picture;
    if (size.isEmpty) return;
    if (picture != null && _shown) {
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
  }
}
