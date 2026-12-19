import 'package:flutter_test/flutter_test.dart';
import 'package:moraqaba/models.dart';
import 'package:moraqaba/scoring.dart';
import 'package:moraqaba/state.dart';

void main() {
  AppState make() => AppState(
        students: const [
          Student(number: 1, lastName: 'أ', firstName: 'ب'),
          Student(number: 2, lastName: 'ج', firstName: 'د', absenceExcused: true),
        ],
        criteria: defaultCriteria,
        session: ClassSession(DateTime(2026, 11, 4), 1),
      );

  test('مجموع الأوزان 20', () {
    expect(make().totalWeight, 20);
  });

  test('كل غياب يخصم 0.5', () {
    final s = make();
    final a = s.criteria.first;
    for (var p = 1; p <= 4; p++) {
      s.session = ClassSession(DateTime(2026, 11, 4), p);
      s.toggle(s.students[0], a);
    }
    expect(s.scoreOf(s.students[0], a, year: 2026, month: 11), 3.0);
  });

  test('الغياب المبرر لا يُخصم', () {
    final s = make();
    final a = s.criteria.first;
    s.toggle(s.students[1], a);
    expect(s.scoreOf(s.students[1], a, year: 2026, month: 11), 5.0);
  });

  test('المشاركة لا تتجاوز 3', () {
    final s = make();
    final p = s.criteria[1];
    for (var i = 0; i < 10; i++) {
      s.addOne(s.students[0], p);
    }
    expect(s.scoreOf(s.students[0], p, year: 2026, month: 11), 3.0);
  });
}
