import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../catalog/essentials.dart';
import '../catalog/programs.dart';
import '../l10n/l10n.dart';
import '../models/exercise.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/body_map.dart';
import '../widgets/dialogs.dart';
import '../widgets/essentials.dart';
import '../widgets/exercise_media.dart';
import '../widgets/exercise_preview.dart';
import '../widgets/glass.dart';
import '../widgets/liquid_notch.dart';
import '../widgets/svg_icon.dart';
import '../widgets/ui_kit.dart';

/// A ready-made week: what is trained on which day, with muscles that trade places and exercises
/// that can be changed, before it is started and after.
class ProgramScreen extends StatelessWidget {
  const ProgramScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = kPrograms.where((p) => p.id == fit.openedProgram).firstOrNull ?? kPrograms.first;
    final gc = context.gc;
    return SafeArea(
      bottom: false,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: ScreenHeader(title: p.name, onBack: () => fit.popRoute(fallback: 'exercises')),
        ),
        Expanded(
          child: ScrollFade(
            child: ListView(
              key: PageStorageKey('program-${p.id}'),
              padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.paddingOf(context).bottom + 116),
              children: [
                _intro(context, gc, p),
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(ProgramText.swapHint,
                      style: AppTheme.f(13, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4)),
                ),
                const SizedBox(height: 12),
                for (var d = 0; d < fit.programDays(p); d++) ...[
                  _day(context, gc, p, d),
                  const SizedBox(height: 12),
                ],
                if (fit.programChanged(p))
                  GhostButton(
                    label: ProgramText.reset,
                    icon: PhosphorIconsRegular.arrowCounterClockwise,
                    onTap: () => fit.resetProgram(p),
                  ),
                if (p.note.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(p.note,
                      textAlign: TextAlign.center,
                      style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4)),
                ],
                const SizedBox(height: 20),
                if (fit.programRuns(p))
                  GhostButton(
                    key: const ValueKey('program-stop'),
                    label: ProgramText.stop,
                    icon: PhosphorIconsRegular.stop,
                    onTap: () async {
                      final ok = await askConfirm(context,
                          title: ProgramText.stop,
                          body: ProgramText.stopBody,
                          confirmLabel: ProgramText.stopConfirm,
                          danger: true);
                      if (ok) fit.stopProgram();
                    },
                  )
                else
                  _start(context, p, 'program-start-end'),
              ],
            ),
          ),
        ),
      ]),
    );
  }

  Widget _start(BuildContext context, Program p, String key) => PrimaryButton(
        key: ValueKey(key),
        label: ProgramText.start,
        onTap: () {
          HapticFeedback.mediumImpact();
          fit.startProgram(p);
          showNotchToast(context, ProgramText.started,
              subtitle: p.name, icon: PhosphorIconsFill.calendarCheck, accent: context.gc.sage);
        },
      );

  Widget _intro(BuildContext context, GymColors gc, Program p) {
    final runs = fit.programRuns(p);
    final next = fit.nextProgramDay(p);
    final muted = AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4);
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Text(p.blurb,
                style: AppTheme.f(14, weight: FontWeight.w600, color: gc.text, height: 1.4)),
          ),
          const SizedBox(width: 14),
          MiniBody(sets: fit.programMuscles(p), height: 96),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: Text(ProgramText.howOften,
                style: AppTheme.f(14, weight: FontWeight.w700, color: gc.text)),
          ),
          SegToggle([
            for (final n in p.weeks.keys)
              SegOption('$n', fit.programDays(p) == n, () => fit.setProgramDays(p, n)),
          ], hPad: 18),
        ]),
        const SizedBox(height: 14),
        if (runs)
          PrimaryButton(
            key: const ValueKey('program-train'),
            label: ProgramText.startDay(fit.programDayName(p, next)),
            icon: Ic.play,
            onTap: () => fit.trainProgramDay(p, next),
          )
        else ...[
          _start(context, p, 'program-start'),
          const SizedBox(height: 10),
          Text(fit.weeklyPlan.isEmpty || fit.runningProgram.isNotEmpty ? ProgramText.startHintEmpty : ProgramText.startHint,
              textAlign: TextAlign.center, style: muted),
        ],
      ]),
    );
  }

  Widget _day(BuildContext context, GymColors gc, Program p, int day) {
    final week = fit.programWeek(p);
    final weekday = fit.programWeekdays(p)[day];
    return Container(
      key: ValueKey('program-day-$day'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      decoration: BoxDecoration(color: gc.bgRaised, borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Pressable(
            onTap: () => _pickWeekday(context, gc, p, day),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(t.weekday(weekday), style: AppTheme.f(13, weight: FontWeight.w700, color: gc.accent)),
                const SizedBox(width: 5),
                Icon(PhosphorIconsBold.caretDown, size: 11, color: gc.accent),
              ]),
            ),
          ),
          const Spacer(),
          Text(ProgramText.sets(fit.programSets(p, day)),
              style: AppTheme.f(12, weight: FontWeight.w600, color: gc.textSecondary)),
          if (fit.programRuns(p)) ...[
            const SizedBox(width: 10),
            Pill(
              label: ProgramText.train,
              bg: gc.bgRaised2,
              fg: gc.text,
              vPad: 7,
              onTap: () => fit.trainProgramDay(p, day),
            ),
          ],
        ]),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (i, block) in week[day].indexed)
            _chip(
              gc,
              key: 'block-$day-${block.group}',
              label: programGroupName(block.group),
              icon: PhosphorIconsBold.arrowsLeftRight,
              strong: true,
              onTap: () => _blockSheet(context, gc, p, day, i),
            ),
          _chip(
            gc,
            key: 'block-add-$day',
            label: ProgramText.add,
            icon: PhosphorIconsBold.plus,
            onTap: () => _addSheet(context, gc, p, day),
          ),
        ]),
        if (fit.programSets(p, day) > 22) ...[
          const SizedBox(height: 10),
          Text(ProgramText.longDay,
              style: AppTheme.f(12.5, weight: FontWeight.w600, color: gc.accent, height: 1.35)),
        ],
        const SizedBox(height: 8),
        for (final e in fit.programDay(p, day)) _exercise(context, gc, e.slot, e.part, e.ex),
      ]),
    );
  }

  Widget _chip(GymColors gc,
          {required String key,
          required String label,
          required IconData icon,
          required VoidCallback onTap,
          bool strong = false}) =>
      Pressable(
        key: ValueKey(key),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: strong ? gc.bgRaised2 : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: strong ? Colors.transparent : gc.border),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(label,
                style: AppTheme.f(strong ? 15 : 13,
                    weight: strong ? FontWeight.w800 : FontWeight.w600, color: strong ? gc.text : gc.textSecondary)),
            const SizedBox(width: 7),
            Icon(icon, size: 12, color: gc.textSecondary),
          ]),
        ),
      );

  Widget _exercise(BuildContext context, GymColors gc, ProgramSlot slot, Essential part, Exercise ex) => Pressable(
        key: ValueKey('slot-${part.id}'),
        scale: 0.98,
        onTap: () => showEssentialOptions(context, part,
            hint: ProgramText.pickHint,
            current: ex,
            onPick: (now) => fit.pickEssential(part, now.id, toggle: false)),
        onLongPress: () => showExercisePreview(context, ex),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            SizedBox(width: 46, child: ExerciseMedia(ex: ex, height: 46, radius: 12, bordered: false)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(exerciseName(ex),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.f(13.5, weight: FontWeight.w700, color: gc.text, height: 1.25)),
                const SizedBox(height: 1),
                Text(part.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.f(11.5, weight: FontWeight.w500, color: gc.textSecondary)),
              ]),
            ),
            const SizedBox(width: 10),
            Text(fit.programDose(slot, ex),
                style: AppTheme.f(12.5, weight: FontWeight.w700, color: gc.textSecondary)),
            const SizedBox(width: 8),
            Icon(PhosphorIconsBold.caretRight, size: 12, color: gc.textTertiary),
          ]),
        ),
      );

  Future<void> _sheet(BuildContext context, GymColors gc, String title, String? hint, List<Widget> Function(BuildContext) body) =>
      showAppSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: gc.bgRaised,
        shape: sheetShape(gc),
        builder: (sheet) => AppSheet(children: [
          SheetTitle(title, subtitle: hint),
          const SizedBox(height: 16),
          ...body(sheet),
        ]),
      );

  void _blockSheet(BuildContext context, GymColors gc, Program p, int day, int at) {
    final group = fit.programWeek(p)[day][at].group;
    final weekdays = fit.programWeekdays(p);
    final swaps = fit.swapsFor(p, day, at);
    final moves = fit.movesFor(p, day, at);
    void act(BuildContext sheet, VoidCallback change) {
      HapticFeedback.selectionClick();
      Navigator.pop(sheet);
      change();
    }

    _sheet(context, gc, programGroupName(group), ProgramText.blockHint, (sheet) => [
          if (swaps.isNotEmpty)
            OptionGroup([
              for (final s in swaps)
                OptionItem(
                  ProgramText.swapWith(programGroupName(s.group)),
                  icon: PhosphorIconsRegular.arrowsLeftRight,
                  detail: '${t.weekday(weekdays[s.day])} · ${fit.programDayName(p, s.day)}',
                  onTap: () => act(sheet, () => fit.swapBlocks(p, (day, at), (s.day, s.at))),
                ),
            ]),
          if (moves.isNotEmpty) ...[
            const SizedBox(height: 12),
            OptionGroup([
              for (final to in moves)
                OptionItem(
                  ProgramText.moveTo(t.weekday(weekdays[to])),
                  icon: PhosphorIconsRegular.arrowRight,
                  detail: fit.programDayName(p, to),
                  onTap: () => act(sheet, () => fit.moveBlock(p, day, at, to)),
                ),
            ]),
          ],
          if (fit.programWeek(p)[day].length > 1) ...[
            const SizedBox(height: 12),
            OptionGroup([
              OptionItem(ProgramText.takeOut,
                  icon: PhosphorIconsRegular.minusCircle,
                  danger: true,
                  onTap: () => act(sheet, () => fit.removeBlock(p, day, at))),
            ]),
          ],
        ]);
  }

  void _addSheet(BuildContext context, GymColors gc, Program p, int day) => _sheet(
        context,
        gc,
        ProgramText.addTitle,
        null,
        (sheet) => [
          OptionGroup([
            for (final g in fit.addable(p, day))
              OptionItem(programGroupName(g), icon: PhosphorIconsRegular.plus, onTap: () {
                HapticFeedback.selectionClick();
                Navigator.pop(sheet);
                fit.addBlock(p, day, g);
              }),
          ]),
        ],
      );

  void _pickWeekday(BuildContext context, GymColors gc, Program p, int day) {
    final weekdays = fit.programWeekdays(p);
    _sheet(context, gc, ProgramText.weekdayTitle, fit.programDayName(p, day), (sheet) => [
          OptionGroup([
            for (var w = 1; w <= 7; w++)
              OptionItem(
                t.weekday(w),
                selected: weekdays[day] == w,
                detail: weekdays[day] != w && weekdays.contains(w)
                    ? ProgramText.swapWith(fit.programDayName(p, weekdays.indexOf(w)))
                    : null,
                onTap: () {
                  HapticFeedback.selectionClick();
                  Navigator.pop(sheet);
                  if (weekdays[day] != w) fit.setProgramWeekday(p, day, w);
                },
              ),
          ]),
        ]);
  }
}
