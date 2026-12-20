import 'dart:typed_data';

import 'package:excel/excel.dart' as xl;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'dialogs.dart';
import 'models.dart';
import 'state.dart';

class ImportRow {
  const ImportRow({
    required this.last,
    required this.first,
    this.classText,
    this.group,
  });

  final String last;
  final String first;
  final String? classText;
  final int? group;
}

class ParsedFile {
  const ParsedFile(this.rows, this.hasGroupColumn);

  final List<ImportRow> rows;
  final bool hasGroupColumn;
}

String _spanText(dynamic span) {
  if (span == null) return '';
  final sb = StringBuffer();
  final dynamic text = span.text;
  if (text is String) sb.write(text);
  final dynamic children = span.children;
  if (children is List) {
    for (final c in children) {
      sb.write(_spanText(c));
    }
  }
  return sb.toString();
}

String _cellText(xl.Data? cell) {
  final dynamic v = cell?.value;
  if (v == null) return '';
  if (v is xl.TextCellValue) {
    final dynamic t = v.value;
    if (t is String) return t.trim();
    try {
      return _spanText(t).trim();
    } catch (_) {
      return v.toString().trim();
    }
  }
  return v.toString().trim();
}

const _lastKeys = {'اللقب', 'لقب', 'nom', 'lastname', 'famille', 'nomdefamille'};
const _firstKeys = {'الاسم', 'اسم', 'prenom', 'prénom', 'firstname', 'prenoms'};
const _classKeys = {'القسم', 'قسم', 'class', 'classe'};
const _groupKeys = {'الفوج', 'فوج', 'group', 'groupe'};

String _h(String s) => s.toLowerCase().replaceAll(RegExp(r'[\s_\-\.:]'), '');

class _Cols {
  const _Cols({required this.last, required this.first, this.cls, this.grp});

  final int last;
  final int first;
  final int? cls;
  final int? grp;
}

_Cols? _findHeader(List<String> row) {
  int? last;
  int? first;
  int? cls;
  int? grp;
  for (var i = 0; i < row.length; i++) {
    final h = _h(row[i]);
    if (h.isEmpty) continue;
    if (_lastKeys.contains(h)) {
      last ??= i;
    } else if (_firstKeys.contains(h)) {
      first ??= i;
    } else if (_classKeys.contains(h)) {
      cls ??= i;
    } else if (_groupKeys.contains(h)) {
      grp ??= i;
    }
  }
  if (last == null || first == null) return null;
  return _Cols(last: last, first: first, cls: cls, grp: grp);
}

int? parseGroup(String raw) {
  final s = normDigits(raw).replaceAll(' ', '');
  if (s.contains('أول') || s.contains('اول')) return 1;
  if (s.contains('ثان')) return 2;
  for (final ch in s.split('')) {
    if (ch == '1') return 1;
    if (ch == '2') return 2;
  }
  return null;
}

/// يقرأ ملف Excel (xlsx): ورقة أو عدة أوراق، قسم واحد أو عدة أقسام.
/// الأعمدة المعروفة: اللقب، الاسم، القسم (اختياري)، الفوج (اختياري).
/// بلا عناوين: العمود الأول لقب والثاني اسم.
/// إذا لم يوجد عمود قسم، يُستعمل اسم الورقة إن كان اسم قسم (مثل 2م3).
ParsedFile parseExcel(Uint8List bytes) {
  final book = xl.Excel.decodeBytes(bytes);
  final rows = <ImportRow>[];
  var hasGroup = false;

  for (final sheetName in book.tables.keys) {
    final sheet = book.tables[sheetName];
    if (sheet == null) continue;
    final grid = <List<String>>[
      for (final r in sheet.rows) [for (final cell in r) _cellText(cell)],
    ];
    if (grid.isEmpty) continue;

    _Cols? found;
    var start = 0;
    for (var i = 0; i < grid.length && i < 15; i++) {
      final hdr = _findHeader(grid[i]);
      if (hdr != null) {
        found = hdr;
        start = i + 1;
        break;
      }
    }
    final cols = found ?? const _Cols(last: 0, first: 1);
    if (cols.grp != null) hasGroup = true;
    final sheetClass = parseClassName(sheetName) != null ? sheetName : null;

    for (var i = start; i < grid.length; i++) {
      final row = grid[i];
      String at(int? idx) =>
          (idx == null || idx >= row.length) ? '' : row[idx];
      final last = at(cols.last);
      final first = at(cols.first);
      if (last.isEmpty && first.isEmpty) continue;
      final clsText = at(cols.cls);
      rows.add(ImportRow(
        last: last,
        first: first,
        classText: clsText.isNotEmpty ? clsText : sheetClass,
        group: cols.grp == null ? null : parseGroup(at(cols.grp)),
      ));
    }
  }
  return ParsedFile(rows, hasGroup);
}

class ClassImport {
  ClassImport({required this.level, required this.number, this.existing});

  final int level;
  final int number;
  final SchoolClass? existing;
  final List<ImportRow> rows = [];
  int duplicates = 0;

  String get name => '${level}م$number';
  bool get isNew => existing == null;
}

class ImportPlan {
  final List<ClassImport> classes = [];
  int badNames = 0;
  int noClass = 0;
  bool hasGroup = false;

  int get total => classes.fold(0, (s, c) => s + c.rows.length);
}

/// يحوّل الصفوف المقروءة إلى خطة استيراد: يتجاهل الأسماء الأقصر من 3 حروف
/// والمكررة، ويوزّع التلاميذ على الأقسام.
/// إذا أُعطي [target] يذهب كل التلاميذ إلى هذا القسم.
ImportPlan buildPlan(AppState state, ParsedFile pf, {SchoolClass? target}) {
  final plan = ImportPlan()..hasGroup = pf.hasGroupColumn;
  final byKey = <String, ClassImport>{};
  final seen = <String, Set<String>>{};

  for (final r in pf.rows) {
    if (!validName(r.last) || !validName(r.first)) {
      plan.badNames++;
      continue;
    }
    final ClassImport ci;
    if (target != null) {
      ci = byKey.putIfAbsent(
        't',
        () => ClassImport(
            level: target.level, number: target.number, existing: target),
      );
    } else {
      final key = r.classText == null ? null : parseClassName(r.classText!);
      if (key == null) {
        plan.noClass++;
        continue;
      }
      ci = byKey.putIfAbsent(
        '${key.level}-${key.number}',
        () => ClassImport(
          level: key.level,
          number: key.number,
          existing: state.findClass(key.level, key.number),
        ),
      );
    }
    final names = seen.putIfAbsent(ci.name, () {
      final ex = ci.existing;
      return ex == null
          ? <String>{}
          : ex.students.map((s) => nameKey(s.lastName, s.firstName)).toSet();
    });
    if (!names.add(nameKey(r.last, r.first))) {
      ci.duplicates++;
      continue;
    }
    ci.rows.add(r);
  }

  plan.classes.addAll(byKey.values);
  plan.classes.sort((a, b) {
    final c = a.level.compareTo(b.level);
    return c != 0 ? c : a.number.compareTo(b.number);
  });
  return plan;
}

/// ينفّذ الخطة. بدون عمود فوج: إمّا نصفان أبجديان وإمّا كلهم في الفوج 1.
int applyImport(AppState state, ImportPlan plan, {required bool splitHalves}) {
  var added = 0;
  for (final ci in plan.classes) {
    final c = ci.existing ?? state.ensureClass(ci.level, ci.number);
    final sorted = ci.rows.toList()
      ..sort((a, b) => compareNames(a.last, a.first, b.last, b.first));
    final list = <Student>[];
    for (var i = 0; i < sorted.length; i++) {
      final r = sorted[i];
      final int g;
      if (plan.hasGroup) {
        g = r.group ?? 1;
      } else if (splitHalves) {
        g = i < (sorted.length + 1) ~/ 2 ? 1 : 2;
      } else {
        g = 1;
      }
      list.add(state.newStudent(r.last, r.first, g));
    }
    state.addStudentsBatch(c, list);
    added += list.length;
  }
  return added;
}

const _formatHelp =
    'الملف المقبول: xlsx بأعمدة بعناوين: اللقب، الاسم، (القسم)، (الفوج).\n'
    'يمكن أن يحتوي قسما واحدا أو عدة أقسام: إمّا بعمود "القسم" (مثل 2م3)، '
    'أو بورقة مستقلة لكل قسم تحمل اسمه (2م1، 2م2...).\n'
    'الأسماء والألقاب الأقصر من 3 حروف تُتجاهل.';

/// تدفق الاستيراد الكامل: اختيار الملف ← معاينة ← تنفيذ
Future<void> runImport(
  BuildContext context,
  AppState state, {
  SchoolClass? target,
}) async {
  final res = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['xlsx'],
    withData: true,
  );
  if (res == null || res.files.isEmpty) return;
  final bytes = res.files.single.bytes;
  if (bytes == null) {
    if (context.mounted) snack(context, 'تعذّرت قراءة الملف');
    return;
  }

  ParsedFile pf;
  try {
    pf = parseExcel(bytes);
  } catch (_) {
    if (context.mounted) {
      snack(context, 'تعذّرت قراءة الملف. تأكد أنه بصيغة xlsx');
    }
    return;
  }
  if (!context.mounted) return;

  final plan = buildPlan(state, pf, target: target);
  if (plan.total == 0) {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('لا يوجد تلاميذ للاستيراد'),
        content: Text(
          'أسماء أقصر من 3 حروف: ${plan.badNames}\n'
          'بدون قسم صالح: ${plan.noClass}\n\n$_formatHelp',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('حسنا'),
          ),
        ],
      ),
    );
    return;
  }

  final choice = await showDialog<int>(
    context: context,
    builder: (_) => _PreviewDialog(plan: plan),
  );
  if (choice == null) return;
  final n = applyImport(state, plan, splitHalves: choice == 1);
  if (context.mounted) snack(context, 'تم استيراد $n تلميذ');
}

class _PreviewDialog extends StatefulWidget {
  const _PreviewDialog({required this.plan});

  final ImportPlan plan;

  @override
  State<_PreviewDialog> createState() => _PreviewDialogState();
}

class _PreviewDialogState extends State<_PreviewDialog> {
  bool _split = true;

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    return AlertDialog(
      title: const Text('معاينة الاستيراد'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final ci in plan.classes)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  '${ci.name}${ci.isNew ? " (قسم جديد)" : ""}: ${ci.rows.length} تلميذ'
                  '${ci.duplicates > 0 ? " · مكرر متجاهَل: ${ci.duplicates}" : ""}',
                ),
              ),
            if (plan.badNames > 0 || plan.noClass > 0) ...[
              const Divider(),
              if (plan.badNames > 0)
                Text('أسماء أقصر من 3 حروف (متجاهَلة): ${plan.badNames}',
                    style: const TextStyle(fontSize: 12)),
              if (plan.noClass > 0)
                Text('صفوف بدون قسم صالح (متجاهَلة): ${plan.noClass}',
                    style: const TextStyle(fontSize: 12)),
            ],
            if (!plan.hasGroup) ...[
              const Divider(),
              const Text('الملف لا يحدد الفوج. كيف يُوزَّع التلاميذ؟',
                  style: TextStyle(fontSize: 13)),
              const SizedBox(height: 8),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: true, label: Text('نصفان أبجديا')),
                  ButtonSegment(value: false, label: Text('كلهم فوج 1')),
                ],
                selected: {_split},
                onSelectionChanged: (v) => setState(() => _split = v.first),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _split ? 1 : 2),
          child: Text('استيراد ${plan.total}'),
        ),
      ],
    );
  }
}
