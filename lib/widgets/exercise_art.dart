import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_drawing/path_drawing.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../catalog/exercise_catalog.dart' show kSportIcons;
import '../theme/app_colors.dart';

IconData? sportIcon(String id) => switch (kSportIcons[id]) {
      'soccerBall' => PhosphorIconsRegular.soccerBall,
      'basketball' => PhosphorIconsRegular.basketball,
      'volleyball' => PhosphorIconsRegular.volleyball,
      'tennisBall' => PhosphorIconsRegular.tennisBall,
      'racquet' => PhosphorIconsRegular.racquet,
      'pingPong' => PhosphorIconsRegular.pingPong,
      'personSimpleThrow' => PhosphorIconsRegular.personSimpleThrow,
      'football' => PhosphorIconsRegular.football,
      'boxingGlove' => PhosphorIconsRegular.boxingGlove,
      'handFist' => PhosphorIconsRegular.handFist,
      'mountains' => PhosphorIconsRegular.mountains,
      'personSimpleSki' => PhosphorIconsRegular.personSimpleSki,
      'waves' => PhosphorIconsRegular.waves,
      'musicNotes' => PhosphorIconsRegular.musicNotes,
      'golf' => PhosphorIconsRegular.golf,
      _ => null,
    };

class ExerciseArtData {
  const ExerciseArtData(this.frames, this.bounds);
  final List<Path> frames;
  final Rect bounds;
}

const _cacheLimit = 32;
final _cache = <String, ExerciseArtData>{};
final _pending = <String, Future<ExerciseArtData>>{};

Future<ExerciseArtData> loadExerciseArt(String slug, {bool still = false}) {
  final key = still ? '$slug#still' : slug;
  final hit = _cache.remove(key) ?? (still ? _cache[slug] : null);
  if (hit != null) {
    _cache[key] = hit;
    return SynchronousFuture(hit);
  }
  return _pending.putIfAbsent(key, () async {
    try {
      final raw = await rootBundle.loadString('assets/art/$slug.txt');
      final lines = [
        for (final d in raw.split('\n'))
          if (d.trim().isNotEmpty) d.trim(),
      ];
      final frames = <Path>[];
      for (final d in still ? lines.take(1) : lines) {
        // One drawing at a time, so opening an exercise never holds up the screen.
        if (frames.isNotEmpty) await Future<void>.delayed(Duration.zero);
        frames.add(parseSvgPathData(d)..fillType = PathFillType.evenOdd);
      }
      if (frames.isEmpty) throw StateError('sin frames');
      var bounds = frames.first.getBounds();
      for (final f in frames.skip(1)) {
        bounds = bounds.expandToInclude(f.getBounds());
      }
      final data = ExerciseArtData(frames, bounds);
      _cache[key] = data;
      if (_cache.length > _cacheLimit) _cache.remove(_cache.keys.first);
      return data;
    } finally {
      _pending.remove(key);
    }
  });
}

const _stillLimit = 24;
final _stills = <(ExerciseArtData, int, int, int, Color), ui.Image>{};

ui.Image _still(ExerciseArtData art, int frame, Size size, double dpr, Color color) {
  final w = (size.width * dpr).round();
  final h = (size.height * dpr).round();
  final key = (art, frame, w, h, color);
  final hit = _stills.remove(key);
  if (hit != null) return _stills[key] = hit;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(dpr);
  _paintFrame(canvas, size, art, frame, color);
  final picture = recorder.endRecording();
  final image = picture.toImageSync(w, h);
  picture.dispose();
  _stills[key] = image;
  if (_stills.length > _stillLimit) _stills.remove(_stills.keys.first)?.dispose();
  return image;
}

class ExerciseArt extends StatefulWidget {
  const ExerciseArt({
    super.key,
    required this.slug,
    this.height = 210,
    this.radius = 20,
    this.live = false,
    this.bordered = true,
    this.loops,
    this.icon,
  });

  final String slug;
  final IconData? icon;
  final double height;
  final double radius;
  final bool live;
  final bool bordered;
  final int? loops;

  @override
  State<ExerciseArt> createState() => _ExerciseArtState();
}

class _ExerciseArtState extends State<ExerciseArt> {
  static const _cycle = Duration(milliseconds: 1560);

  ExerciseArtData? _art;
  bool _failed = false;

  // The drawing holds still between poses, so it is changed by a timer and drawn once per pose
  // instead of on every frame.
  Timer? _timer;
  int _step = 0;

  @override
  void initState() {
    super.initState();
    if (widget.live) _fetch();
  }

  @override
  void didUpdateWidget(ExerciseArt old) {
    super.didUpdateWidget(old);
    if (old.slug != widget.slug) {
      _stop();
      _art = null;
      _failed = false;
      if (widget.live) _fetch();
    } else if (old.live != widget.live || old.loops != widget.loops) {
      _stop();
      if (widget.live && _art == null) {
        _fetch();
      } else {
        _play();
      }
    }
  }

  Future<void> _fetch() async {
    if (widget.slug.isEmpty) return;
    final slug = widget.slug;
    try {
      final data = await loadExerciseArt(slug);
      if (!mounted || slug != widget.slug) return;
      setState(() => _art = data);
      _play();
    } catch (_) {
      if (mounted && slug == widget.slug) setState(() => _failed = true);
    }
  }

  int get _steps => math.max(1, ((_art?.frames.length ?? 1) - 1) * 2);

  int get _frame {
    final n = _art?.frames.length ?? 1;
    final at = _step % _steps;
    return at < n ? at : _steps - at;
  }

  void _play() {
    if (!widget.live || _steps < 2 || _timer != null) return;
    _timer = Timer.periodic(_cycle ~/ _steps, (_) {
      if (!mounted || !TickerMode.valuesOf(context).enabled) return;
      setState(() => _step++);
      if (widget.loops case final loops? when _step >= loops * _steps) _stop();
    });
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    _step = 0;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final art = _art;
    Widget child;
    if (widget.slug.isEmpty || _failed) {
      child = _fallback(gc, widget.height);
    } else if (art == null || !widget.live) {
      child = Image.asset(
        'assets/thumb/${widget.slug}.webp',
        width: double.infinity,
        height: widget.height,
        fit: BoxFit.contain,
        color: gc.text,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => _fallback(gc, widget.height),
      );
    } else {
      child = RepaintBoundary(
        child: LayoutBuilder(builder: (context, box) {
          final size = box.biggest;
          if (!size.isFinite || size.isEmpty) return const SizedBox.shrink();
          return RawImage(
            image: _still(art, _frame, size, MediaQuery.devicePixelRatioOf(context), gc.text).clone(),
            width: size.width,
            height: size.height,
          );
        }),
      );
    }

    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        color: gc.bgRaised2,
        borderRadius: BorderRadius.circular(widget.radius),
        border: widget.bordered ? Border.all(color: gc.border) : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }

  Widget _fallback(GymColors gc, double height) => Center(
        child: Icon(widget.icon ?? PhosphorIconsRegular.barbell,
            size: height * (widget.icon == null ? 0.32 : 0.4), color: widget.icon == null ? gc.textTertiary : gc.textSecondary),
      );
}

void _paintFrame(Canvas canvas, Size size, ExerciseArtData art, int frame, Color color) {
  final b = art.bounds;
  if (b.isEmpty || size.isEmpty) return;
  final pad = size.shortestSide * 0.07;
  final scale = math.min((size.width - pad * 2) / b.width, (size.height - pad * 2) / b.height);
  if (scale <= 0) return;
  canvas
    ..save()
    ..translate(size.width / 2, size.height / 2)
    ..scale(scale)
    ..translate(-b.center.dx, -b.center.dy)
    ..drawPath(art.frames[frame], Paint()..color = color)
    ..restore();
}
