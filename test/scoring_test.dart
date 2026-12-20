import 'package:flutter_test/flutter_test.dart';
import 'package:moraqaba/excel_import.dart';
import 'package:moraqaba/models.dart';
import 'package:moraqaba/state.dart';

void main() {
  late AppState s;
  late SchoolClass c;
  late Student a;
  late Student b;

  setUp(() {
    s = AppState();
    c = s.addClass(3)!;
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
    s.setExcused(c, s.eventsOf(c, a, 2026, 11).first, true);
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
    s.setNote(c, b, 'ربو');
    final back = SchoolClass.fromJson(c.toJson());
    expect(back.students.length, 2);
    expect(back.events.length, 1);
    expect(back.name, '3م1');
    expect(back.students.firstWhere((x) => x.id == b.id).note, 'ربو');
  });

  test('تسمية الأقسام تزيد بواحد وتتوقف عند 20', () {
    expect(s.addClass(2)!.name, '2م1');
    expect(s.addClass(2)!.name, '2م2');
    expect(s.addClass(2)!.name, '2م3');
    for (var i = 4; i <= 20; i++) {
      expect(s.addClass(2), isNotNull);
    }
    expect(s.addClass(2), isNull);
    expect(s.nextNumber(2), isNull);
  });

  test('قراءة أسماء الأقسام', () {
    expect(parseClassName('2م3')?.number, 3);
    expect(parseClassName(' ٢ م ٣ ')?.level, 2);
    expect(parseClassName('3AM2')?.level, 3);
    expect(parseClassName('5م1'), isNull);
    expect(parseClassName('2م21'), isNull);
    expect(parseClassName('قسم'), isNull);
  });

  test('الاسم 3 حروف على الأقل', () {
    expect(validName('علي'), isTrue);
    expect(validName('ع ل'), isFalse);
    expect(validName('عل'), isFalse);
  });

  test('الأوزان يجب أن تجمع 20', () {
    expect(
      s.setWeights({
        'absence': 4, 'participation': 4, 'behavior': 2,
        'supplies': 3, 'lessons': 2, 'applications': 5,
      }),
      isTrue,
    );
    expect(s.criteria[0].max, 4);
    expect(s.setWeights({'absence': 9}), isFalse);
  });

  test('خطة الاستيراد: عدة أقسام وتجاهل الأسماء القصيرة والمكررة', () {
    const pf = ParsedFile([
      ImportRow(last: 'سعدي', first: 'جميلة', classText: '2م1'),
      ImportRow(last: 'سعدي', first: 'جميلة', classText: '2م1'),
      ImportRow(last: 'مرابط', first: 'بلال', classText: '2م2'),
      ImportRow(last: 'عل', first: 'بلال', classText: '2م2'),
      ImportRow(last: 'قاسمي', first: 'حمزة'),
    ], false);
    final plan = buildPlan(s, pf);
    expect(plan.classes.length, 2);
    expect(plan.total, 2);
    expect(plan.badNames, 1);
    expect(plan.noClass, 1);
    expect(plan.classes.first.duplicates, 1);
    final n = applyImport(s, plan, splitHalves: true);
    expect(n, 2);
    expect(s.findClass(2, 1)!.students.length, 1);
  });

  test('استيراد إلى قسم محدد مع تقسيم نصفين', () {
    final rows = [
      for (final n in ['أحمد', 'بلال', 'جمال', 'حسان'])
        ImportRow(last: 'لقب$n', first: n),
    ];
    final target = s.addClass(1)!;
    final plan = buildPlan(s, ParsedFile(rows, false), target: target);
    applyImport(s, plan, splitHalves: true);
    expect(target.group(1).length, 2);
    expect(target.group(2).length, 2);
  });
}
