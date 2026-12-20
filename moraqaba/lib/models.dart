enum CriterionKind { deduct, add, graded }

class Criterion {
  const Criterion(this.key, this.name, this.max, this.kind, {this.step = 0.5});

  final String key;
  final String name;
  final double max;
  final CriterionKind kind;
  final double step;
}

const kTotalPoints = 20.0;
const kMinNameLetters = 3;
const kMaxClassesPerLevel = 20;

String _dateStr(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// يحوّل الأرقام العربية والفارسية إلى 0-9
String normDigits(String s) {
  final sb = StringBuffer();
  for (final r in s.runes) {
    if (r >= 0x0660 && r <= 0x0669) {
      sb.writeCharCode(0x30 + r - 0x0660);
    } else if (r >= 0x06F0 && r <= 0x06F9) {
      sb.writeCharCode(0x30 + r - 0x06F0);
    } else {
      sb.writeCharCode(r);
    }
  }
  return sb.toString();
}

String normName(String s) => s.replaceAll(RegExp(r'\s+'), '').toLowerCase();

/// الاسم أو اللقب: 3 حروف على الأقل (دون احتساب الفراغات)
bool validName(String s) =>
    s.replaceAll(RegExp(r'\s'), '').runes.length >= kMinNameLetters;

String nameKey(String last, String first) =>
    '${normName(last)}|${normName(first)}';

class ClassKey {
  const ClassKey(this.level, this.number);

  final int level;
  final int number;
}

final _classRe = RegExp(r'^([1-4])(?:متوسط|م|am|m)(\d{1,2})$');

/// يقرأ أسماء مثل: 2م3، 2 م 3، ٢م٣، 2AM3
ClassKey? parseClassName(String raw) {
  final s = normDigits(raw)
      .toLowerCase()
      .replaceAll(RegExp(r'[\s_\-\.]'), '');
  final m = _classRe.firstMatch(s);
  if (m == null) return null;
  final level = int.parse(m.group(1)!);
  final number = int.parse(m.group(2)!);
  if (number < 1 || number > kMaxClassesPerLevel) return null;
  return ClassKey(level, number);
}

class Student {
  Student({
    required this.id,
    required this.lastName,
    required this.firstName,
    required this.group,
    this.note,
  });

  final String id;
  String lastName;
  String firstName;

  /// الفوج: 1 أو 2
  int group;

  /// حالة خاصة / ملاحظة
  String? note;

  String get fullName => '$lastName $firstName';

  Map<String, dynamic> toJson() => {
        'id': id,
        'l': lastName,
        'f': firstName,
        'g': group,
        if (note != null && note!.isNotEmpty) 'n': note,
      };

  factory Student.fromJson(Map<String, dynamic> j) => Student(
        id: j['id'] as String,
        lastName: j['l'] as String,
        firstName: j['f'] as String,
        group: j['g'] as int,
        note: j['n'] as String?,
      );
}

int compareNames(String al, String af, String bl, String bf) {
  final c = normName(al).compareTo(normName(bl));
  return c != 0 ? c : normName(af).compareTo(normName(bf));
}

/// الترتيب الأبجدي: اللقب ثم الاسم
int compareStudents(Student a, Student b) =>
    compareNames(a.lastName, a.firstName, b.lastName, b.firstName);

/// حصة = تاريخ + رقم الحصة في اليوم
class ClassSession {
  const ClassSession(this.date, this.period);

  final DateTime date;
  final int period;

  String get key => '${date.year}-${date.month}-${date.day}#$period';
}

class ScoreEvent {
  ScoreEvent({
    required this.studentId,
    required this.criterionKey,
    required this.date,
    required this.period,
    this.excused = false,
  });

  final String studentId;
  final String criterionKey;
  final DateTime date;
  final int period;

  /// غياب مبرَّر: يبقى مسجلا لكنه لا يُخصم
  bool excused;

  String get sessionKey => '${date.year}-${date.month}-${date.day}#$period';

  Map<String, dynamic> toJson() => {
        's': studentId,
        'c': criterionKey,
        'd': _dateStr(date),
        'p': period,
        if (excused) 'x': true,
      };

  factory ScoreEvent.fromJson(Map<String, dynamic> j) => ScoreEvent(
        studentId: j['s'] as String,
        criterionKey: j['c'] as String,
        date: DateTime.parse(j['d'] as String),
        period: j['p'] as int,
        excused: (j['x'] as bool?) ?? false,
      );
}

/// حصة في جدول الأستاذ الأسبوعي
class Slot {
  Slot({
    required this.weekday,
    required this.period,
    required this.classId,
    required this.group,
  });

  /// 1 = الإثنين ... 7 = الأحد (نفس DateTime.weekday)
  final int weekday;
  final int period;
  final String classId;
  final int group;

  Map<String, dynamic> toJson() =>
      {'w': weekday, 'p': period, 'c': classId, 'g': group};

  factory Slot.fromJson(Map<String, dynamic> j) => Slot(
        weekday: j['w'] as int,
        period: j['p'] as int,
        classId: j['c'] as String,
        group: j['g'] as int,
      );
}

class SchoolClass {
  SchoolClass({
    required this.id,
    required this.level,
    required this.number,
    List<Student>? students,
    List<ScoreEvent>? events,
    Map<String, double>? graded,
  })  : students = students ?? [],
        events = events ?? [],
        graded = graded ?? {};

  final String id;

  /// المستوى 1..4
  final int level;

  /// رقم القسم 1..20
  final int number;
  final List<Student> students;
  final List<ScoreEvent> events;
  final Map<String, double> graded;

  String get name => '${level}م$number';

  /// تلاميذ فوج واحد بالترتيب الأبجدي
  List<Student> group(int g) =>
      (students.where((s) => s.group == g).toList()..sort(compareStudents));

  /// كل تلاميذ القسم بالترتيب الأبجدي
  List<Student> get sortedAll => (students.toList()..sort(compareStudents));

  Map<String, dynamic> toJson() => {
        'id': id,
        'level': level,
        'number': number,
        'students': students.map((s) => s.toJson()).toList(),
        'events': events.map((e) => e.toJson()).toList(),
        'graded': graded,
      };

  factory SchoolClass.fromJson(Map<String, dynamic> j) => SchoolClass(
        id: j['id'] as String,
        level: (j['level'] as int?) ?? 1,
        number: (j['number'] as int?) ?? 1,
        students: (j['students'] as List)
            .map((e) => Student.fromJson(e as Map<String, dynamic>))
            .toList(),
        events: (j['events'] as List)
            .map((e) => ScoreEvent.fromJson(e as Map<String, dynamic>))
            .toList(),
        graded: (j['graded'] as Map)
            .map((k, v) => MapEntry(k as String, (v as num).toDouble())),
      );
}

int compareClasses(SchoolClass a, SchoolClass b) {
  final c = a.level.compareTo(b.level);
  return c != 0 ? c : a.number.compareTo(b.number);
}
