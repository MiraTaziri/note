import 'models.dart';

/// المعايير الافتراضية: المجموع 20
const defaultCriteria = <Criterion>[
  Criterion('absence', 'الحضور', 5, CriterionKind.deduct),
  Criterion('participation', 'المشاركة', 3, CriterionKind.add),
  Criterion('behavior', 'السلوك', 2, CriterionKind.deduct),
  Criterion('supplies', 'الأدوات', 3, CriterionKind.deduct),
  Criterion('lessons', 'الدروس', 2, CriterionKind.deduct),
  Criterion('applications', 'التطبيقات', 5, CriterionKind.graded),
];

const monthNames = [
  'جانفي', 'فيفري', 'مارس', 'أفريل', 'ماي', 'جوان',
  'جويلية', 'أوت', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

String fmt(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

String fmtDate(DateTime d) =>
    '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';

/// نقطة معيار لتلميذ في شهر معين، انطلاقا من عدد الأحداث المسجلة.
double computeScore(
  Criterion c,
  Iterable<ScoreEvent> events, {
  double? gradedValue,
}) {
  final n = events.where((e) => !e.excused).length;
  switch (c.kind) {
    case CriterionKind.deduct:
      return (c.max - n * c.step).clamp(0.0, c.max).toDouble();
    case CriterionKind.add:
      return (n * c.step).clamp(0.0, c.max).toDouble();
    case CriterionKind.graded:
      return (gradedValue ?? 0).clamp(0.0, c.max).toDouble();
  }
}
