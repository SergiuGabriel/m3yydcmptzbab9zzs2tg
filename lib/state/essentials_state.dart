part of 'fit_state.dart';

/// What was chosen for every part of a muscle group, and the routine made of it.
mixin EssentialsState on RoutinesState, WorkoutState {
  final Map<String, String> essentialPicks = {};
  final Map<String, String> essentialRoutines = {};
  final Set<String> essentialsLiked = {};

  // What was changed on the summary of the last workout, so that it can say so.
  WorkoutSession? _reviewed;
  final Map<String, String> _changedAfter = {};

  static Essential? essentialById(String id) {
    for (final list in [...kEssentials.values, kProgramParts]) {
      for (final e in list) {
        if (e.id == id) return e;
      }
    }
    return null;
  }

  static String _groupOf(Essential part) =>
      kEssentials.entries.where((g) => g.value.any((e) => e.id == part.id)).firstOrNull?.key ?? '';

  Exercise? essentialPick(Essential part) => exerciseById(essentialPicks[part.id] ?? '');

  List<Exercise> essentialOptions(Essential part) => [
        for (final id in part.options)
          if (!isArchived(id) || essentialPicks[part.id] == id) ?exerciseById(id),
      ];

  int essentialsChosen(String group) =>
      (kEssentials[group] ?? const []).where((e) => essentialPick(e) != null).length;

  /// Sets of one workout with everything chosen for [group].
  int essentialSets(String group) => [
        for (final e in kEssentials[group] ?? const <Essential>[])
          if (essentialPick(e) != null) e.sets,
      ].fold(0, (a, b) => a + b);

  /// Takes the first exercise for as many parts as are still missing from the recommended number.
  void fillEssentials(String group) {
    var left = (kEssentialAdvice[group]?.count ?? 0) - essentialsChosen(group);
    for (final e in kEssentials[group] ?? const <Essential>[]) {
      if (left <= 0) return;
      if (e.extra || essentialPick(e) != null) continue;
      final first = essentialOptions(e).firstOrNull;
      if (first == null) continue;
      pickEssential(e, first.id);
      left--;
    }
  }

  Routine? essentialRoutine(String group) => routineById(essentialRoutines[group] ?? '');

  /// How much to do of [ex], as shown next to it.
  String essentialDose(Essential part, Exercise? ex) {
    final timed = ex == null ? part.to == 0 : isTimed(ex.id);
    if (timed) return '${part.sets} × 30–60 s';
    return '${part.sets} × ${part.from == 0 ? '10–15' : '${part.from}–${part.to}'}';
  }

  List<PlannedSet> _essentialPlan(Essential part, String exId, int sets) => [
        for (var i = 0; i < sets; i++)
          isTimed(exId)
              ? const PlannedSet(sec: 40)
              : PlannedSet(reps: part.from == 0 ? 10 : part.from, repsMax: part.from == 0 ? 15 : part.to),
      ];

  /// Chooses [exId] for [part], or leaves the part out when it was the one chosen already.
  void pickEssential(Essential part, String exId, {bool toggle = true}) {
    final before = essentialPicks[part.id];
    final same = before == exId;
    if (same && !toggle) return;
    if (same) {
      essentialPicks.remove(part.id);
    } else {
      essentialPicks[part.id] = exId;
    }
    _fitEssentialRoutine(part, before, same ? null : exId);
    _persist();
    notifyListeners();
  }

  void _fitEssentialRoutine(Essential part, String? before, String? now) {
    final group = _groupOf(part);
    final r = essentialRoutine(group);
    if (r == null) return;
    // The routine may have been changed by hand since: whatever stands for this part gives way.
    final held = r.exerciseIds.where((s) => slotExercise(s) == before).firstOrNull ??
        r.exerciseIds.where((s) => part.options.contains(slotExercise(s))).firstOrNull;
    if (now == null) {
      if (held != null) r.dropSlot(held);
      return;
    }
    if (r.hasExercise(now)) {
      if (held != null && slotExercise(held) != now) r.dropSlot(held);
      return;
    }
    final String slot;
    if (held != null) {
      slot = replaceRoutineExercise(r.id, held, now) ?? '';
    } else {
      slot = addRoutineSlot(r.id, now);
      var at = 0;
      for (final e in kEssentials[group]!) {
        if (e.id == part.id) break;
        final i = r.exerciseIds.indexWhere((s) => slotExercise(s) == essentialPicks[e.id]);
        if (i >= at) at = i + 1;
      }
      r.exerciseIds
        ..remove(slot)
        ..insert(at.clamp(0, r.exerciseIds.length), slot);
    }
    if (slot.isEmpty) return;
    setPlannedSets(r.id, slot, _essentialPlan(part, now, r.sets[slot] ?? part.sets));
  }

  /// The routine with everything chosen for [group], made the first time it is needed.
  Routine? keepEssentials(String group) {
    final parts = [for (final e in kEssentials[group] ?? const <Essential>[]) if (essentialPick(e) != null) e];
    if (parts.isEmpty) return null;
    final have = essentialRoutine(group);
    if (have != null && !have.archived && have.exerciseIds.isNotEmpty) return have;
    final id = createRoutine(essentialsName(group));
    essentialRoutines[group] = id;
    for (final e in parts) {
      final slot = addRoutineSlot(id, essentialPicks[e.id]!);
      setPlannedSets(id, slot, _essentialPlan(e, essentialPicks[e.id]!, e.sets));
    }
    _persist();
    notifyListeners();
    return routineById(id);
  }

  void startEssentials(String group) {
    final r = keepEssentials(group);
    if (r != null) startRoutine(r);
  }

  /// The choices that were trained in the workout on screen and have not been approved yet.
  List<({Essential part, Exercise done, Exercise? now})> get essentialsToReview {
    final s = session;
    if (s == null || !s.complete) return const [];
    if (!identical(_reviewed, s)) {
      _reviewed = s;
      _changedAfter.clear();
    }
    final done = {for (final e in s.exercises) if (e.sets.any((st) => st.done)) e.id};
    return [
      for (final list in [...kEssentials.values, kProgramParts])
        for (final part in list)
          if (exerciseById(_changedAfter[part.id] ?? essentialPicks[part.id] ?? '') case final ex?
              when done.contains(ex.id) && (_changedAfter.containsKey(part.id) || !essentialsLiked.contains(ex.id)))
            (part: part, done: ex, now: _changedAfter.containsKey(part.id) ? essentialPick(part) : null),
    ];
  }

  bool get essentialsChangedAfter => identical(_reviewed, session) && _changedAfter.isNotEmpty;

  void likeEssential(String exId) {
    if (!essentialsLiked.add(exId)) return;
    _persist();
    notifyListeners();
  }

  /// Puts [exId] in the place of what was just trained, from the next workout on.
  void changeEssentialAfter(Essential part, String exId) {
    final was = _changedAfter[part.id] ?? essentialPicks[part.id];
    if (was == null) return;
    if (exId == was) {
      _changedAfter.remove(part.id);
    } else {
      _changedAfter[part.id] = was;
      essentialsLiked.remove(was);
    }
    pickEssential(part, exId, toggle: false);
  }

  Map<String, dynamic>? get _essentialsJson => essentialPicks.isEmpty && essentialRoutines.isEmpty
      ? null
      : {
          'p': essentialPicks,
          if (essentialRoutines.isNotEmpty) 'r': essentialRoutines,
          if (essentialsLiked.isNotEmpty) 'l': essentialsLiked.toList(),
        };

  void _loadEssentials(Object? raw) {
    _clearEssentials();
    if (raw is! Map) return;
    Map<String, String> words(Object? m) => {
          if (m is Map)
            for (final e in m.entries)
              if (e.key is String && e.value is String) e.key as String: e.value as String,
        };
    essentialPicks.addAll(words(raw['p'])..removeWhere((id, _) => essentialById(id) == null));
    essentialRoutines.addAll(words(raw['r'])..removeWhere((group, _) => !kEssentials.containsKey(group)));
    essentialsLiked.addAll([for (final id in (raw['l'] as List?) ?? const []) if (id is String) id]);
  }

  void _clearEssentials() {
    essentialPicks.clear();
    essentialRoutines.clear();
    essentialsLiked.clear();
    _changedAfter.clear();
    _reviewed = null;
  }
}
