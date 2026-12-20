import 'dart:io';

import 'package:excel/excel.dart' as xl;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'models.dart';
import 'scoring.dart';
import 'state.dart';

xl.TextCellValue _t(String s) => xl.TextCellValue(s);

/// ملف Excel لقسم وشهر: ثلاث أوراق (النقاط، الغيابات، ملاحظات).
/// التلاميذ مرتبون أبجديا (اللقب ثم الاسم) لكل القسم.
List<int> buildClassWorkbook(AppState s, SchoolClass c, int year, int month) {
  final book = xl.Excel.createExcel();
  book.rename('Sheet1', 'النقاط');
  final students = c.sortedAll;

  // ---- النقاط ----
  final pts = book['النقاط'];
  pts.isRTL = true;
  pts.appendRow(<xl.CellValue?>[
    _t('القسم ${c.name} — ${monthNames[month - 1]} $year'),
    if (s.teacherName.isNotEmpty) _t('الأستاذ: ${s.teacherName}'),
    if (s.subject.isNotEmpty) _t('المادة: ${s.subject}'),
  ]);
  pts.appendRow(<xl.CellValue?>[
    _t('الرقم'),
    _t('اللقب'),
    _t('الاسم'),
    _t('الفوج'),
    for (final cr in s.criteria) _t('${cr.name}/${fmt(cr.max)}'),
    _t('المجموع/${fmt(s.totalWeight)}'),
  ]);
  for (var i = 0; i < students.length; i++) {
    final st = students[i];
    pts.appendRow(<xl.CellValue?>[
      xl.IntCellValue(i + 1),
      _t(st.lastName),
      _t(st.firstName),
      xl.IntCellValue(st.group),
      for (final cr in s.criteria)
        xl.DoubleCellValue(s.scoreOf(c, st, cr, year: year, month: month)),
      xl.DoubleCellValue(s.totalOf(c, st, year: year, month: month)),
    ]);
  }

  // ---- الغيابات ----
  final abs = book['الغيابات'];
  abs.isRTL = true;
  abs.appendRow(<xl.CellValue?>[
    _t('اللقب'),
    _t('الاسم'),
    _t('الفوج'),
    _t('التاريخ'),
    _t('الحصة'),
    _t('مبرَّر'),
  ]);
  final byId = {for (final st in c.students) st.id: st};
  final events = c.events
      .where((e) =>
          e.criterionKey == 'absence' &&
          e.date.year == year &&
          e.date.month == month &&
          byId.containsKey(e.studentId))
      .toList()
    ..sort((a, b) {
      final d = a.date.compareTo(b.date);
      if (d != 0) return d;
      final p = a.period.compareTo(b.period);
      if (p != 0) return p;
      return compareStudents(byId[a.studentId]!, byId[b.studentId]!);
    });
  for (final e in events) {
    final st = byId[e.studentId]!;
    abs.appendRow(<xl.CellValue?>[
      _t(st.lastName),
      _t(st.firstName),
      xl.IntCellValue(st.group),
      _t(fmtDate(e.date)),
      xl.IntCellValue(e.period),
      _t(e.excused ? 'نعم' : ''),
    ]);
  }

  // ---- ملاحظات (الحالات الخاصة) ----
  final notes = book['ملاحظات'];
  notes.isRTL = true;
  notes.appendRow(<xl.CellValue?>[
    _t('اللقب'),
    _t('الاسم'),
    _t('الفوج'),
    _t('الملاحظة'),
  ]);
  for (final st in students) {
    final n = st.note;
    if (n == null || n.isEmpty) continue;
    notes.appendRow(<xl.CellValue?>[
      _t(st.lastName),
      _t(st.firstName),
      xl.IntCellValue(st.group),
      _t(n),
    ]);
  }

  return book.save() ?? <int>[];
}

Future<XFile> _writeFile(String name, List<int> bytes) async {
  final dir = await getTemporaryDirectory();
  final f = File('${dir.path}/$name');
  await f.writeAsBytes(bytes, flush: true);
  return XFile(
    f.path,
    mimeType:
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  );
}

/// يصدّر ملفا لكل قسم (بدون الأقسام الفارغة) ويفتح قائمة المشاركة.
/// يرجع false إذا لم يوجد ما يُصدَّر.
Future<bool> exportClasses(
  AppState s,
  List<SchoolClass> classes,
  int year,
  int month,
) async {
  final files = <XFile>[];
  final mm = month.toString().padLeft(2, '0');
  for (final c in classes) {
    if (c.students.isEmpty) continue;
    final bytes = buildClassWorkbook(s, c, year, month);
    if (bytes.isEmpty) continue;
    files.add(await _writeFile('moraqaba_${c.level}m${c.number}_$year-$mm.xlsx', bytes));
  }
  if (files.isEmpty) return false;
  await Share.shareXFiles(files, subject: 'نقاط المراقبة المستمرة');
  return true;
}
