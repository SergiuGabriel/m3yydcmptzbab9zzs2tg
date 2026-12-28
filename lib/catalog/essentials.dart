import '../l10n/l10n.dart';
import '../models/exercise.dart';

/// One part of a muscle group that a complete workout has to cover, with the exercises that do it.
/// The first option is the one to take when in doubt.
class Essential {
  const Essential(this.id, this.title, this.move, this.why, this.options, 
      {this.sets = 3, this.from = 0, this.to = 0, this.extra = false});

  final String id;
  final String title;
  final String move;
  final String why;
  final List<String> options;
  final int sets;
  final int from;
  final int to;

  /// Worth having, but the workout is complete without it.
  final bool extra;
}

/// How many exercises a workout for a group should have, for most people and for a beginner.
/// Growth levels off at about 11 sets a day for one muscle, where work it gets from other lifts
/// counts by half: three exercises of three sets get there, two when other days help along.
class EssentialAdvice {
  const EssentialAdvice(this.count, this.easy, this.why);

  final int count;
  final int easy;
  final String why;
}

const Map<String, EssentialAdvice> kEssentialAdvice = {
  'Chest': EssentialAdvice(3, 2, 'One flat press, one incline press and one fly cover the whole chest.'),
  'Back': EssentialAdvice(3, 2, 'One pull from above, one row and one for the upper back.'),
  'Shoulders': EssentialAdvice(
      3, 2, 'One for the front, one for the side, one for the back. After chest on the same day, you can skip the press.'),
  'biceps': EssentialAdvice(2, 1, 'Two are enough, because every pull and row for the back trains the biceps too.'),
  'triceps':
      EssentialAdvice(2, 1, 'Two are enough, because every press for the chest and shoulders trains the triceps too.'),
  'forearm': EssentialAdvice(2, 1, 'Two at the end of a workout. Pulling already trains the grip.'),
  'Core': EssentialAdvice(2, 1, 'Two at the end of a workout are enough.'),
  'Legs': EssentialAdvice(
      5, 3, 'More than elsewhere, because these are several big muscles: the front and back of the thighs, the glutes and the calves.'),
};

/// Keyed like the groups of the Exercises page.
const Map<String, List<Essential>> kEssentials = {
  'Chest': [
    Essential(
      'chest-mid',
      'Whole chest',
      'Flat press',
      'The main lift for the chest. Do it first, while you are fresh.',
      [
        'SpYC0Kp', // Dumbbell Bench Press
        'EIeI8Vf', // Barbell Bench Press
        'WbNq5Xu', // Machine Chest Press
        'trqKQv2', // Smith Bench Press
        'I4hDWkc', // Push-up
      ],
      from: 6,
      to: 10,
    ),
    Essential(
      'chest-upper',
      'Upper chest',
      'Incline press',
      'Pressing on an incline gives the upper part more of the work.',
      [
        'ns0SIbU', // Dumbbell Incline Bench Press
        '3TZduzM', // Barbell Incline Bench Press
        'smith-incline-bench-press', // Smith Incline Bench Press
        'incline-chest-press-machine', // Incline Chest Press Machine
        'decline-push-up', // Decline Push-up
      ],
      from: 8,
      to: 12,
    ),
    Essential(
      'chest-fly',
      'Stretch and squeeze',
      'Fly',
      'Trains the chest without the triceps giving up first.',
      [
        '0CXGHya', // Cable Crossover
        'pec-deck', // Pec Deck
        'yz9nUhF', // Dumbbell Fly
        'incline-dumbbell-fly', // Incline Dumbbell Fly
        'band-chest-fly', // Band Chest Fly
      ],
      from: 10,
      to: 15,
    ),
    Essential(
      'chest-lower',
      'Lower chest',
      'Dip or decline press',
      'Pushing downwards gives the lower part more of the work.',
      [
        '9WTm7dq', // Chest Dip
        'PAgTVaK', // Assisted Chest Dip (Kneeling)
        'decline-chest-press-machine', // Decline Chest Press Machine
        'DwhEmmE', // Dumbbell Decline Bench Press
        'GrO65fd', // Barbell Decline Bench Press
      ],
      from: 8,
      to: 12,
      extra: true,
    ),
  ],
  'Back': [
    Essential(
      'back-width',
      'Lats',
      'Pull from above',
      'The muscles that make the back wide.',
      [
        'wide-grip-lat-pulldown', // Wide-Grip Lat Pulldown
        'lBDjFxJ', // Pull-up
        'close-grip-lat-pulldown', // Close-Grip Lat Pulldown
        'kiJ4Z2K', // Assisted Pull-up
        'neutral-grip-pull-up', // Neutral-Grip Pull-up
        'banded-lat-pulldown', // Banded Lat Pulldown
      ],
      from: 8,
      to: 12,
    ),
    Essential(
      'back-row',
      'Middle of the back',
      'Row',
      'Pulling towards you makes the back thick.',
      [
        'fUBheHs', // Cable Seated Row
        'one-arm-dumbbell-row', // One-Arm Dumbbell Row
        '7I6LNUG', // Machine Seated Row
        'aaXr7ld', // T-Bar Row
        'eZyBC3j', // Barbell Bent Over Row
        'incline-row', // Incline Row
      ],
      from: 8,
      to: 12,
    ),
    Essential(
      'back-upper',
      'Upper back',
      'Face pull or raise',
      'Small muscles behind the shoulders that balance out all the pressing.',
      [
        'face-pull', // Face Pull
        'PbzNu7c', // Dumbbell Incline Y-raise
        'banded-face-pull', // Banded Face Pull
        'band-pull-apart', // Band Pull-Apart
        'prone-t-raise', // Prone T Raise
      ],
      from: 12,
      to: 15,
    ),
    Essential(
      'back-traps',
      'Traps',
      'Shrug',
      'Lift the shoulders straight up and hold for a second.',
      [
        'NJzBsGJ', // Dumbbell Shrug
        'dG7tG5y', // Barbell Shrug
        'Eg98Ft9', // Cable Shrug
        'OUQ0ZyW', // Smith Shrug
        'kettlebell-shrug', // Kettlebell Shrug
      ],
      from: 10,
      to: 15,
      extra: true,
    ),
    Essential(
      'back-lower',
      'Lower back',
      'Back extension',
      'Slow and controlled. It does not need heavy weight.',
      [
        '8urJS9b', // Back Extension
        'superman', // Superman
        'superman-hold', // Superman Hold
      ],
      from: 10,
      to: 15,
      extra: true,
    ),
  ],
  'Shoulders': [
    Essential(
      'shoulders-press',
      'Front of the shoulder',
      'Overhead press',
      'The main lift for the shoulders. Do it first.',
      [
        '3d7wHyd', // Seated Dumbbell Shoulder Press
        '67n3r98', // Lever Shoulder Press
        'kTbSH9h', // Barbell Seated Overhead Press
        '903mzG8', // Smith Shoulder Press
        'Xy4jlWA', // Dumbbell Arnold Press
        'pike-push-up', // Pike Push-up
      ],
      from: 6,
      to: 10,
    ),
    Essential(
      'shoulders-side',
      'Side of the shoulder',
      'Lateral raise',
      'This part makes the shoulders look wide. Light weight, clean reps.',
      [
        'DsgkuIt', // Dumbbell Lateral Raise
        'goJ6ezq', // Cable Lateral Raise
        'machine-lateral-raise', // Machine Lateral Raise
        'dumbbell-upright-row', // Dumbbell Upright Row
      ],
      from: 12,
      to: 20,
    ),
    Essential(
      'shoulders-rear',
      'Back of the shoulder',
      'Reverse fly',
      'Easy to forget, because presses hardly touch it.',
      [
        'myfUsKf', // Machine Reverse Fly
        'v1qBec9', // Dumbbell Rear Lateral Raise
        'aqvSOQE', // Cable Reverse Fly
        'lying-rear-lateral-raise', // Lying Rear Lateral Raise
        'band-reverse-fly', // Band Reverse Fly
      ],
      from: 12,
      to: 20,
    ),
  ],
  'biceps': [
    Essential(
      'biceps-main',
      'Whole biceps',
      'Classic curl',
      'The main lift for the biceps. Keep the elbows still.',
      [
        'NbVPDMW', // Dumbbell Biceps Curl
        '25GPyDY', // Barbell Curl
        'G08RZcQ', // Cable Curl
        'machine-biceps-curl', // Machine Biceps Curl
        'band-biceps-curl', // Band Biceps Curl
      ],
      from: 8,
      to: 12,
    ),
    Essential(
      'biceps-long',
      'Biceps, from a stretch',
      'Elbows behind the body',
      'The curl starts with the biceps fully stretched.',
      [
        'incline-dumbbell-curl', // Incline Dumbbell Curl
        'bayesian-cable-curl', // Bayesian Cable Curl
        'IENzBdA', // Barbell Drag Curl
      ],
      from: 8,
      to: 12,
      extra: true,
    ),
    Essential(
      'biceps-preacher',
      'Biceps, no swinging',
      'Elbows held in front',
      'With the arm supported, the rest of the body cannot help.',
      [
        'dumbbell-preacher-curl', // Dumbbell Preacher Curl
        'qOgPVf6', // Barbell Preacher Curl
        'cable-preacher-curl', // Cable Preacher Curl
        'gvsWLQw', // Dumbbell Concentration Curl
      ],
      from: 10,
      to: 15,
      extra: true,
    ),
    Essential(
      'biceps-hammer',
      'Under the biceps and forearm',
      'Hammer curl',
      'Thumbs up. Makes the whole arm look thicker.',
      [
        'slDvUAU', // Dumbbell Hammer Curl
        'HPlPoQA', // Cable Hammer Curl (With Rope)
        'cross-body-hammer-curl', // Cross-Body Hammer Curl
        'incline-hammer-curl', // Incline Hammer Curl
      ],
      from: 8,
      to: 12,
    ),
  ],
  'triceps': [
    Essential(
      'triceps-press',
      'Whole triceps',
      'Close press or dip',
      'The heavy one. Add it on days without presses for the chest or shoulders.',
      [
        'J6Dx1Mu', // Barbell Close-grip Bench Press
        'X6C6i5Y', // Triceps Dip
        'WcHl7ru', // Smith Close-grip Bench Press
        '7jGOBF3', // Dumbbell Close Grip Press
        'x6KpKpq', // Close-grip Push-up
      ],
      from: 6,
      to: 10,
      extra: true,
    ),
    Essential(
      'triceps-overhead',
      'Long head',
      'Arms overhead',
      'In a 12-week study, the triceps grew more with the arms overhead than with pushdowns.',
      [
        '2IxROQ1', // Cable Overhead Triceps Extension (Rope Attachment)
        'PdmaD0N', // Dumbbell Standing Triceps Extension
        'single-arm-dumbbell-tricep-extension', // Single Arm Dumbbell Tricep Extension
        'barbell-seated-overhead-triceps-extension', // Barbell Seated Overhead Triceps Extension
        'kettlebell-overhead-tricep-extension', // Kettlebell Overhead Triceps Extension
      ],
      from: 8,
      to: 12,
    ),
    Essential(
      'triceps-pushdown',
      'The other two heads',
      'Pushdown',
      'Elbows by your sides, only the forearms move.',
      [
        'rope-tricep-pushdown', // Rope Tricep Pushdown
        'v-bar-pushdown', // V-Bar Triceps Pushdown
        'single-arm-cable-pushdown', // Single-Arm Cable Pushdown
        'Ser9eQp', // Machine Triceps Extension
        'HEJ6DIX', // Dumbbell Triceps Kickback
      ],
      from: 10,
      to: 15,
    ),
  ],
  'forearm': [
    Essential(
      'forearm-inner',
      'Inner forearm',
      'Wrist curl',
      'Let the bar roll down to the fingers, then curl it up.',
      [
        '82LxxkW', // Barbell Wrist Curl
        'handgrip', // Handgrip
      ],
      from: 12,
      to: 20,
    ),
    Essential(
      'forearm-outer',
      'Outer forearm',
      'Reverse curl',
      'Palms down. Start lighter than you think.',
      [
        'LsZkfU6', // Barbell Reverse Wrist Curl
        'dumbbell-reverse-curl', // Dumbbell Reverse Curl
        'xNrS20v', // Barbell Reverse Curl
      ],
      from: 12,
      to: 15,
    ),
    Essential(
      'forearm-grip',
      'Grip',
      'Carry or hang',
      'A strong grip also helps with every pull.',
      [
        'kettlebell-farmer-carry', // Kettlebell Farmer Carry
        'dead-hang-hold', // Dead Hang
      ],
      extra: true,
    ),
  ],
  'Core': [
    Essential(
      'core-crunch',
      'Abs, from the top',
      'Crunch',
      'Bring the ribs towards the hips, not the elbows to the knees.',
      [
        'WW95auq', // Cable Kneeling Crunch
        'TFqbd8t', // Crunch Floor
        's8nrDXF', // Weighted Crunch
        'EZeDVzO', // Weighted Decline Sit-up
        'bicycle-crunch', // Bicycle Crunch
      ],
      from: 10,
      to: 15,
    ),
    Essential(
      'core-raise',
      'Abs, from below',
      'Leg raise',
      'Curl the hips up at the top, without swinging.',
      [
        'uWpxD4v', // Hanging Knee Raise
        'captains-chair-knee-raise', // Captain's Chair Knee Raise
        'lying-leg-raise', // Lying Leg Raise
        'QOA0FD0', // Hanging Leg Raise
        'RqOtqD7', // Reverse Crunch
      ],
      from: 10,
      to: 15,
      extra: true,
    ),
    Essential(
      'core-hold',
      'Deep core',
      'Hold still',
      'Keeps the lower back safe in squats and rows.',
      [
        'plank-hold', // Plank
        'dead-bug', // Dead Bug
        'hollow-body-hold', // Hollow Body Hold
        'VBAWRPG', // Weighted Front Plank
        '7M66AVi', // Barbell Rollerout
      ],
      from: 8,
      to: 12,
    ),
    Essential(
      'core-sides',
      'Sides',
      'Bend, twist or hold',
      'Do both sides the same.',
      [
        'side-plank-hold', // Side Plank
        'MvQPqVW', // Cable Woodchop
        'pallof-press', // Pallof Press
        'IpONWYv', // Dumbbell Side Bend
        'XVDdcoj', // Russian Twist
      ],
      from: 10,
      to: 15,
      extra: true,
    ),
  ],
  'Legs': [
    Essential(
      'legs-squat',
      'Front of the thighs',
      'Squat or press',
      'The main lift for the legs. Do it first.',
      [
        'qXTaZnJ', // Barbell Full Squat
        '7zdxRTl', // Leg Press
        'hack-squat-machine', // Hack Squat
        'NNoHCEA', // Smith Full Squat
        'yn8yg1r', // Dumbbell Goblet Squat
        'bulgarian-split-squat', // Bulgarian Split Squat
      ],
      from: 6,
      to: 10,
    ),
    Essential(
      'legs-hinge',
      'Hamstrings and glutes',
      'Romanian deadlift',
      'Push the hips back, with a flat back.',
      [
        'nUwVh7b', // Dumbbell Romanian Deadlift
        'wQ2c4XD', // Barbell Romanian Deadlift
        'UfePqpx', // Smith Romanian Deadlift
        'kettlebell-romanian-deadlift', // Kettlebell Romanian Deadlift
        'single-leg-romanian-deadlift', // Single-Leg Romanian Deadlift
      ],
      from: 8,
      to: 12,
    ),
    Essential(
      'legs-extension',
      'Front of the thighs, alone',
      'Leg extension',
      'Grows the one part of the thigh that squats hardly grow.',
      [
        'leg-extension', // Leg Extension
        'xdYPUtE', // Sissy Squat
        'wall-sit', // Wall Sit
      ],
      from: 10,
      to: 15,
    ),
    Essential(
      'legs-curl',
      'Back of the thighs',
      'Leg curl',
      'In a 12-week study, sitting curls grew the hamstrings more than lying ones.',
      [
        'seated-leg-curl', // Seated Leg Curl
        'C5jncD2', // Lying Leg Curl
        'stability-ball-hamstring-curl', // Stability Ball Hamstring Curl
        'FkBIE6a', // Dumbbell Lying Leg Curl
        'nordic-curl', // Nordic Curl
      ],
      from: 8,
      to: 12,
    ),
    Essential(
      'legs-glutes',
      'Glutes',
      'Hip thrust',
      'Squeeze hard at the top for a second.',
      [
        'hip-thrust', // Hip Thrust
        'CqhoytW', // Smith Hip Thrust
        'dumbbell-hip-thrust', // Dumbbell Hip Thrust
        'machine-glute-kickback', // Machine Glute Kickback
        'single-leg-glute-bridge', // Single-Leg Glute Bridge
      ],
      from: 8,
      to: 12,
      extra: true,
    ),
    Essential(
      'legs-calves',
      'Calves',
      'Raise with straight knees',
      'In a 12-week study, the calves grew far more standing than sitting.',
      [
        'ykUOVze', // Lever Standing Calf Raise
        'ywaNfuh', // Smith Calf Raise
        'IeDEXTe', // Leg Press Calf Raise
        '1kB3Wmk', // Dumbbell Single Leg Calf Raise
        'bJYHBIN', // Bodyweight Standing Calf Raise
      ],
      from: 10,
      to: 15,
    ),
  ],
};

String essentialGroupName(String group) => switch (group) {
      'biceps' || 'triceps' || 'forearm' => muscleLabel(group),
      _ => t.muscleGroupName(group),
    };

String essentialsName(String group) => '${essentialGroupName(group)} essentials';

/// The words around the choices. Kept here with the rest of the texts on the subject.
abstract final class EssentialText {
  static const tab = 'Essentials';
  static String title(int count) => 'Do $count exercises';
  static String newcomer(int easy) =>
      easy == 1 ? 'New to the gym? 1 is enough at first.' : 'New to the gym? $easy are enough at first.';
  static const fill = 'Choose for me';
  static String ready(String group) => 'Your ${essentialGroupName(group).toLowerCase()} workout is ready';
  static String amount(int exercises, int sets) => '$exercises exercises, $sets sets.';
  static const right = 'That is the right amount for one day.';
  static const plenty = 'That is more than you need, unless you train it only once a week.';
  static String choose(int count) => 'Choose your $count exercises';
  static String more(int left) => 'Choose $left more for the complete workout.';
  static String enoughForNow(int left) => 'Enough if you are new. Choose $left more for the complete workout.';
  static String willSave(String name) => 'You will also find it in Routines, as “$name”.';
  static String saved(String name) => 'Saved in Routines as “$name”.';
  static const oftenExtra = 'Train it twice a week. Only once? Add one of the extras below.';
  static const oftenSets = 'Train it twice a week. Only once? Do 4 sets of each instead of 3.';
  static const extras = 'Extras';
  static const extrasHint = 'You do not need these. Add one if you have time or want that part to grow more.';
  static const review = 'Did you like them?';
  static const reviewHint = 'Change what you did not enjoy. The next workout will have the new one.';
  static String nextTime(String name) => 'Next time: $name';
  static const like = 'I like it';
  static const change = 'Change';
  static const optionsHint = 'They all train the same part. Pick the one for the next workout.';
  static const justDone = 'You just did this one';
}
