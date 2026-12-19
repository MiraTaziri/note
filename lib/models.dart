enum CriterionKind { deduct, add, graded }

class Criterion {
  const Criterion(this.key, this.name, this.max, this.kind, {this.step = 0.5});

  final String key;
  final String name;
  final double max;
  final CriterionKind kind;
  final double step;
}

String _dateStr(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class Student {
  Student({
    required this.id,
    required this.lastName,
    required this.firstName,
    required this.group,
  });

  final String id;
  String lastName;
  String firstName;

  /// الفوج: 1 أو 2
  int group;

  String get fullName => '$lastName $firstName';

  Map<String, dynamic> toJson() =>
      {'id': id, 'l': lastName, 'f': firstName, 'g': group};

  factory Student.fromJson(Map<String, dynamic> j) => Student(
        id: j['id'] as String,
        lastName: j['l'] as String,
        firstName: j['f'] as String,
        group: j['g'] as int,
      );
}

String _norm(String s) => s.replaceAll(' ', '').toLowerCase();

/// الترتيب الأبجدي: اللقب ثم الاسم
int compareStudents(Student a, Student b) {
  final c = _norm(a.lastName).compareTo(_norm(b.lastName));
  return c != 0 ? c : _norm(a.firstName).compareTo(_norm(b.firstName));
}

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

class SchoolClass {
  SchoolClass({
    required this.id,
    required this.name,
    List<Student>? students,
    List<ScoreEvent>? events,
    Map<String, double>? graded,
  })  : students = students ?? [],
        events = events ?? [],
        graded = graded ?? {};

  final String id;
  String name;
  final List<Student> students;
  final List<ScoreEvent> events;
  final Map<String, double> graded;

  /// تلاميذ فوج واحد بالترتيب الأبجدي
  List<Student> group(int g) =>
      (students.where((s) => s.group == g).toList()..sort(compareStudents));

  /// كل تلاميذ القسم بالترتيب الأبجدي
  List<Student> get sortedAll => (students.toList()..sort(compareStudents));

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'students': students.map((s) => s.toJson()).toList(),
        'events': events.map((e) => e.toJson()).toList(),
        'graded': graded,
      };

  factory SchoolClass.fromJson(Map<String, dynamic> j) => SchoolClass(
        id: j['id'] as String,
        name: j['name'] as String,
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
