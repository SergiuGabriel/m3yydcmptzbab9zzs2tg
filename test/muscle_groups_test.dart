import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/screens/exercises_screen.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
  }

  Future<void> start(WidgetTester tester, {required bool calm, required bool gym}) async {
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(() => Store.instance.init());
    fit.resetAllData();
    fit.onboarded = true;
    fit.pendingAwards.clear();
    if (gym) fit.setActivePlace(fit.addPresetPlace('gym'));
    tester.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: calm);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(const GymManeApp());
    ExercisesScreen.open();
    await settle(tester);
  }

  final groups = find.byKey(const PageStorageKey('exercise-groups'));

  for (final calm in [false, true]) {
    for (final gym in [false, true]) {
      testWidgets('groups open, narrow and go back (calm $calm, gym $gym)', (tester) async {
        await start(tester, calm: calm, gym: gym);
        expect(groups, findsOneWidget);

        for (final (label, muscles) in [
          ('Triceps', {'triceps'}),
          ('Chest', {'chest'}),
          ('Legs', {'quads', 'glutes', 'hamstrings', 'calves'}),
        ]) {
          await tester.dragUntilVisible(find.text(label), groups, const Offset(0, -120));
          await tester.pump();
          await tester.tap(find.text(label));
          await settle(tester);
          expect(groups, findsNothing);
          expect(fit.exercisesFiltered, isNotEmpty);
          expect(fit.exercisesFiltered.map((e) => e.primary).toSet(), muscles);

          await tester.tap(find.textContaining('‹'));
          await settle(tester);
          expect(groups, findsOneWidget);
        }

        // From the full list too, where a gym in use used to keep the button from working.
        await tester.dragUntilVisible(find.text('All'), groups, const Offset(0, -120));
        await tester.pump();
        await tester.tap(find.text('All'));
        await settle(tester);
        expect(groups, findsNothing);
        await tester.tap(find.textContaining('‹'));
        await settle(tester);
        expect(groups, findsOneWidget);
      });
    }
  }

  testWidgets('with calm motion the main pages stay built and keep up with changes', (tester) async {
    await start(tester, calm: true, gym: true);
    final state = tester.state(find.byType(ExercisesScreen));
    for (var i = 0; i < 3; i++) {
      fit.goHome();
      await tester.pump();
      expect(find.byType(ExercisesScreen), findsNothing);
      expect(find.byType(ExercisesScreen, skipOffstage: false), findsOneWidget);
      fit.goExercises();
      await tester.pump();
      expect(tester.state(find.byType(ExercisesScreen)), same(state));
    }
    fit.goHome();
    await tester.pump();
    fit.setMuscleFilter('biceps');
    fit.goExercises();
    await settle(tester);
    expect(groups, findsNothing);
  });
}
