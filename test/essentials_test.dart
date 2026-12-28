import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/catalog/essentials.dart';
import 'package:gymmane/catalog/exercise_catalog.dart';
import 'package:gymmane/models/exercise.dart';
import 'package:gymmane/screens/exercises_screen.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/essentials.dart';
import 'package:gymmane/widgets/glass.dart';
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

  Future<void> settle(WidgetTester tester, [int n = 10]) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
  }

  Future<void> start(WidgetTester tester, {bool calm = true, Size? size, double text = 1}) async {
    await tester.runAsync(reset);
    if (size != null) {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = size;
      addTearDown(tester.view.reset);
    }
    tester.platformDispatcher
      ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: calm)
      ..textScaleFactorTestValue = text;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(const GymManeApp());
    ExercisesScreen.open();
    await settle(tester);
  }

  Future<void> openGroup(WidgetTester tester, String label) async {
    await tester.dragUntilVisible(
        find.text(label), find.byKey(const PageStorageKey('exercise-groups')), const Offset(0, -120));
    // Clear of the bar at the bottom, which lies over the page.
    await Scrollable.ensureVisible(tester.element(find.text(label)), alignment: 0.5);
    await tester.pump();
    await tester.tap(find.text(label));
    await settle(tester);
  }

  final chest = kEssentials['Chest']!;

  test('every part has real exercises of its own group to choose from', () {
    final all = {for (final e in kExercises) e.id: e};
    final ids = <String>{};
    for (final MapEntry(key: group, value: parts) in kEssentials.entries) {
      final muscles = {...kBodyZones[group] ?? [group], if (group == 'forearm') 'biceps'};
      final options = <String>[];
      expect(parts.length, greaterThanOrEqualTo(3), reason: group);
      for (final part in parts) {
        expect(ids.add(part.id), isTrue, reason: part.id);
        expect(part.options.length, greaterThanOrEqualTo(2), reason: part.id);
        expect(part.from, lessThanOrEqualTo(part.to), reason: part.id);
        for (final id in part.options) {
          expect(all, contains(id), reason: part.id);
          expect(muscles, contains(all[id]!.primary), reason: '${part.id}: ${all[id]!.name}');
          expect(all[id]!.art, isNotEmpty, reason: id);
        }
        options.addAll(part.options);
      }
      expect(options.toSet().length, options.length, reason: '$group offers something twice');
      if (kBodyZones[group] case final zone?) {
        expect({for (final id in options) all[id]!.primary}, containsAll(zone), reason: group);
      }
    }
  });

  test('every group says how many exercises to do, and has that many it needs', () {
    expect(kEssentialAdvice.keys.toSet(), kEssentials.keys.toSet());
    for (final MapEntry(key: group, value: advice) in kEssentialAdvice.entries) {
      expect(kEssentials[group]!.where((e) => !e.extra).length, advice.count, reason: group);
      expect(advice.easy, lessThan(advice.count), reason: group);
    }
  });

  group('choices', () {
    setUp(reset);

    void choose(int part, int option) => fit.pickEssential(chest[part], chest[part].options[option]);

    test('become a routine in the right order, with sets and reps', () {
      choose(2, 1);
      choose(0, 0);
      final r = fit.keepEssentials('Chest')!;
      expect(r.name, 'Chest essentials');
      expect(r.exerciseIds, [chest[0].options[0], chest[2].options[1]]);
      final plan = r.plan[chest[0].options[0]]!;
      expect(plan.length, 3);
      expect((plan.first.reps, plan.first.repsMax), (6, 10));
      choose(1, 0);
      expect(r.exerciseIds, [chest[0].options[0], chest[1].options[0], chest[2].options[1]]);
      expect(fit.keepEssentials('Chest'), same(r));
      expect(fit.routines.length, 1);
    });

    test('can be left to the app, which stops at the recommended number', () {
      for (final MapEntry(key: group, value: advice) in kEssentialAdvice.entries) {
        fit.fillEssentials(group);
        expect(fit.essentialsChosen(group), advice.count, reason: group);
        expect(fit.essentialSets(group), advice.count * 3, reason: group);
      }
    });

    test('what was chosen stays when the app adds the rest', () {
      choose(3, 1);
      choose(1, 2);
      fit.fillEssentials('Chest');
      expect(fit.essentialsChosen('Chest'), 3);
      expect(fit.essentialPick(chest[3])!.id, chest[3].options[1]);
      expect(fit.essentialPick(chest[1])!.id, chest[1].options[2]);
      expect(fit.essentialPick(chest[0])!.id, chest[0].options[0]);
    });

    test('changing or dropping one keeps the routine in step', () {
      for (var i = 0; i < chest.length; i++) {
        choose(i, 0);
      }
      final r = fit.keepEssentials('Chest')!;
      choose(1, 2);
      expect(r.exerciseIds[1], chest[1].options[2]);
      expect(r.plan[chest[1].options[2]]!.first.reps, 8);
      expect(r.plan.containsKey(chest[1].options[0]), isFalse);
      choose(1, 2);
      expect(fit.essentialPick(chest[1]), isNull);
      expect(r.exerciseIds.length, 3);
      fit.deleteRoutine(r.id);
      expect(fit.keepEssentials('Chest')!.exerciseIds.length, 3);
    });

    test('a routine edited by hand is not filled with doubles', () {
      choose(0, 0);
      final r = fit.keepEssentials('Chest')!;
      fit.replaceRoutineExercise(r.id, chest[0].options[0], chest[0].options[3]);
      choose(0, 1);
      expect(r.exerciseIds, [chest[0].options[1]]);
    });

    test('are saved and restored', () {
      choose(0, 1);
      fit.keepEssentials('Chest');
      fit.likeEssential(chest[0].options[1]);
      final saved = fit.exportJson();
      fit.resetAllData();
      expect(fit.essentialPicks, isEmpty);
      expect(fit.importJson(saved), isTrue);
      expect(fit.essentialPick(chest[0])!.id, chest[0].options[1]);
      expect(fit.essentialRoutine('Chest'), isNotNull);
      expect(fit.essentialsLiked, {chest[0].options[1]});
    });

    test('held exercises get seconds instead of reps', () {
      final hold = kEssentials['Core']!.firstWhere((e) => e.id == 'core-hold');
      fit.pickEssential(hold, 'plank-hold');
      final set = fit.keepEssentials('Core')!.plan['plank-hold']!.first;
      expect((set.reps, set.sec), (null, 40));
    });
  });

  for (final calm in [true, false]) {
    testWidgets('choose, train, then change what was not liked (calm $calm)', (tester) async {
      await start(tester, calm: calm);
      await openGroup(tester, 'Chest');
      expect(find.byType(EssentialsList), findsOneWidget);
      expect(find.text('0/3'), findsOneWidget);
      expect(find.text('Do 3 exercises'), findsOneWidget);

      for (final part in chest) {
        final name = exerciseName(fit.exerciseById(part.options.first)!);
        final card = find.widgetWithText(EssentialOption, name);
        await tester.ensureVisible(card);
        await settle(tester, 2);
        await tester.tap(find.descendant(of: card, matching: find.text(name)));
        await settle(tester);
        expect(fit.essentialPick(part)?.id, part.options.first);
      }
      final go = find.byKey(const ValueKey('essentials-start'));
      await tester.ensureVisible(go);
      await settle(tester, 2);
      await tester.tap(go);
      await settle(tester);

      expect(fit.route, 'session');
      expect(fit.session!.exercises.map((e) => e.id), chest.map((p) => p.options.first));
      expect(fit.sessionRoutine!.name, 'Chest essentials');
      for (final e in fit.session!.exercises.take(2)) {
        for (final st in e.sets) {
          st.done = true;
        }
      }
      fit.finishSession();
      await settle(tester, 20);
      expect(fit.essentialsToReview.length, 2);

      final review = find.byType(EssentialsReview);
      await tester.dragUntilVisible(
          review, find.byType(Scrollable).hitTestable().first, const Offset(0, -140));
      await settle(tester, 3);
      final row = find.byKey(ValueKey('review-${chest[1].id}'));
      await tester.ensureVisible(row);
      await settle(tester, 3);
      await tester.tap(find.descendant(of: row, matching: find.text('Change')));
      await settle(tester);
      final other = exerciseName(fit.exerciseById(chest[1].options[1])!);
      await tester.tap(find.text(other).last);
      await settle(tester);
      expect(find.text('Next time: $other'), findsOneWidget);
      expect(fit.sessionRoutine!.exerciseIds[1], chest[1].options[1]);
      expect(fit.filedSession!.exercises[1].id, chest[1].options.first, reason: 'the log keeps what was done');

      final first = find.byKey(ValueKey('review-${chest[0].id}'));
      await tester.ensureVisible(first);
      await settle(tester, 3);
      await tester.tap(find.descendant(of: first, matching: find.bySemanticsLabel('I like it')));
      await settle(tester);
      expect(first, findsNothing);
      fit.saveAndExit();
      await settle(tester);
    });
  }

  testWidgets('every group fits small screens and large text', (tester) async {
    for (final (size, text) in [(const Size(320, 568), 1.0), (const Size(440, 894), 1.3)]) {
      await start(tester, size: size, text: text);
      for (final group in ['Chest', 'Back', 'Shoulders', 'Biceps', 'Triceps', 'Forearm', 'Core', 'Legs']) {
        await openGroup(tester, group);
        final list = find.byType(EssentialsList);
        expect(list, findsOneWidget, reason: group);
        for (var i = 0; i < 6; i++) {
          await tester.drag(list, const Offset(0, -320), warnIfMissed: false);
          await tester.pump();
        }
        expect(tester.takeException(), isNull, reason: group);
        ExercisesScreen.open();
        await settle(tester, 4);
      }
    }
  });

  testWidgets('one tap fills in the recommended exercises, one more starts them', (tester) async {
    await start(tester);
    await openGroup(tester, 'Biceps');
    expect(find.text('Do 2 exercises'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('essentials-fill')));
    await settle(tester);
    expect(fit.essentialsChosen('biceps'), 2);
    expect(find.text('Your biceps workout is ready'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('essentials-start-top')));
    await settle(tester);
    expect(fit.session!.exercises.length, 2);
    fit.finishSession();
    fit.saveAndExit();
    await settle(tester);
  });

  testWidgets('the title keeps a dark edge behind it without blur', (tester) async {
    await start(tester, size: const Size(440, 894));
    final before = blurEffects;
    blurEffects = false;
    addTearDown(() => blurEffects = before);
    await openGroup(tester, 'Chest');
    await tester.drag(find.byType(EssentialsList), const Offset(0, -400), warnIfMissed: false);
    await settle(tester);
    final edge = find.descendant(of: find.byType(ExercisesScreen), matching: find.byType(EdgeBlur));
    expect(tester.getSize(find.descendant(of: edge, matching: find.byType(DecoratedBox)).first).width, 440);
  });

  testWidgets('the whole list is one tap away, and searching goes through it', (tester) async {
    await start(tester);
    await openGroup(tester, 'Legs');
    expect(find.byType(EssentialsList), findsOneWidget);
    await tester.tap(find.text('All'));
    await settle(tester);
    expect(find.byType(EssentialsList), findsNothing);
    expect(fit.exercisesFiltered.map((e) => e.primary).toSet(), {'quads', 'glutes', 'hamstrings', 'calves'});
    await tester.tap(find.text('Essentials'));
    await settle(tester);
    expect(find.byType(EssentialsList), findsOneWidget);
    fit.setExSearch('squat');
    await settle(tester);
    expect(find.byType(EssentialsList), findsNothing);
    fit.setExSearch('');
    await settle(tester);
    await tester.tap(find.textContaining('‹'));
    await settle(tester);
    expect(find.byKey(const PageStorageKey('exercise-groups')), findsOneWidget);
  });
}
