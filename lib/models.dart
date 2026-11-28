enum Measure {
  load('配重与次数'),
  reps('自重或弹力带次数'),
  assist('辅助重量与次数'),
  time('时长'),
  cardio('时长与距离');

  const Measure(this.label);
  final String label;
  bool get hasLoad => this == load || this == assist;
  bool get isTimed => this == time || this == cardio;
  String get loadLabel => this == assist ? '辅助重量 kg' : '重量 kg';
}

typedef Json = Map<String, dynamic>;

DateTime dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);
String dayKey(DateTime value) =>
    '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
String dayLabel(DateTime value) => '${value.month}月${value.day}日';
DateTime offsetDay(DateTime date, int offset) =>
    DateTime(date.year, date.month, date.day + offset);
DateTime startOfWeek(DateTime date) => offsetDay(date, 1 - date.weekday);

const weekdays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
const meals = ['早餐', '午餐', '晚餐', '加餐'];
const bodyAreas = ['胸', '背', '肩', '手臂', '臀', '腿', '核心'];
const muscleNames = {
  'chest': '胸大肌',
  'lats': '背阔肌',
  'upperBack': '斜方肌与菱形肌（上背）',
  'lowBack': '竖脊肌',
  'frontDelt': '三角肌前束',
  'sideDelt': '三角肌中束',
  'rearDelt': '三角肌后束',
  'biceps': '肱二头肌',
  'triceps': '肱三头肌',
  'forearm': '前臂肌群',
  'abs': '腹直肌',
  'oblique': '腹斜肌',
  'glute': '臀大肌',
  'gluteSide': '臀中肌',
  'quads': '股四头肌',
  'hamstrings': '腘绳肌',
  'calves': '小腿后侧肌群',
};
const muscleAreas = {
  'chest': '胸',
  'lats': '背',
  'upperBack': '背',
  'lowBack': '背',
  'frontDelt': '肩',
  'sideDelt': '肩',
  'rearDelt': '肩',
  'biceps': '手臂',
  'triceps': '手臂',
  'forearm': '手臂',
  'abs': '核心',
  'oblique': '核心',
  'glute': '臀',
  'gluteSide': '臀',
  'quads': '腿',
  'hamstrings': '腿',
  'calves': '腿',
};

String number(num value) => value
    .toStringAsFixed(value % 1 == 0 ? 0 : 2)
    .replaceFirstMapped(RegExp(r'(\.\d*?[1-9])0+$'), (match) => match[1]!)
    .replaceFirst(RegExp(r'\.00$'), '');
String clockText(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';
double? decimal(String text) {
  final value = double.tryParse(text.trim().replaceAll(',', '.'));
  return value != null && value.isFinite ? value : null;
}

const noEquipment = '无器械';
String equipmentLabel(String value) => value == '徒手' ? noEquipment : value;

const overhandPulldownId = 'lat-pulldown';

enum OverhandPulldownGrip {
  wide('宽距正握', overhandPulldownId, [
    '掌心朝前，双手比肩宽。调好腿垫，双脚踩稳，选择肩部舒服的握距。',
    '躯干保持稳定，让手肘从身体两侧向下走，拉杆经过头前并靠近上胸。',
    '控制回程，手臂在舒适范围内伸展，保持双手握距。',
  ], '握得过宽会缩短可控行程。避免把拉杆拉到颈后或用后仰借力。'),
  narrow('窄距正握', 'lat-pulldown-narrow', [
    '掌心朝前，双手约与肩同宽。坐稳，固定大腿，让手腕与前臂大致对齐。',
    '手肘沿躯干两侧向下，保持比宽距更贴近身体，把拉杆拉向上胸。',
    '慢慢伸臂回程，保持躯干角度，在可控范围内完成行程。',
  ], '别把手挤在一起或刻意夹肘。避免靠弯手腕和后仰完成下拉。');

  const OverhandPulldownGrip(
    this.label,
    this.mediaId,
    this.steps,
    this.mistake,
  );
  final String label, mediaId, mistake;
  final List<String> steps;
}

class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.measure,
    this.aliases = const [],
    this.equipment = '',
    this.primary = const [],
    this.secondary = const [],
    this.steps = const [],
    this.grips = const {},
    this.mistake = '',
    this.builtIn = false,
    this.isStretch = false,
  });

  factory Exercise.fromJson(Json json) => Exercise(
    id: json['id'] as String,
    name:
        json['builtIn'] == true &&
            json['id'] == 'bridge' &&
            json['name'] == '徒手臀桥'
        ? '无器械臀桥'
        : json['name'] as String,
    measure: Measure.values.byName(json['measure'] as String),
    aliases: List<String>.from(json['aliases'] as List),
    equipment: equipmentLabel(json['equipment'] as String),
    primary: List<String>.from(json['primary'] as List),
    secondary: List<String>.from(json['secondary'] as List),
    steps: List<String>.from(json['steps'] as List),
    grips: Map<String, String>.from(json['grips'] as Map? ?? const {}),
    mistake: json['mistake'] as String,
    builtIn: json['builtIn'] as bool? ?? false,
    isStretch: json['isStretch'] as bool? ?? false,
  );
  final String id, name, equipment, mistake;
  final Measure measure;
  final List<String> aliases, primary, secondary, steps;
  final Map<String, String> grips;
  final bool builtIn, isStretch;
  bool get supportsGrip => builtIn && id == overhandPulldownId;
  String get area => primary
      .map((m) => muscleAreas[m])
      .whereType<String>()
      .toSet()
      .join(' · ');
  String get metadata => [
    area,
    equipment,
    if (isStretch) '拉伸',
  ].where((part) => part.isNotEmpty).join(' · ');
  String get loadHint => measure == Measure.assist
      ? '器械显示的辅助重量'
      : equipment == '哑铃'
      ? '单只哑铃重量'
      : equipment == '杠铃'
      ? '含杆总重量'
      : '器械显示的配重';

  bool matches(
    String query,
    String? area,
    String? gear,
    bool includeSecondary,
  ) {
    String normalize(String value) => value
        .toLowerCase()
        .replaceAll('徒手', noEquipment)
        .replaceAll(RegExp(r'[\s·、_()（）-]+'), '');
    final terms = query.trim().split(RegExp(r'\s+')).map(normalize);
    final keywords = [
      name,
      ...aliases,
      equipment,
      this.area,
      if (isStretch) '拉伸',
    ].map(normalize).join(' ');
    final muscles = includeSecondary ? [...primary, ...secondary] : primary;
    return terms.every(keywords.contains) &&
        (area == null || muscles.any((m) => muscleAreas[m] == area)) &&
        (gear == null || equipment == equipmentLabel(gear));
  }

  Json toJson() => {
    'id': id,
    'name': name,
    'measure': measure.name,
    'aliases': aliases,
    'equipment': equipment,
    'primary': primary,
    'secondary': secondary,
    'steps': steps,
    if (grips.isNotEmpty) 'grips': grips,
    'mistake': mistake,
    'builtIn': builtIn,
    if (isStretch) 'isStretch': true,
  };
}

class Target {
  const Target(
    this.exercise, {
    this.sets = 3,
    this.amount = 10,
    this.load,
    this.distance,
    this.grip,
  });

  factory Target.fromJson(Json json) => Target(
    Exercise.fromJson(json['exercise'] as Json),
    sets: json['sets'] as int,
    amount: json['amount'] as int,
    load: (json['load'] as num?)?.toDouble(),
    distance: (json['distance'] as num?)?.toDouble(),
    grip: OverhandPulldownGrip.values.asNameMap()[json['grip']],
  );
  final Exercise exercise;
  final int sets, amount;
  final double? load, distance;
  final OverhandPulldownGrip? grip;
  OverhandPulldownGrip get plannedGrip => grip ?? OverhandPulldownGrip.wide;
  String get label => exercise.measure == Measure.cardio
      ? '${amount ~/ 60} 分钟'
      : '$sets 组 × $amount ${exercise.measure.isTimed ? '秒' : '次'}'
            '${load == null ? '' : ' · ${number(load!)} kg'}';

  Json toJson() => {
    'exercise': exercise.toJson(),
    'sets': sets,
    'amount': amount,
    'load': load,
    'distance': distance,
    if (grip != null) 'grip': grip!.name,
  };
}

class Plan {
  const Plan(this.id, this.name, this.days, this.targets);
  factory Plan.fromJson(Json j) => Plan(
    j['id'] as String,
    j['name'] as String,
    List<int>.from(j['days'] as List),
    (j['targets'] as List<dynamic>)
        .map((v) => Target.fromJson(v as Json))
        .toList(),
  );
  final String id, name;
  final List<int> days;
  final List<Target> targets;
  Json toJson() => {
    'id': id,
    'name': name,
    'days': days,
    'targets': targets.map((v) => v.toJson()).toList(),
  };
}

class ScheduleChange {
  const ScheduleChange(this.id, this.planId, this.originalDay, this.movedDay);
  factory ScheduleChange.fromJson(Json j) => ScheduleChange(
    j['id'] as String,
    j['planId'] as String,
    j['originalDay'] as String,
    j['movedDay'] as String?,
  );
  final String id, planId, originalDay;
  final String? movedDay;
  Json toJson() => {
    'id': id,
    'planId': planId,
    'originalDay': originalDay,
    'movedDay': movedDay,
  };
}

class ScheduledPlan {
  const ScheduledPlan(this.plan, this.day, this.slot);
  final Plan plan;
  final String day, slot;
}

class SetEntry {
  SetEntry(
    this.id, {
    this.load,
    this.amount,
    this.distance,
    this.done = false,
    this.grip,
  });
  factory SetEntry.fromJson(Json j) => SetEntry(
    j['id'] as String,
    load: (j['load'] as num?)?.toDouble(),
    amount: j['amount'] as int?,
    distance: (j['distance'] as num?)?.toDouble(),
    done: j['done'] as bool,
    grip: OverhandPulldownGrip.values.asNameMap()[j['grip']],
  );
  final String id;
  double? load, distance;
  int? amount;
  bool done;
  OverhandPulldownGrip? grip;

  bool valid(Measure measure) =>
      (amount ?? 0) > 0 && (!measure.hasLoad || load != null && load! >= 0);

  String display(Measure measure) {
    if (measure == Measure.cardio) {
      final seconds = amount ?? 0;
      final time = seconds % 60 == 0
          ? '${seconds ~/ 60} 分钟'
          : '${seconds ~/ 60} 分 ${seconds % 60} 秒';
      return '$time${distance == null ? '' : ' · ${number(distance!)} km'}';
    }
    if (measure == Measure.time) return '${amount ?? 0} 秒';
    if (measure.hasLoad && load != null) {
      return '${measure == Measure.assist ? '辅助 ' : ''}${number(load!)} kg × ${amount ?? 0}';
    }
    return '${amount ?? 0} 次';
  }

  Json toJson() => {
    'id': id,
    'load': load,
    'amount': amount,
    'distance': distance,
    'done': done,
    if (grip != null) 'grip': grip!.name,
  };
}

class LoggedExercise {
  LoggedExercise(this.id, this.target, this.sets, {this.sessionGrip});
  factory LoggedExercise.fromJson(Json j) => LoggedExercise(
    j['id'] as String,
    Target.fromJson(j['target'] as Json),
    (j['sets'] as List<dynamic>)
        .map((v) => SetEntry.fromJson(v as Json))
        .toList(),
    sessionGrip: OverhandPulldownGrip.values.asNameMap()[j['sessionGrip']],
  );
  final String id;
  final Target target;
  final List<SetEntry> sets;
  OverhandPulldownGrip? sessionGrip;
  OverhandPulldownGrip get defaultGrip => sessionGrip ?? target.plannedGrip;
  Exercise get exercise => target.exercise;
  Iterable<SetEntry> get completed =>
      sets.where((s) => s.done && s.valid(exercise.measure));
  Json toJson() => {
    'id': id,
    'target': target.toJson(),
    'sets': sets.map((s) => s.toJson()).toList(),
    if (sessionGrip != null) 'sessionGrip': sessionGrip!.name,
  };
}

class Workout {
  Workout(
    this.id,
    this.name,
    this.day,
    this.startedAt,
    this.exercises, {
    this.slot,
    this.savedAt,
    this.activeCalories,
    this.strengthMinutes,
  });
  factory Workout.fromJson(Json j) => Workout(
    j['id'] as String,
    j['name'] as String,
    j['day'] as String,
    DateTime.parse(j['startedAt'] as String),
    (j['exercises'] as List<dynamic>)
        .map((v) => LoggedExercise.fromJson(v as Json))
        .toList(),
    slot: j['slot'] as String?,
    activeCalories: (j['activeCalories'] as num?)?.toDouble(),
    strengthMinutes: (j['strengthMinutes'] as num?)?.toDouble(),
    savedAt: j['savedAt'] == null
        ? null
        : DateTime.parse(j['savedAt'] as String),
  );
  final String id;
  String name, day;
  final DateTime startedAt;
  final String? slot;
  DateTime? savedAt;
  double? activeCalories, strengthMinutes;
  final List<LoggedExercise> exercises;
  int get completedGroups => exercises
      .where((e) => e.exercise.measure != Measure.cardio)
      .fold(0, (count, e) => count + e.completed.length);
  bool get hasResults => exercises.any((e) => e.completed.isNotEmpty);
  Json toJson() => {
    'id': id,
    'name': name,
    'day': day,
    'startedAt': startedAt.toIso8601String(),
    'savedAt': savedAt?.toIso8601String(),
    'slot': slot,
    if (activeCalories != null) 'activeCalories': activeCalories,
    if (strengthMinutes != null) 'strengthMinutes': strengthMinutes,
    'exercises': exercises.map((v) => v.toJson()).toList(),
  };
  Workout copy() => Workout.fromJson(toJson());
}

class DayReport {
  DayReport(this.day, Iterable<Workout> entries)
    : sessions =
          entries
              .where((w) => w.day == day && w.savedAt != null && w.hasResults)
              .toList()
            ..sort((a, b) => a.startedAt.compareTo(b.startedAt));
  final String day;
  final List<Workout> sessions;
  int get groupCount =>
      sessions.fold(0, (count, w) => count + w.completedGroups);
  int get exerciseCount => sessions
      .expand((w) => w.exercises)
      .where((e) => e.completed.isNotEmpty)
      .map((e) => e.exercise.id)
      .toSet()
      .length;
  int get recordedSeconds => sessions
      .expand((workout) => workout.exercises)
      .where((item) => item.exercise.measure.isTimed)
      .expand((item) => item.completed)
      .fold(0, (time, entry) => time + (entry.amount ?? 0));
}

class WaterEntry {
  const WaterEntry(this.id, this.day, this.amount);
  factory WaterEntry.fromJson(Json j) =>
      WaterEntry(j['id'] as String, j['day'] as String, j['amount'] as int);
  final String id, day;
  final int amount;
  Json toJson() => {'id': id, 'day': day, 'amount': amount};
}

class ReminderSettings {
  const ReminderSettings({
    this.enabled = false,
    this.goal = 1800,
    this.cup = 250,
    this.start = 540,
    this.end = 1200,
    this.interval = 120,
    this.fixed = const [],
  });

  factory ReminderSettings.fromJson(Json j) => ReminderSettings(
    enabled: j['enabled'] as bool,
    goal: j['goal'] as int,
    cup: j['cup'] as int,
    start: j['start'] as int,
    end: j['end'] as int,
    interval: j['interval'] as int,
    fixed: List<int>.from(j['fixed'] as List? ?? []),
  );
  final bool enabled;
  final int goal, cup, start, end, interval;
  final List<int> fixed;

  List<int> get minutes => fixed.isNotEmpty
      ? (fixed.toSet().toList()..sort())
      : [for (int m = start; m <= end; m += interval) m];
  Json toJson() => {
    'enabled': enabled,
    'goal': goal,
    'cup': cup,
    'start': start,
    'end': end,
    'interval': interval,
    'fixed': fixed,
  };
}

class WeightEntry {
  const WeightEntry(this.id, this.day, this.kg, this.at);
  factory WeightEntry.fromJson(Json j) => WeightEntry(
    j['id'] as String,
    j['day'] as String,
    (j['kg'] as num).toDouble(),
    DateTime.parse(j['at'] as String),
  );
  final String id, day;
  final double kg;
  final DateTime at;
  Json toJson() => {'id': id, 'day': day, 'kg': kg, 'at': at.toIso8601String()};
}

enum FoodUnit {
  grams('g'),
  milliliters('mL');

  const FoodUnit(this.label);
  final String label;
}

class FoodEntry {
  const FoodEntry(
    this.id,
    this.day,
    this.meal,
    this.name,
    this.amount,
    this.calories, {
    this.protein,
    this.carbs,
    this.fat,
    this.unit = FoodUnit.grams,
    this.source,
  });
  factory FoodEntry.fromJson(Json j) => FoodEntry(
    j['id'] as String,
    j['day'] as String,
    j['meal'] as int,
    j['name'] as String,
    ((j['amount'] ?? j['grams']) as num).toDouble(),
    (j['calories'] as num?)?.toDouble(),
    protein: (j['protein'] as num?)?.toDouble(),
    carbs: (j['carbs'] as num?)?.toDouble(),
    fat: (j['fat'] as num?)?.toDouble(),
    unit: FoodUnit.values.asNameMap()[j['unit']] ?? FoodUnit.grams,
    source: j['source'] as String?,
  );
  final String id, day, name;
  final int meal;
  final double amount;
  final FoodUnit unit;
  final String? source;
  final double? calories, protein, carbs, fat;
  Json toJson() => {
    'id': id,
    'day': day,
    'meal': meal,
    'name': name,
    'amount': amount,
    if (unit != FoodUnit.grams) 'unit': unit.name,
    if (source != null) 'source': source,
    'calories': calories,
    'protein': protein,
    'carbs': carbs,
    'fat': fat,
  };
}
