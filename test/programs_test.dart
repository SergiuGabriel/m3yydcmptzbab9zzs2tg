import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/catalog/essentials.dart';
import 'package:gymmane/catalog/exercise_catalog.dart';
import 'package:gymmane/catalog/programs.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/screens/exercises_screen.dart';
import 'package:gymmane/screens/program_screen.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/essentials.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> reset() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    fit.onboarded = true;
    fit.startCountdown = false;
    fit.pendingAwards.clear();
  }

  final boys = kPrograms.firstWhere((p) => p.id == 'boys-muscle');
  final girls = kPrograms.firstWhere((p) => p.id == 'girls-muscle');
  final fitness = kPrograms.firstWhere((p) => p.id == 'girls-fit');

  List<String> names(Program p) => [for (var d = 0; d < fit.programDays(p); d++) fit.programDayName(p, d)];
  List<Routine> routines(Program p) => [for (var d = 0; d < fit.programDays(p); d++) fit.programRoutine(p, d)!];

  // Everything a program shows must be what its routines hold, and what the week points at.
  void expectInStep(Program p) {
    final rs = routines(p);
    for (final (d, r) in rs.indexed) {
      expect(r.exerciseIds, fit.programDay(p, d).map((e) => e.ex.id), reason: '${p.id} day $d');
      expect(r.name, fit.programDayName(p, d));
      expect(fit.weeklyPlan[fit.programWeekdays(p)[d]], r.id);
      for (final s in r.exerciseIds) {
        expect(r.plan[s], isNotEmpty, reason: s);
      }
    }
    expect(fit.weeklyPlan.length, rs.length);
    expect(fit.activeRoutines.map((r) => r.id).toSet(), rs.map((r) => r.id).toSet());
  }

  test('programs only use parts and exercises that exist', () {
    final all = {for (final e in kExercises) e.id: e};
    final parts = {for (final e in [...kEssentials.values.expand((l) => l), ...kProgramParts]) e.id: e};
    for (final part in kProgramParts) {
      for (final id in part.options) {
        expect(all, contains(id), reason: part.id);
        expect(all[id]!.art, isNotEmpty, reason: id);
      }
    }
    for (final p in kPrograms) {
      expect(all, contains(p.face));
      expect(p.weeks, contains(p.usual));
      for (final MapEntry(key: n, value: week) in p.weeks.entries) {
        expect(week.length, n, reason: p.id);
        expect(kProgramWeekdays[n]!.length, n);
        for (final day in week) {
          expect(day.map((b) => b.group).toSet().length, day.length, reason: '${p.id} has a muscle twice on one day');
          for (final block in day) {
            expect(kProgramGroups, contains(block.group));
            for (final s in block.slots) {
              expect(parts, contains(s.part), reason: p.id);
              if (s.first.isNotEmpty) expect(parts[s.part]!.options, contains(s.first));
            }
          }
          final sets = day.expand((b) => b.slots).fold(0, (n, s) => n + s.sets);
          expect(sets, inInclusiveRange(9, 20), reason: p.id);
        }
      }
    }
  });

  group('state', () {
    setUp(reset);

    test('the weeks do what their names promise', () {
      final b = fit.programMuscles(boys), g = fit.programMuscles(girls);
      for (final m in ['chest', 'back', 'shoulders', 'biceps', 'triceps']) {
        expect(b[m], greaterThanOrEqualTo(9), reason: m);
      }
      expect(g['glutes'], greaterThan(12));
      expect(g['glutes'], greaterThan(b['glutes']! * 1.5));
      expect(g['chest'], lessThan(b['chest']!));
      for (var d = 0; d < 3; d++) {
        expect(fit.programDay(fitness, d).last.part.id, 'cardio');
      }
    });

    test('swaps of the same size are offered first', () {
      expect(fit.swapsFor(boys, 0, 1).map((s) => s.group).first, 'biceps');
      expect(fit.swapsFor(boys, 0, 1).map((s) => s.group).last, 'Legs');
      expect(fit.swapsFor(boys, 0, 1).length, 5);
    });

    test('chest goes with biceps when triceps is swapped, and the arms change days', () {
      expect(names(boys).take(2), ['Chest + Triceps', 'Back + Biceps']);
      final swap = fit.swapsFor(boys, 0, 1).firstWhere((s) => s.group == 'biceps');
      fit.swapBlocks(boys, (0, 1), (swap.day, swap.at));
      expect(names(boys).take(2), ['Chest + Biceps', 'Back + Triceps']);
      expect(fit.programDay(boys, 0).map((e) => e.ex.primary).toSet(), {'chest', 'biceps'});
      expect(fit.programDay(boys, 1).map((e) => e.ex.primary).toSet(), {'back', 'triceps'});
      fit.startProgram(boys);
      expectInStep(boys);
      fit.resetProgram(boys);
      expect(names(boys).take(2), ['Chest + Triceps', 'Back + Biceps']);
      expectInStep(boys);
    });

    for (final p in kPrograms) {
      test('${p.id} stays in step through every kind of change', () {
        fit.startProgram(p);
        expectInStep(p);
        for (final n in p.weeks.keys) {
          fit.setProgramDays(p, n);
          expectInStep(p);
          final swap = fit.swapsFor(p, 0, 0).firstOrNull;
          if (swap != null) fit.swapBlocks(p, (0, 0), (swap.day, swap.at));
          expectInStep(p);
          final move = fit.movesFor(p, 0, 0).firstOrNull;
          if (move != null) fit.moveBlock(p, 0, 0, move);
          expectInStep(p);
          fit.addBlock(p, 1, fit.addable(p, 1).first);
          expectInStep(p);
          fit.removeBlock(p, 1, 0);
          expectInStep(p);
          fit.setProgramWeekday(p, 0, 7);
          expect(fit.programWeekdays(p).first, 7);
          fit.setProgramWeekday(p, 1, 7);
          expect(fit.programWeekdays(p)[1], 7);
          expectInStep(p);
          for (final e in [for (var d = 0; d < n; d++) ...fit.programDay(p, d)]) {
            final other = e.part.options.lastWhere((id) => id != e.ex.id);
            fit.pickEssential(e.part, other, toggle: false);
          }
          expectInStep(p);
        }
      });
    }

    test('what was set by hand in a routine survives', () {
      fit.startProgram(boys);
      final r = routines(boys).first;
      final bench = r.exerciseIds.first;
      fit.setPlannedSets(r.id, bench, const [PlannedSet(reps: 5, weightKg: 60)]);
      fit.addRoutineSlot(r.id, 'running');
      fit.renameRoutine(r.id, 'Monday madness');
      fit.assignRoutineToDay(6, r.id);
      fit.weeklyPlan.remove(1);
      fit.swapBlocks(boys, (0, 1), (1, 1));
      expect(r.name, 'Monday madness');
      expect(r.exerciseIds.last, 'running');
      expect(r.plan[bench]!.single.weightKg, 60);
      expect(fit.programWeekdays(boys).first, 6);
      expect(fit.weeklyPlan[1], isNull);
      fit.swapBlocks(boys, (0, 0), (2, 0));
      expect(routines(boys)[2].plan[bench]!.single.weightKg, 60, reason: 'the sets move with the muscle');
    });

    test('the week from before is kept and comes back', () {
      final mine = fit.createRoutine('Mine');
      fit.assignRoutineToDay(2, mine);
      fit.startProgram(girls);
      expect(fit.weeklyPlan.values, isNot(contains(mine)));
      fit.startProgram(boys);
      expect(fit.programRuns(girls), isFalse);
      expect(fit.weeklyPlan.length, 4);
      fit.stopProgram();
      expect(fit.weeklyPlan, {2: mine});
      expect(fit.savedPlans.length, 1);
      expect(fit.activeRoutines.single.id, mine);
    });

    test('is saved and restored', () {
      fit.swapBlocks(boys, (0, 1), (1, 1));
      fit.setProgramDays(fitness, 4);
      fit.startProgram(boys);
      final saved = fit.exportJson();
      final before = routines(boys).map((r) => r.id).toList();
      fit.resetAllData();
      expect(fit.programRuns(boys), isFalse);
      expect(names(boys).first, 'Chest + Triceps');
      expect(fit.importJson(saved), isTrue);
      expect(routines(boys).map((r) => r.id), before);
      expect(names(boys).first, 'Chest + Biceps');
      expect(fit.programDays(fitness), 4);
      expectInStep(boys);
    });

    test('cardio is planned in minutes', () {
      fit.startProgram(fitness);
      final r = routines(fitness).first;
      expect(r.plan['treadmill-incline-walk']!.single.sec, 1200);
      fit.trainProgramDay(fitness, 0);
      final walk = fit.session!.exercises.last;
      expect((walk.id, walk.sets.length, walk.sets.single.sec), ('treadmill-incline-walk', 1, 1200));
      fit.discardSession();
    });

    test('a change after the workout reaches the program', () {
      fit.startProgram(boys);
      fit.trainProgramDay(boys, 0);
      for (final e in fit.session!.exercises) {
        for (final s in e.sets) {
          s.done = true;
        }
      }
      fit.finishSession();
      final review = fit.essentialsToReview;
      expect(review.length, 5);
      final fly = review.firstWhere((r) => r.part.id == 'chest-fly').part;
      fit.changeEssentialAfter(fly, fly.options[1]);
      expect(routines(boys).first.exerciseIds, contains(fly.options[1]));
      expect(routines(boys).first.exerciseIds, isNot(contains(fly.options[0])));
      fit.saveAndExit();
      expectInStep(boys);
    });
  });

  Future<void> settle(WidgetTester tester, [int n = 10]) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
  }

  Future<void> start(WidgetTester tester, {Size size = const Size(440, 894), double text = 1}) async {
    await tester.runAsync(reset);
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(tester.view.reset);
    tester.platformDispatcher
      ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true)
      ..textScaleFactorTestValue = text;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(const GymManeApp());
    ExercisesScreen.open();
    await settle(tester);
  }

  testWidgets('swap triceps for biceps by hand, change an exercise, start the week', (tester) async {
    await start(tester);
    await tester.tap(find.byKey(const ValueKey('program-boys-muscle')));
    await settle(tester);
    expect(find.byType(ProgramScreen), findsOneWidget);

    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await settle(tester, 2);
      await tester.tap(f);
      await settle(tester);
    }

    await tap(find.byKey(const ValueKey('block-0-triceps')));
    await tap(find.text('Swap with Biceps'));
    expect(find.byKey(const ValueKey('block-0-biceps')), findsOneWidget);
    expect(find.byKey(const ValueKey('block-1-triceps')), findsOneWidget);

    await tap(find.byKey(const ValueKey('slot-chest-mid')));
    await tap(find.text('Push-up').last);
    expect(fit.programDay(boys, 0).first.ex.name, 'Push-up');

    final top = find.byKey(const ValueKey('program-start'));
    await tester.dragUntilVisible(top, find.byType(ProgramScreen), const Offset(0, 200));
    await tap(top);
    expect(fit.programRuns(boys), isTrue);
    expectInStep(boys);
    // Messages come down over the top of the page, so the button is pressed where the page starts.
    await tester.drag(find.byType(ProgramScreen), const Offset(0, 500));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('program-train')));
    await settle(tester);
    expect(fit.route, 'session');
    fit.discardSession();
    await settle(tester, 30);
  });

  testWidgets('every program fits small screens and large text', (tester) async {
    for (final (size, text) in [(const Size(320, 568), 1.0), (const Size(440, 894), 1.3)]) {
      await start(tester, size: size, text: text);
      expect(tester.takeException(), isNull);
      for (final p in kPrograms) {
        fit.openProgram(p.id);
        await settle(tester);
        for (var i = 0; i < 12; i++) {
          await tester.drag(find.byType(ProgramScreen), const Offset(0, -320), warnIfMissed: false);
          await tester.pump();
        }
        expect(tester.takeException(), isNull, reason: p.id);
        fit.popRoute();
        await settle(tester, 4);
      }
    }
  });

  testWidgets('the exercises can still be opened by muscle below the programs', (tester) async {
    await start(tester, size: const Size(320, 568));
    await tester.dragUntilVisible(
        find.text('Chest'), find.byKey(const PageStorageKey('exercise-groups')), const Offset(0, -80));
    await Scrollable.ensureVisible(tester.element(find.text('Chest')), alignment: 0.5);
    await tester.pump();
    await tester.tap(find.text('Chest'));
    await settle(tester);
    expect(find.byType(EssentialsList), findsOneWidget);
  });
}
