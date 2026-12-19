import 'package:flutter_test/flutter_test.dart';
import 'package:moraqaba/models.dart';
import 'package:moraqaba/state.dart';

void main() {
  late AppState s;
  late SchoolClass c;
  late Student a;
  late Student b;

  setUp(() {
    s = AppState();
    c = s.addClass('3م2');
    a = s.addStudent(c, 'بن علي', 'أحمد', 1);
    b = s.addStudent(c, 'حداد', 'إيمان', 2);
    s.setSession(ClassSession(DateTime(2026, 11, 4), 1));
  });

  test('مجموع الأوزان 20', () {
    expect(s.totalWeight, 20);
  });

  test('كل غياب في حصة يخصم 0.5', () {
    final cr = s.criteria[0];
    for (var p = 1; p <= 4; p++) {
      s.setSession(ClassSession(DateTime(2026, 11, 4), p));
      s.toggle(c, a, cr);
    }
    expect(s.scoreOf(c, a, cr, year: 2026, month: 11), 3.0);
  });

  test('تبرير الغياب يعيد النقطة', () {
    final cr = s.criteria[0];
    s.toggle(c, a, cr);
    expect(s.scoreOf(c, a, cr, year: 2026, month: 11), 4.5);
    final e = s.eventsOf(c, a, 2026, 11).first;
    s.setExcused(c, e, true);
    expect(s.scoreOf(c, a, cr, year: 2026, month: 11), 5.0);
  });

  test('المشاركة لا تتجاوز 3', () {
    final cr = s.criteria[1];
    for (var i = 0; i < 10; i++) {
      s.addOne(c, a, cr);
    }
    expect(s.scoreOf(c, a, cr, year: 2026, month: 11), 3.0);
  });

  test('نقل تلميذ بين الفوجين', () {
    s.moveStudent(c, a, 2);
    expect(c.group(1).length, 0);
    expect(c.group(2).length, 2);
  });

  test('حذف تلميذ يحذف تسجيلاته', () {
    s.toggle(c, a, s.criteria[0]);
    s.removeStudent(c, a);
    expect(c.students.length, 1);
    expect(c.events.length, 0);
  });

  test('الترتيب الأبجدي', () {
    s.addStudent(c, 'أمين', 'زكرياء', 1);
    s.addStudent(c, 'تواتي', 'نور', 1);
    final names = c.sortedAll.map((x) => x.lastName).toList();
    expect(names, ['أمين', 'بن علي', 'تواتي', 'حداد']);
  });

  test('الحفظ والاسترجاع JSON', () {
    s.toggle(c, a, s.criteria[0]);
    final back = SchoolClass.fromJson(c.toJson());
    expect(back.students.length, 2);
    expect(back.events.length, 1);
    expect(back.name, '3م2');
  });
}
