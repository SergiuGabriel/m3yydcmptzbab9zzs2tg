import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../catalog/essentials.dart';
import '../l10n/l10n.dart';
import '../models/exercise.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'exercise_media.dart';
import 'exercise_preview.dart';
import 'glass.dart';
import 'svg_icon.dart';
import 'ui_kit.dart';

/// Everything a workout for [group] has to cover, each part with a few exercises to choose from.
class EssentialsList extends StatefulWidget {
  const EssentialsList({super.key, required this.group, required this.controller, required this.top});

  final String group;
  final ScrollController controller;
  final double top;

  @override
  State<EssentialsList> createState() => _EssentialsListState();
}

class _EssentialsListState extends State<EssentialsList> {
  final _keys = <String, GlobalKey>{};
  final _ready = <String, (Object, Widget)>{};

  // How far below the screen parts are built. It starts with only what is seen, so that the page
  // opens at once, and grows a little at a time until everything is there.
  double _ahead = 0;
  Timer? _grow;

  @override
  void initState() {
    super.initState();
    _grow = Timer(const Duration(milliseconds: 420), () {
      _grow = Timer.periodic(const Duration(milliseconds: 110), (timer) {
        setState(() => _ahead += 300);
        if (_ahead >= 2700) timer.cancel();
      });
    });
  }

  @override
  void dispose() {
    _grow?.cancel();
    super.dispose();
  }

  // A part is only made again when something in it is different.
  Widget _kept(GymColors gc, int n, Essential part) {
    final now = Object.hash(fit.essentialPick(part)?.id, gc, MediaQuery.textScalerOf(context), appLanguage,
        fit.exerciseMedia.length, fit.archived.length);
    if (_ready[part.id] case (final was, final done) when was == now) return done;
    final made = _part(gc, n, part);
    _ready[part.id] = (now, made);
    return made;
  }

  // What the workout needs comes first, what may be added after it.
  List<Essential> get _parts => [
        for (final extra in [false, true])
          for (final e in kEssentials[widget.group] ?? const <Essential>[])
            if (e.extra == extra) e,
      ];

  EssentialAdvice get _advice => kEssentialAdvice[widget.group]!;

  void _pick(Essential part, Exercise ex) {
    HapticFeedback.selectionClick();
    final first = fit.essentialPick(part) == null;
    fit.pickEssential(part, ex.id);
    if (!first) return;
    if (part.extra) return;
    // On to the next part that still needs a choice, and to the start once there is none.
    final next = _parts.where((e) => !e.extra && fit.essentialPick(e) == null).firstOrNull;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final there = _keys[next?.id ?? 'end']?.currentContext;
      if (!mounted || there == null) return;
      Scrollable.ensureVisible(there,
          alignment: 0.3, duration: const Duration(milliseconds: 420), curve: Curves.easeInOutCubic);
    });
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final needed = [for (final e in _parts) if (!e.extra) e];
    final extras = [for (final e in _parts) if (e.extra) e];
    final chosen = fit.essentialsChosen(widget.group);
    Widget keyed(int n, Essential part) => KeyedSubtree(
          key: _keys.putIfAbsent(part.id, GlobalKey.new),
          child: _kept(gc, n, part),
        );
    return ListView(
      key: PageStorageKey('exercise-essentials-${widget.group}'),
      controller: widget.controller,
      padding: EdgeInsets.fromLTRB(0, widget.top + 2, 0, 116),
      cacheExtent: _ahead,
      children: [
        Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: _intro(gc, chosen)),
        for (final (i, part) in needed.indexed) keyed(i + 1, part),
        Padding(
          key: _keys.putIfAbsent('end', GlobalKey.new),
          padding: const EdgeInsets.fromLTRB(20, 30, 20, 0),
          child: _start(gc, chosen, extras.isNotEmpty),
        ),
        if (extras.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 38, 24, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(EssentialText.extras,
                  style: AppTheme.f(22, weight: FontWeight.w800, color: gc.text, letterSpacing: -0.4)),
              const SizedBox(height: 4),
              Text(EssentialText.extrasHint,
                  style: AppTheme.f(13, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4)),
            ]),
          ),
          for (final part in extras) keyed(0, part),
        ],
      ],
    );
  }

  Widget _intro(GymColors gc, int chosen) {
    final advice = _advice;
    final done = chosen >= advice.count;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Text(done ? EssentialText.ready(widget.group) : EssentialText.title(advice.count),
                style: AppTheme.f(19, weight: FontWeight.w800, color: gc.text, letterSpacing: -0.3, height: 1.2)),
          ),
          const SizedBox(width: 10),
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(done ? '$chosen' : '$chosen/${advice.count}',
                style: AppTheme.f(13, weight: FontWeight.w700, color: done ? gc.sage : gc.textSecondary)),
          ),
        ]),
        const SizedBox(height: 5),
        Text(
            done
                ? '${EssentialText.amount(chosen, fit.essentialSets(widget.group))} '
                    '${chosen > advice.count ? EssentialText.plenty : EssentialText.right}'
                : '${advice.why} ${EssentialText.newcomer(advice.easy)}',
            style: AppTheme.f(13, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4)),
        const SizedBox(height: 12),
        Row(children: [
          for (var i = 0; i < advice.count; i++) ...[
            if (i > 0) const SizedBox(width: 5),
            Expanded(
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  color: i < chosen ? gc.accent : gc.bgRaised2,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ],
        ]),
        const SizedBox(height: 14),
        if (done)
          PrimaryButton(
              key: const ValueKey('essentials-start-top'),
              label: t.startWorkout,
              icon: Ic.play,
              height: 48,
              onTap: () => fit.startEssentials(widget.group))
        else
          GhostButton(
              key: const ValueKey('essentials-fill'),
              label: EssentialText.fill,
              icon: PhosphorIconsRegular.magicWand,
              onTap: () {
                HapticFeedback.selectionClick();
                fit.fillEssentials(widget.group);
              }),
      ]),
    );
  }

  Widget _start(GymColors gc, int chosen, bool extras) {
    final group = widget.group;
    final left = _advice.count - chosen;
    final saved = fit.essentialRoutine(group);
    final muted = AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Opacity(
        opacity: chosen == 0 ? 0.45 : 1,
        child: PrimaryButton(
          key: const ValueKey('essentials-start'),
          label: chosen == 0 ? EssentialText.choose(_advice.count) : t.startWorkout,
          icon: chosen == 0 ? null : Ic.play,
          onTap: chosen == 0 ? null : () => fit.startEssentials(group),
        ),
      ),
      if (chosen > 0) ...[
        const SizedBox(height: 10),
        Text(
            left > 0
                ? (chosen >= _advice.easy ? EssentialText.enoughForNow(left) : EssentialText.more(left))
                : saved == null
                    ? EssentialText.willSave(essentialsName(group))
                    : EssentialText.saved(fit.routineTitle(saved)),
            textAlign: TextAlign.center,
            style: muted),
      ],
      const SizedBox(height: 10),
      Text(extras ? EssentialText.oftenExtra : EssentialText.oftenSets, textAlign: TextAlign.center, style: muted),
    ]);
  }

  Widget _part(GymColors gc, int n, Essential part) {
    final picked = fit.essentialPick(part);
    final options = fit.essentialOptions(part);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 20, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Expanded(child: SectionLabel(n == 0 ? part.move : '$n. ${part.move}')),
            const SizedBox(width: 10),
            Text(fit.essentialDose(part, picked ?? options.firstOrNull),
                style: AppTheme.f(12, weight: FontWeight.w700, color: gc.textSecondary)),
          ]),
          const SizedBox(height: 4),
          Text(part.title,
              style: AppTheme.f(18, weight: FontWeight.w800, color: gc.text, letterSpacing: -0.2, height: 1.2)),
          const SizedBox(height: 3),
          Text(part.why, style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4)),
        ]),
      ),
      const SizedBox(height: 12),
      SizedBox(
        height: 134 + MediaQuery.textScalerOf(context).scale(50),
        child: ListView.separated(
          key: PageStorageKey('essential-${part.id}'),
          scrollDirection: Axis.horizontal,
          cacheExtent: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: options.length,
          separatorBuilder: (_, _) => const SizedBox(width: 10),
          itemBuilder: (context, i) => EssentialOption(
            ex: options[i],
            on: options[i].id == picked?.id,
            onTap: () => _pick(part, options[i]),
          ),
        ),
      ),
    ]);
  }
}

class EssentialOption extends StatelessWidget {
  const EssentialOption({super.key, required this.ex, required this.on, required this.onTap});

  final Exercise ex;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Semantics(
      button: true,
      selected: on,
      child: Pressable(
        scale: 0.97,
        onTap: onTap,
        onLongPress: () => showExercisePreview(context, ex),
        child: Container(
          width: 142,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: on ? Color.alphaBlend(gc.accentSoft, gc.bgRaised) : gc.bgRaised,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: on ? gc.accent : Colors.transparent, width: 1.6),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Stack(children: [
              ExerciseMedia(ex: ex, height: 100, radius: 16, bordered: false),
              PositionedDirectional(
                top: 6,
                end: 6,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: on ? gc.accent : gc.bgRaised.withValues(alpha: 0.7),
                    border: Border.all(color: on ? gc.accent : gc.textTertiary, width: 1.5),
                  ),
                  child: on ? Icon(PhosphorIconsBold.check, size: 13, color: gc.onEmber) : null,
                ),
              ),
              PositionedDirectional(
                bottom: 0,
                end: 0,
                child: Semantics(
                  button: true,
                  label: exerciseName(ex),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => showExercisePreview(context, ex),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(PhosphorIconsRegular.info, size: 20, color: gc.textSecondary),
                    ),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(exerciseName(ex),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.f(13, weight: FontWeight.w700, color: gc.text, height: 1.2)),
                  const Spacer(),
                  Text(t.equipment(ex.equipment),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.f(11, weight: FontWeight.w500, color: gc.textSecondary)),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Shown when a workout ends: keep what was chosen, or change it for the next time.
class EssentialsReview extends StatelessWidget {
  const EssentialsReview({super.key});

  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: fit, builder: (context, _) => _card(context, fit.essentialsToReview));

  Widget _card(BuildContext context, List<({Essential part, Exercise done, Exercise? now})> items) {
    final gc = context.gc;
    if (items.isEmpty) return const SizedBox.shrink();
    return SoftCard(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SectionLabel(EssentialText.review),
        const SizedBox(height: 4),
        Text(EssentialText.reviewHint,
            style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.35)),
        const SizedBox(height: 6),
        for (final it in items) _row(context, gc, it.part, it.done, it.now),
      ]),
    );
  }

  Widget _row(BuildContext context, GymColors gc, Essential part, Exercise done, Exercise? now) => Padding(
        key: ValueKey('review-${part.id}'),
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [
          SizedBox(width: 46, child: ExerciseMedia(ex: now ?? done, height: 46, radius: 12, bordered: false)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(exerciseName(done),
                  maxLines: now == null ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.f(13.5,
                      weight: FontWeight.w700, color: now == null ? gc.text : gc.textTertiary, height: 1.25)),
              if (now != null) ...[
                const SizedBox(height: 2),
                Text(EssentialText.nextTime(exerciseName(now)),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.f(12.5, weight: FontWeight.w700, color: gc.sage, height: 1.25)),
              ],
            ]),
          ),
          const SizedBox(width: 10),
          if (now == null) ...[
            RoundAction(
              size: 38,
              label: EssentialText.like,
              onTap: () {
                HapticFeedback.selectionClick();
                fit.likeEssential(done.id);
              },
              child: Icon(PhosphorIconsRegular.thumbsUp, size: 17, color: gc.text),
            ),
            const SizedBox(width: 8),
          ],
          Pill(
            label: EssentialText.change,
            bg: gc.bgRaised2,
            fg: gc.text,
            vPad: 10,
            onTap: () => showEssentialOptions(context, part,
                hint: EssentialText.optionsHint,
                done: done,
                current: fit.essentialPick(part),
                onPick: (ex) => fit.changeEssentialAfter(part, ex.id)),
          ),
        ]),
      );
}

Future<void> showEssentialOptions(BuildContext context, Essential part,
    {required String hint, required ValueChanged<Exercise> onPick, Exercise? current, Exercise? done}) {
  final gc = context.gc;
  return showAppSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: gc.bgRaised,
    shape: sheetShape(gc),
    builder: (sheet) => AppSheet(children: [
      SheetTitle(part.move, subtitle: hint),
      const SizedBox(height: 16),
      for (final ex in fit.essentialOptions(part))
        _option(sheet, gc, ex, on: ex.id == current?.id, justDone: ex.id == done?.id, onPick: onPick),
    ]),
  );
}

Widget _option(BuildContext sheet, GymColors gc, Exercise ex,
    {required bool on, required bool justDone, required ValueChanged<Exercise> onPick}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Semantics(
      button: true,
      selected: on,
      child: Pressable(
        scale: 0.98,
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.pop(sheet);
          onPick(ex);
        },
        onLongPress: () => showExercisePreview(sheet, ex),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: gc.bgRaised2,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: on ? gc.accent : Colors.transparent, width: 1.4),
          ),
          child: Row(children: [
            GestureDetector(
              onTap: () => showExercisePreview(sheet, ex),
              child: SizedBox(width: 52, child: ExerciseMedia(ex: ex, height: 52, radius: 12)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(exerciseName(ex),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.f(13.5, weight: FontWeight.w600, color: gc.text, height: 1.25)),
                const SizedBox(height: 2),
                Text([t.equipment(ex.equipment), if (justDone) EssentialText.justDone].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.f(11, weight: FontWeight.w500, color: gc.textSecondary)),
              ]),
            ),
            const SizedBox(width: 10),
            if (on) Icon(PhosphorIconsBold.check, size: 16, color: gc.accent),
          ]),
        ),
      ),
    ),
  );
}
