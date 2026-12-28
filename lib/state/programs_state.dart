part of 'fit_state.dart';

/// How a person has laid out one program: which block is on which day, and on which weekdays.
class _ProgramLayout {
  _ProgramLayout(this.days, this.weekdays);

  // A block is known by its place in the original week ("1.0"), an added one by its muscle ("+Core").
  final List<List<String>> days;
  final List<int> weekdays;
}

/// Ready-made weeks. They share the choices of the essentials, so an exercise that is changed
/// after a workout is changed here too.
mixin ProgramsState on EssentialsState {
  final Map<String, int> _programDays = {};
  final Map<String, _ProgramLayout> _layouts = {};

  /// The program in use, the routines it keeps, one for each day, and the names it gave them.
  String runningProgram = '';
  final List<String> _programRoutines = [];
  final List<String> _programNames = [];

  // The weekly plan made for it, and the one that was in use before.
  String _programPlanId = '';
  String _planBefore = '';

  String openedProgram = '';

  static Program? programById(String id) => kPrograms.where((p) => p.id == id).firstOrNull;

  void openProgram(String id) {
    openedProgram = id;
    pushRoute('program');
  }

  bool programRuns(Program p) =>
      runningProgram == p.id && _programRoutines.any((id) => routineById(id)?.archived == false);

  int programDays(Program p) => p.weeks.containsKey(_programDays[p.id]) ? _programDays[p.id]! : p.usual;

  String _layoutKey(Program p) => '${p.id}/${programDays(p)}';

  _ProgramLayout _original(Program p, int days) => _ProgramLayout(
        [
          for (final (d, blocks) in p.weeks[days]!.indexed) [for (var i = 0; i < blocks.length; i++) '$d.$i'],
        ],
        [...kProgramWeekdays[days]!],
      );

  _ProgramLayout _layout(Program p) => _layouts[_layoutKey(p)] ?? _original(p, programDays(p));

  static ProgramBlock? _block(Program p, int days, String id) {
    if (id.startsWith('+')) {
      final group = id.substring(1);
      return kProgramGroups.contains(group) ? blockToAdd(group, light: p.light) : null;
    }
    final at = id.split('.').map(int.tryParse).toList();
    final week = p.weeks[days];
    if (week == null || at.length != 2) return null;
    final [d, i] = at;
    if (d == null || i == null || d < 0 || i < 0 || d >= week.length || i >= week[d].length) return null;
    return week[d][i];
  }

  /// The weekday of every day of the program. The week itself decides, once the program is in it.
  List<int> programWeekdays(Program p) => [
        for (final (d, own) in _layout(p).weekdays.indexed)
          if (programRoutine(p, d)?.id case final id?)
            weeklyPlan.entries.where((e) => e.value == id).firstOrNull?.key ?? own
          else
            own,
      ];

  List<List<ProgramBlock>> programWeek(Program p) {
    final days = programDays(p);
    return [
      for (final day in _layout(p).days) [for (final id in day) ?_block(p, days, id)],
    ];
  }

  /// The exercises of a day. No exercise comes twice, even when two parts ask for the same one.
  List<({ProgramBlock block, ProgramSlot slot, Essential part, Exercise ex})> programDay(Program p, int day) {
    final used = <String>{};
    final out = <({ProgramBlock block, ProgramSlot slot, Essential part, Exercise ex})>[];
    for (final block in programWeek(p)[day]) {
      for (final slot in block.slots) {
        final part = EssentialsState.essentialById(slot.part);
        if (part == null) continue;
        final ex = [essentialPick(part), exerciseById(slot.first), ...essentialOptions(part)]
            .nonNulls
            .where((e) => !used.contains(e.id))
            .firstOrNull;
        if (ex == null) continue;
        used.add(ex.id);
        out.add((block: block, slot: slot, part: part, ex: ex));
      }
    }
    return out;
  }

  int programSets(Program p, int day) => programDay(p, day).fold(0, (n, e) => n + e.slot.sets);

  /// Sets for every muscle over the week, where work it gets from other lifts counts by half.
  Map<String, double> programMuscles(Program p) {
    final out = <String, double>{};
    for (var d = 0; d < programDays(p); d++) {
      for (final e in programDay(p, d)) {
        if (!countsForMuscles(e.ex.id)) continue;
        out[e.ex.primary] = (out[e.ex.primary] ?? 0) + e.slot.sets;
        for (final m in e.ex.secondary) {
          out[m] = (out[m] ?? 0) + e.slot.sets / 2;
        }
      }
    }
    return out;
  }

  String programDayName(Program p, int day) {
    String? short(List<ProgramBlock> blocks) =>
        blocks.length > 3 ? null : blocks.map((b) => programGroupName(b.group)).join(' + ');
    final week = programWeek(p);
    final name = short(week[day]);
    if (name != null) return name;
    final whole = [for (var d = 0; d < week.length; d++) if (short(week[d]) == null) d];
    return whole.length == 1
        ? ProgramText.fullBody
        : '${ProgramText.fullBody} ${String.fromCharCode(65 + whole.indexOf(day))}';
  }

  String programDose(ProgramSlot slot, Exercise ex) {
    if (isCardio(ex.id)) return ProgramText.minutes(slot.minutes == 0 ? 20 : slot.minutes);
    if (isTimed(ex.id)) return '${slot.sets} × 30–60 s';
    return '${slot.sets} × ${slot.from == 0 ? '10–15' : '${slot.from}–${slot.to}'}';
  }

  List<PlannedSet> _programPlan(ProgramSlot slot, Exercise ex) {
    if (isCardio(ex.id)) return [PlannedSet(sec: (slot.minutes == 0 ? 20 : slot.minutes) * 60)];
    return [
      for (var i = 0; i < slot.sets; i++)
        isTimed(ex.id)
            ? const PlannedSet(sec: 40)
            : PlannedSet(reps: slot.from == 0 ? 10 : slot.from, repsMax: slot.from == 0 ? 15 : slot.to),
    ];
  }

  static int _programRest(Program p, ProgramSlot slot) => p.light
      ? 60
      : slot.to <= 10
          ? 150
          : slot.to <= 12
              ? 120
              : 75;

  // --- Laying the week out differently

  void _relay(Program p, void Function(_ProgramLayout week) change, {bool week = false}) {
    final before = programRuns(p) ? _programExercises(p) : null;
    final mine = _ProgramLayout([for (final d in _layout(p).days) [...d]], programWeekdays(p));
    change(mine);
    if (mine.days.any((d) => d.isEmpty)) return;
    _layouts[_layoutKey(p)] = mine;
    if (before != null) _choosePicks(p);
    _fitProgram(p, before, week: week);
    _persist();
    notifyListeners();
  }

  /// Where the block could go in exchange, without a muscle ending up twice on one day. Those with
  /// about as much work come first: they leave both days as long as they were.
  List<({int day, int at, String group})> swapsFor(Program p, int day, int at) {
    final week = programWeek(p);
    final mine = week[day][at].group;
    bool has(int d, String group, int except) =>
        week[d].indexed.any((b) => b.$1 != except && b.$2.group == group);
    final size = week[day][at].slots.length;
    final out = [
      for (var d = 0; d < week.length; d++)
        if (d != day)
          for (var i = 0; i < week[d].length; i++)
            if (week[d][i].group != mine && !has(day, week[d][i].group, at) && !has(d, mine, i))
              (day: d, at: i, group: week[d][i].group),
    ];
    int gap(({int day, int at, String group}) s) => (week[s.day][s.at].slots.length - size).abs();
    return [
      for (var g = 0; g < 9; g++)
        for (final s in out)
          if (gap(s) == g) s,
    ];
  }

  List<int> movesFor(Program p, int day, int at) {
    final week = programWeek(p);
    if (week[day].length < 2) return const [];
    return [
      for (var d = 0; d < week.length; d++)
        if (d != day && !week[d].any((b) => b.group == week[day][at].group)) d,
    ];
  }

  void swapBlocks(Program p, (int, int) a, (int, int) b) => _relay(p, (w) {
        final one = w.days[a.$1][a.$2];
        w.days[a.$1][a.$2] = w.days[b.$1][b.$2];
        w.days[b.$1][b.$2] = one;
      });

  void moveBlock(Program p, int day, int at, int to) =>
      _relay(p, (w) => w.days[to].add(w.days[day].removeAt(at)));

  void removeBlock(Program p, int day, int at) => _relay(p, (w) => w.days[day].removeAt(at));

  List<String> addable(Program p, int day) {
    final here = {for (final b in programWeek(p)[day]) b.group};
    return [for (final g in kProgramGroups) if (!here.contains(g)) g];
  }

  void addBlock(Program p, int day, String group) => _relay(p, (w) => w.days[day].add('+$group'));

  void setProgramWeekday(Program p, int day, int weekday) => _relay(p, (w) {
        final other = w.weekdays.indexOf(weekday);
        if (other >= 0) w.weekdays[other] = w.weekdays[day];
        w.weekdays[day] = weekday;
      }, week: true);

  bool programChanged(Program p) => _layouts.containsKey(_layoutKey(p));

  void resetProgram(Program p) {
    final before = programRuns(p) ? _programExercises(p) : null;
    _layouts.remove(_layoutKey(p));
    if (before != null) _choosePicks(p);
    _fitProgram(p, before, week: true);
    _persist();
    notifyListeners();
  }

  void setProgramDays(Program p, int days) {
    if (!p.weeks.containsKey(days) || days == programDays(p)) return;
    final before = programRuns(p) ? _programExercises(p) : null;
    _programDays[p.id] = days;
    if (before != null) _choosePicks(p);
    _fitProgram(p, before, week: true);
    _persist();
    notifyListeners();
  }

  // --- Using it

  Set<String> _programExercises(Program p) => {
        for (var d = 0; d < programDays(p); d++)
          for (final e in programDay(p, d)) e.ex.id,
      };

  // What the program suggests counts as chosen, so that it can be changed after a workout.
  void _choosePicks(Program p) {
    for (var d = 0; d < programDays(p); d++) {
      for (final e in programDay(p, d)) {
        essentialPicks.putIfAbsent(e.part.id, () => e.ex.id);
      }
    }
  }

  void startProgram(Program p) {
    if (programRuns(p)) return;
    _retireProgram();
    if (rotation) setRotation(false);
    if (weeklyPlan.isNotEmpty) {
      final was = currentPlanId;
      savePlanAs(p.name, empty: true);
      _programPlanId = currentPlanId;
      // Without a name until now, the old week has just been given a place right before the new one.
      _planBefore = was.isNotEmpty ? was : savedPlans[savedPlans.length - 2].id;
    }
    _choosePicks(p);
    runningProgram = p.id;
    _fitProgram(p, const {}, week: true);
    persistNow();
    syncTrainReminder();
    notifyListeners();
  }

  void stopProgram() {
    _retireProgram();
    _persist();
    notifyListeners();
  }

  void _retireProgram() {
    for (final id in _programRoutines) {
      archiveRoutine(id, true);
    }
    runningProgram = '';
    _programRoutines.clear();
    _programNames.clear();
    // Back to the week from before, unless another plan has been chosen since.
    if (_programPlanId.isNotEmpty &&
        currentPlanId == _programPlanId &&
        weeklyPlan.isEmpty &&
        savedPlans.any((s) => s.id == _planBefore)) {
      switchPlan(_planBefore);
      deletePlan(_programPlanId);
    }
    _programPlanId = _planBefore = '';
  }

  Routine? programRoutine(Program p, int day) =>
      programRuns(p) ? routineById(_programRoutines.elementAtOrNull(day) ?? '') : null;

  void trainProgramDay(Program p, int day) {
    final r = programRoutine(p, day);
    if (r != null) startRoutine(r);
  }

  /// The day that is up: today's, or else the next one in the week.
  int nextProgramDay(Program p) {
    final today = todayDate();
    final week = programWeekdays(p);
    int wait(int d) {
      final days = (week[d] - today.weekday) % 7;
      if (days > 0) return days;
      final last = lastDoneOf(programRoutine(p, d)?.id ?? '');
      return last != null && DateUtils.isSameDay(last, today) ? 7 : 0;
    }

    var best = 0;
    for (var d = 1; d < week.length; d++) {
      if (wait(d) < wait(best)) best = d;
    }
    return best;
  }

  /// Brings the routines in line with the program. [before] is what it held until now: anything
  /// else in them was put there by hand and stays.
  void _fitProgram(Program p, Set<String>? before, {bool week = false}) {
    if (before == null) return;
    final kept = <String, ({List<PlannedSet> plan, int? rest})>{};
    for (final id in _programRoutines) {
      final r = routineById(id);
      if (r == null) continue;
      for (final slot in r.exerciseIds) {
        final plan = r.plan[slot];
        if (plan != null) kept[slotExercise(slot)] = (plan: plan, rest: r.rest[slot]);
      }
    }
    final days = programDays(p);
    final weekdays = week ? _layout(p).weekdays : programWeekdays(p);
    final fresh = <int>{};
    for (var d = 0; d < days; d++) {
      final name = programDayName(p, d);
      var r = d < _programRoutines.length ? routineById(_programRoutines[d]) : null;
      if (r == null || r.archived) {
        final id = createRoutine(name);
        setRoutineGroup(id, p.name);
        fresh.add(d);
        if (d < _programRoutines.length) {
          _programRoutines[d] = id;
          _programNames[d] = name;
        } else {
          _programRoutines.add(id);
          _programNames.add(name);
        }
        r = routineById(id)!;
      } else if (r.name == _programNames[d]) {
        r.name = name;
        _programNames[d] = name;
      }
      final day = programDay(p, d);
      final wanted = {for (final e in day) e.ex.id};
      for (final slot in [...r.exerciseIds]) {
        final ex = slotExercise(slot);
        if (before.contains(ex) && !wanted.contains(ex)) r.dropSlot(slot);
      }
      final order = <String>[];
      for (final e in day) {
        var slot = r.slotsOf(e.ex.id).firstOrNull;
        if (slot == null) {
          slot = addRoutineSlot(r.id, e.ex.id);
          final had = kept[e.ex.id];
          setPlannedSets(r.id, slot, had?.plan ?? _programPlan(e.slot, e.ex));
          if (!isCardio(e.ex.id)) setRoutineRest(r.id, slot, had == null ? _programRest(p, e.slot) : had.rest);
        }
        order.add(slot);
      }
      final byHand = [for (final s in r.exerciseIds) if (!order.contains(s)) s];
      r.exerciseIds
        ..clear()
        ..addAll(order)
        ..addAll(byHand);
    }
    while (_programRoutines.length > days) {
      archiveRoutine(_programRoutines.removeLast(), true);
      _programNames.removeLast();
    }
    if (week) weeklyPlan.removeWhere((_, id) => _programRoutines.contains(id));
    for (var d = 0; d < days; d++) {
      if (week || fresh.contains(d)) assignRoutineToDay(weekdays[d], _programRoutines[d]);
    }
  }

  @override
  void pickEssential(Essential part, String exId, {bool toggle = true}) {
    final p = programById(runningProgram);
    final before = p != null && programRuns(p) ? _programExercises(p) : null;
    super.pickEssential(part, exId, toggle: toggle);
    if (p == null || before == null) return;
    _fitProgram(p, before);
    _persist();
    notifyListeners();
  }

  Map<String, dynamic>? get _programsJson => runningProgram.isEmpty && _programDays.isEmpty && _layouts.isEmpty
      ? null
      : {
          if (runningProgram.isNotEmpty) ...{'on': runningProgram, 'r': _programRoutines, 'n': _programNames},
          if (_programPlanId.isNotEmpty) 'p': [_programPlanId, _planBefore],
          if (_programDays.isNotEmpty) 'd': _programDays,
          if (_layouts.isNotEmpty)
            'w': {
              for (final e in _layouts.entries) e.key: {'b': e.value.days, 'w': e.value.weekdays},
            },
        };

  void _loadPrograms(Object? raw) {
    _clearPrograms();
    if (raw is! Map) return;
    if (raw['d'] case final Map days) {
      for (final p in kPrograms) {
        if (days[p.id] case final num n when p.weeks.containsKey(n.toInt())) _programDays[p.id] = n.toInt();
      }
    }
    if (raw['w'] case final Map weeks) {
      for (final p in kPrograms) {
        for (final days in p.weeks.keys) {
          if (weeks['${p.id}/$days'] case {'b': final List blocks, 'w': final List weekdays}
              when blocks.length == days && weekdays.length == days) {
            final layout = _ProgramLayout(
              [
                for (final day in blocks)
                  [if (day is List) for (final id in day) if (id is String && _block(p, days, id) != null) id],
              ],
              [for (final w in weekdays) if (w is num && w >= 1 && w <= 7) w.toInt()],
            );
            final sound = layout.days.every((d) => d.isNotEmpty) && layout.weekdays.toSet().length == days;
            if (sound) _layouts['${p.id}/$days'] = layout;
          }
        }
      }
    }
    final ids = [for (final id in (raw['r'] as List?) ?? const []) if (id is String) id];
    final names = [for (final n in (raw['n'] as List?) ?? const []) if (n is String) n];
    if (raw['on'] case final String id when programById(id) != null && ids.length == names.length) {
      runningProgram = id;
      _programRoutines.addAll(ids);
      _programNames.addAll(names);
      if (raw['p'] case [final String own, final String was]) {
        _programPlanId = own;
        _planBefore = was;
      }
    }
  }

  void _clearPrograms() {
    _programDays.clear();
    _layouts.clear();
    runningProgram = '';
    _programRoutines.clear();
    _programNames.clear();
    _programPlanId = _planBefore = '';
    openedProgram = '';
  }
}
