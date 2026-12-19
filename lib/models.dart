/// أنواع المعايير:
/// deduct: يبدأ من الحد الأقصى وكل حالة تخصم (غياب، سلوك، أدوات، دروس)
/// add: يبدأ من 0 وكل حالة تضيف (المشاركة)
/// graded: يحدده الأستاذ يدويا (التطبيقات)
enum CriterionKind { deduct, add, graded }

class Criterion {
  const Criterion(this.key, this.name, this.max, this.kind, {this.step = 0.5});

  final String key;
  final String name;
  final double max;
  final CriterionKind kind;
  final double step;
}

class Student {
  const Student({
    required this.number,
    required this.lastName,
    required this.firstName,
    this.absenceExcused = false,
    this.note,
  });

  final int number;
  final String lastName;
  final String firstName;

  /// حالة خاصة: غياباته لا تُخصم (مثلا شهادة طبية)
  final bool absenceExcused;
  final String? note;

  String get fullName => '$lastName $firstName';
}

/// حصة = تاريخ + رقم الحصة في اليوم
class ClassSession {
  const ClassSession(this.date, this.period);

  final DateTime date;
  final int period;

  String get key => '${date.year}-${date.month}-${date.day}#$period';
}

class ScoreEvent {
  const ScoreEvent({
    required this.studentNumber,
    required this.criterionKey,
    required this.session,
    this.excused = false,
  });

  final int studentNumber;
  final String criterionKey;
  final ClassSession session;

  /// غياب مبرَّر: يُسجَّل لكنه لا يُخصم
  final bool excused;
}
