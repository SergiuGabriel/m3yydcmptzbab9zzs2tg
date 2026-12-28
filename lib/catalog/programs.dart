import '../models/exercise.dart';
import 'essentials.dart';

/// One exercise of a program: which part it trains and how much of it. What is done for that part
/// is the person's own choice, or [first] until there is one.
class ProgramSlot {
  const ProgramSlot(this.part, this.sets, this.from, this.to, {this.minutes = 0, this.first = ''});

  const ProgramSlot.cardio(this.minutes)
      : part = 'cardio',
        sets = 1,
        from = 0,
        to = 0,
        first = '';

  final String part;
  final int sets;
  final int from;
  final int to;
  final int minutes;
  final String first;
}

/// The work for one muscle group on one day. Blocks can trade places between days.
class ProgramBlock {
  const ProgramBlock(this.group, this.slots);

  final String group;
  final List<ProgramSlot> slots;
}

class Program {
  const Program(this.id, this.who, this.goal, this.blurb,
      {required this.face, required this.usual, required this.weeks, this.note = '', this.light = false});

  final String id;
  final String who;
  final String goal;
  final String blurb;
  final String note;

  /// The exercise on its card.
  final String face;

  /// Training days a week unless changed, one of the keys of [weeks].
  final int usual;
  final Map<int, List<List<ProgramBlock>>> weeks;

  /// Short breaks, and one exercise for a muscle that is added.
  final bool light;

  String get name => '$who · $goal';
}

/// The days of the week to train on, by how many there are.
const Map<int, List<int>> kProgramWeekdays = {
  3: [1, 3, 5],
  4: [1, 2, 4, 5],
};

/// Parts that programs use on top of the essentials of the muscle groups.
const List<Essential> kProgramParts = [
  Essential(
    'legs-single',
    'One leg at a time',
    'Split squat or lunge',
    'Evens out both sides and works the glutes hard.',
    [
      'bulgarian-split-squat',
      'RRWFUcw', // Dumbbell Lunge
      'gFyFj9z', // Dumbbell Step-up
      'reverse-lunge',
      'qx4fgX7', // Dumbbell Single Leg Split Squat
    ],
    from: 8,
    to: 12,
  ),
  Essential(
    'glutes-side',
    'Side of the glutes',
    'Legs apart',
    'Steadies the hips and rounds out the sides.',
    [
      'hip-abduction-machine',
      'cable-standing-hip-abduction',
      'banded-lateral-walk',
      'banded-seated-hip-abduction',
      'c8f5cSY', // Side Lying Hip Abduction
    ],
    from: 12,
    to: 20,
  ),
  Essential(
    'glutes-back',
    'Glutes, alone',
    'Kickback',
    'Squeeze at the top, without arching the back.',
    [
      'machine-glute-kickback',
      'banded-kickback',
      'donkey-kick',
      'banded-donkey-kick',
    ],
    from: 12,
    to: 20,
  ),
  Essential(
    'cardio',
    'Heart and lungs',
    'Cardio',
    'The right pace: you can still talk, but not sing.',
    [
      'treadmill-incline-walk',
      'cycling',
      'elliptical',
      'stair-climber',
      'rowing',
      'running',
    ],
    sets: 1,
  ),
];

const List<Program> kPrograms = [
  Program(
    'girls-muscle',
    'Girls',
    'Muscles',
    'Most of the work goes to the glutes and legs. The back, shoulders and arms get enough to grow too.',
    face: 'hip-thrust', // Hip Thrust
    usual: 4,
    weeks: {
      3: [
        [
          ProgramBlock('Glutes', [
            ProgramSlot('legs-glutes', 4, 8, 12),
            ProgramSlot('legs-hinge', 3, 8, 12),
            ProgramSlot('glutes-side', 3, 12, 20),
          ]),
          ProgramBlock('Back', [ProgramSlot('back-width', 3, 8, 12), ProgramSlot('back-row', 3, 8, 12)]),
        ],
        [
          ProgramBlock('Shoulders', [ProgramSlot('shoulders-press', 3, 8, 12), ProgramSlot('shoulders-side', 3, 12, 20)]),
          ProgramBlock('Chest', [ProgramSlot('chest-upper', 3, 8, 12)]),
          ProgramBlock('Core', [ProgramSlot('core-crunch', 3, 10, 15), ProgramSlot('core-hold', 3, 10, 15)]),
        ],
        [
          ProgramBlock('Legs', [
            ProgramSlot('legs-squat', 4, 8, 12),
            ProgramSlot('legs-single', 3, 8, 12),
            ProgramSlot('legs-curl', 3, 8, 12),
            ProgramSlot('legs-calves', 3, 10, 15),
          ]),
          ProgramBlock('biceps', [ProgramSlot('biceps-main', 3, 8, 12)]),
          ProgramBlock('triceps', [ProgramSlot('triceps-overhead', 3, 8, 12)]),
        ],
      ],
      4: [
        [
          ProgramBlock('Glutes', [
            ProgramSlot('legs-glutes', 4, 8, 12),
            ProgramSlot('legs-hinge', 3, 8, 12),
            ProgramSlot('glutes-side', 3, 12, 20),
          ]),
          ProgramBlock('Core', [ProgramSlot('core-crunch', 3, 10, 15), ProgramSlot('core-hold', 3, 10, 15)]),
        ],
        [
          ProgramBlock('Back', [
            ProgramSlot('back-width', 4, 8, 12),
            ProgramSlot('back-row', 3, 8, 12),
            ProgramSlot('back-upper', 3, 12, 15),
          ]),
          ProgramBlock('biceps', [ProgramSlot('biceps-main', 3, 8, 12)]),
        ],
        [
          ProgramBlock('Legs', [
            ProgramSlot('legs-squat', 4, 8, 12),
            ProgramSlot('legs-single', 3, 8, 12),
            ProgramSlot('legs-extension', 3, 10, 15),
            ProgramSlot('legs-curl', 3, 8, 12),
            ProgramSlot('legs-calves', 3, 10, 15),
          ]),
        ],
        [
          ProgramBlock('Shoulders', [ProgramSlot('shoulders-press', 3, 8, 12), ProgramSlot('shoulders-side', 3, 12, 20)]),
          ProgramBlock('Chest', [ProgramSlot('chest-upper', 3, 8, 12)]),
          ProgramBlock('triceps', [ProgramSlot('triceps-overhead', 3, 8, 12)]),
        ],
      ],
    },
  ),
  Program(
    'girls-fit',
    'Girls',
    'Fit',
    'The whole body every time, a little lighter and with shorter breaks, and cardio at the end.',
    note: 'Walk on the other days. The goal is 150 minutes a week of moving fast enough to breathe harder.',
    face: 'treadmill-incline-walk',
    usual: 3,
    light: true,
    weeks: {
      3: [..._fitDays],
      4: [
        ..._fitDays,
        [
          ProgramBlock('Glutes', [ProgramSlot('legs-glutes', 3, 12, 15), ProgramSlot('glutes-back', 2, 12, 20)]),
          ProgramBlock('Core', [ProgramSlot('core-raise', 3, 10, 15)]),
          ProgramBlock('Cardio', [ProgramSlot.cardio(30)]),
        ],
      ],
    },
  ),
  Program(
    'boys-muscle',
    'Boys',
    'Muscles',
    'Every muscle gets its own day and plenty of sets: chest, back, legs, shoulders and arms.',
    face: 'EIeI8Vf', // Barbell Bench Press
    usual: 4,
    weeks: {
      3: [
        [
          ProgramBlock('Chest', [
            ProgramSlot('chest-mid', 4, 6, 10, first: 'EIeI8Vf'),
            ProgramSlot('chest-upper', 3, 8, 12),
            ProgramSlot('chest-fly', 3, 10, 15),
          ]),
          ProgramBlock('triceps', [ProgramSlot('triceps-overhead', 3, 8, 12), ProgramSlot('triceps-pushdown', 3, 10, 15)]),
        ],
        [
          ProgramBlock('Back', [
            ProgramSlot('back-width', 4, 8, 12),
            ProgramSlot('back-row', 3, 8, 12),
            ProgramSlot('back-upper', 3, 12, 15),
          ]),
          ProgramBlock('biceps', [ProgramSlot('biceps-main', 3, 8, 12), ProgramSlot('biceps-hammer', 3, 8, 12)]),
        ],
        [
          ProgramBlock('Legs', [
            ProgramSlot('legs-squat', 4, 6, 10),
            ProgramSlot('legs-hinge', 3, 8, 12),
            ProgramSlot('legs-curl', 3, 8, 12),
            ProgramSlot('legs-calves', 3, 10, 15),
          ]),
          ProgramBlock('Shoulders', [ProgramSlot('shoulders-press', 3, 6, 10), ProgramSlot('shoulders-side', 3, 12, 20)]),
        ],
      ],
      4: [
        [
          ProgramBlock('Chest', [
            ProgramSlot('chest-mid', 4, 6, 10, first: 'EIeI8Vf'),
            ProgramSlot('chest-upper', 3, 8, 12),
            ProgramSlot('chest-fly', 3, 10, 15),
          ]),
          ProgramBlock('triceps', [ProgramSlot('triceps-overhead', 3, 8, 12), ProgramSlot('triceps-pushdown', 3, 10, 15)]),
        ],
        [
          ProgramBlock('Back', [
            ProgramSlot('back-width', 4, 8, 12),
            ProgramSlot('back-row', 3, 8, 12),
            ProgramSlot('back-upper', 3, 12, 15),
          ]),
          ProgramBlock('biceps', [ProgramSlot('biceps-main', 3, 8, 12), ProgramSlot('biceps-hammer', 3, 8, 12)]),
        ],
        [
          ProgramBlock('Legs', [
            ProgramSlot('legs-squat', 4, 6, 10),
            ProgramSlot('legs-hinge', 3, 8, 12),
            ProgramSlot('legs-extension', 4, 10, 15),
            ProgramSlot('legs-curl', 3, 8, 12),
            ProgramSlot('legs-calves', 3, 10, 15),
          ]),
        ],
        [
          ProgramBlock('Shoulders', [
            ProgramSlot('shoulders-press', 4, 6, 10),
            ProgramSlot('shoulders-side', 4, 12, 20),
            ProgramSlot('shoulders-rear', 3, 12, 20),
          ]),
          ProgramBlock('Core', [ProgramSlot('core-crunch', 3, 10, 15), ProgramSlot('core-hold', 3, 10, 15)]),
        ],
      ],
    },
  ),
];

const List<List<ProgramBlock>> _fitDays = [
  [
    ProgramBlock('Legs', [ProgramSlot('legs-squat', 3, 10, 15, first: 'yn8yg1r')]),
    ProgramBlock('Back', [ProgramSlot('back-width', 3, 10, 15)]),
    ProgramBlock('Glutes', [ProgramSlot('glutes-side', 3, 12, 20)]),
    ProgramBlock('Core', [ProgramSlot('core-hold', 3, 10, 15)]),
    ProgramBlock('Cardio', [ProgramSlot.cardio(20)]),
  ],
  [
    ProgramBlock('Glutes', [ProgramSlot('legs-glutes', 3, 10, 15)]),
    ProgramBlock('Chest', [ProgramSlot('chest-mid', 3, 10, 15)]),
    ProgramBlock('Shoulders', [ProgramSlot('shoulders-side', 3, 12, 20)]),
    ProgramBlock('Core', [ProgramSlot('core-crunch', 3, 10, 15)]),
    ProgramBlock('Cardio', [ProgramSlot.cardio(20)]),
  ],
  [
    ProgramBlock('Legs', [ProgramSlot('legs-hinge', 3, 10, 15), ProgramSlot('legs-single', 3, 10, 12, first: 'RRWFUcw')]),
    ProgramBlock('Back', [ProgramSlot('back-row', 3, 10, 15)]),
    ProgramBlock('Shoulders', [ProgramSlot('shoulders-press', 3, 10, 15)]),
    ProgramBlock('Cardio', [ProgramSlot.cardio(20)]),
  ],
];

/// What can be added to a day, in the order it is offered.
const List<String> kProgramGroups = [
  'Chest', 'Back', 'Shoulders', 'biceps', 'triceps', 'forearm', 'Core', 'Legs', 'Glutes', 'Cardio', //
];

/// The usual work for a [group] that is added to a day by hand.
ProgramBlock blockToAdd(String group, {required bool light}) => switch (group) {
      'Cardio' => const ProgramBlock('Cardio', [ProgramSlot.cardio(20)]),
      'Glutes' => ProgramBlock('Glutes', [
          const ProgramSlot('legs-glutes', 3, 8, 12),
          if (!light) const ProgramSlot('glutes-side', 3, 12, 20),
        ]),
      _ => ProgramBlock(group, [
          for (final e in kEssentials[group]!.where((e) => !e.extra).take(light ? 1 : kEssentialAdvice[group]!.count))
            ProgramSlot(e.id, e.sets, e.from == 0 ? 10 : e.from, e.to == 0 ? 15 : e.to),
        ]),
    };

String programGroupName(String group) => switch (group) {
      'Glutes' => muscleLabel('glutes'),
      'Cardio' => ProgramText.cardio,
      _ => essentialGroupName(group),
    };

/// Every text of the programs, next to the programs themselves.
abstract final class ProgramText {
  static const heading = 'Programs';
  static const byMuscle = 'By muscle';
  static const cardio = 'Cardio';
  static const on = 'On';
  static const templateHint = 'A full week, day by day. Swap the muscles and exercises as you like.';
  static const howOften = 'Days a week';
  static const swapHint = 'Tap a muscle to swap it with one from another day. Tap an exercise to change it.';
  static const fullBody = 'Full body';
  static String sets(int n) => n == 1 ? '1 set' : '$n sets';
  static const longDay = 'A long day. Move a muscle to another day, or take one out.';
  static String minutes(int n) => '$n min';
  static const start = 'Start this program';
  static const startHint = 'Its workouts go into your week. The week you have now is kept in Routines, under your plans.';
  static const startHintEmpty = 'Its workouts go into your week, so Home shows what to do each day.';
  static String startDay(String name) => 'Start $name';
  static const train = 'Start';
  static const stop = 'Stop this program';
  static const stopBody = 'Its workouts leave your week and go to the archive. Everything you have logged stays.';
  static const stopConfirm = 'Stop';
  static const started = 'Program added to your week';
  static const reset = 'Back to the original week';
  static const add = 'Add';
  static const addTitle = 'Add a muscle';
  static String blockTitle(String group) => programGroupName(group);
  static const blockHint = 'Swap it with a muscle from another day, or move it.';
  static String swapWith(String group) => 'Swap with $group';
  static String moveTo(String day) => 'Move to $day';
  static const takeOut = 'Take it out';
  static const pickHint = 'They all train the same part. Pick the one you like.';
  static const weekdayTitle = 'Which day?';
}
