import 'package:flutter/material.dart';

import 'absences_screen.dart';
import 'applications_screen.dart';
import 'dialogs.dart';
import 'excel_export.dart';
import 'excel_import.dart';
import 'models.dart';
import 'points_screen.dart';
import 'scoring.dart';
import 'special_cases_screen.dart';
import 'state.dart';
import 'student_card_screen.dart';
import 'students_screen.dart';

class SessionScreen extends StatefulWidget {
  const SessionScreen({super.key, required this.state, required this.cls});

  final AppState state;
  final SchoolClass cls;

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  int _selected = 0;

  static const _hints = {
    'absence': 'الكل حاضر. اضغط على الغائب. ضغطة مطولة: بطاقة التلميذ (للتبرير).',
    'participation': 'كل ضغطة تضيف 0.5، وضغطة مطولة تنقص.',
    'behavior': 'اضغط على من أساء التصرف (خصم 0.5). ضغطة مطولة: بطاقة التلميذ.',
    'supplies': 'اضغط على من نسي أدواته (خصم 0.5). ضغطة مطولة: بطاقة التلميذ.',
    'lessons': 'اضغط على من لم يكتب الدرس (خصم 0.5). ضغطة مطولة: بطاقة التلميذ.',
  };

  AppState get s => widget.state;
  SchoolClass get cls => widget.cls;

  List<Criterion> get _sessionCriteria =>
      s.criteria.where((c) => c.kind != CriterionKind.graded).toList();

  void _push(Widget w) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: s.session.date,
      firstDate: DateTime(2024),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      s.setSession(ClassSession(
        DateTime(picked.year, picked.month, picked.day),
        s.session.period,
      ));
    }
  }

  void _changePeriod(int delta) {
    final p = (s.session.period + delta).clamp(1, 10);
    s.setSession(ClassSession(s.session.date, p));
  }

  Future<void> _menu(String v) async {
    switch (v) {
      case 'calendar':
        _push(AbsencesScreen(state: s, cls: cls));
      case 'apps':
        _push(ApplicationsScreen(state: s, cls: cls));
      case 'special':
        _push(SpecialCasesScreen(state: s, cls: cls));
      case 'import':
        await runImport(context, s, target: cls);
      case 'export':
        final d = s.session.date;
        final ok = await exportClasses(s, [cls], d.year, d.month);
        if (!ok && mounted) snack(context, 'لا يوجد تلاميذ للتصدير');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final criteria = _sessionCriteria;
        final c = criteria[_selected];
        final students = cls.group(s.group);
        return Scaffold(
          appBar: AppBar(
            title: Text(cls.name, style: const TextStyle(fontSize: 18)),
            actions: [
              IconButton(
                tooltip: 'التلاميذ',
                icon: const Icon(Icons.people_outline),
                onPressed: () => _push(StudentsScreen(state: s, cls: cls)),
              ),
              IconButton(
                tooltip: 'النقاط الشهرية',
                icon: const Icon(Icons.table_chart_outlined),
                onPressed: () => _push(PointsScreen(state: s, cls: cls)),
              ),
              PopupMenuButton<String>(
                onSelected: _menu,
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'calendar', child: Text('تقويم الغيابات')),
                  PopupMenuItem(value: 'apps', child: Text('نقاط التطبيقات')),
                  PopupMenuItem(value: 'special', child: Text('الحالات الخاصة')),
                  PopupMenuItem(
                      value: 'import', child: Text('استيراد تلاميذ (Excel)')),
                  PopupMenuItem(value: 'export', child: Text('تصدير هذا القسم')),
                ],
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                          value: 1,
                          label: Text('فوج 1 (${cls.group(1).length})')),
                      ButtonSegment(
                          value: 2,
                          label: Text('فوج 2 (${cls.group(2).length})')),
                    ],
                    selected: {s.group},
                    onSelectionChanged: (v) => s.setGroup(v.first),
                  ),
                ),
              ),
              _sessionBar(),
              _criteriaChips(criteria),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    _hints[c.key] ?? '',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
              Expanded(
                child: students.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('لا يوجد تلاميذ في هذا الفوج'),
                            const SizedBox(height: 8),
                            FilledButton.tonal(
                              onPressed: () =>
                                  _push(StudentsScreen(state: s, cls: cls)),
                              child: const Text('إضافة تلاميذ'),
                            ),
                          ],
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(8),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          mainAxisSpacing: 6,
                          crossAxisSpacing: 6,
                          childAspectRatio: 1.15,
                        ),
                        itemCount: students.length,
                        itemBuilder: (_, i) =>
                            _tile(context, students[i], i + 1, c),
                      ),
              ),
              _bottomBar(c, students),
            ],
          ),
        );
      },
    );
  }

  Widget _sessionBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_today, size: 16),
            label: Text(fmtDate(s.session.date)),
          ),
          const Spacer(),
          IconButton(
            onPressed: () => _changePeriod(-1),
            icon: const Icon(Icons.chevron_right),
          ),
          Text('الحصة ${s.session.period}'),
          IconButton(
            onPressed: () => _changePeriod(1),
            icon: const Icon(Icons.chevron_left),
          ),
        ],
      ),
    );
  }

  Widget _criteriaChips(List<Criterion> criteria) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: criteria.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (_, i) => ChoiceChip(
          label: Text('${criteria[i].name} (${fmt(criteria[i].max)})'),
          selected: i == _selected,
          onSelected: (_) => setState(() => _selected = i),
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, Student st, int number, Criterion c) {
    final count = s.countInSession(cls, st, c);
    final excused = s.excusedInSession(cls, st, c);
    final score = s.scoreOf(
      cls,
      st,
      c,
      year: s.session.date.year,
      month: s.session.date.month,
    );

    Color bg;
    Color fg;
    if (c.kind == CriterionKind.add) {
      bg = count > 0 ? Colors.teal.shade100 : Colors.grey.shade200;
      fg = count > 0 ? Colors.teal.shade900 : Colors.black87;
    } else if (excused) {
      bg = Colors.blue.shade50;
      fg = Colors.blue.shade900;
    } else if (count > 0) {
      bg = Colors.red.shade100;
      fg = Colors.red.shade900;
    } else {
      bg = Colors.green.shade50;
      fg = Colors.green.shade900;
    }

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: fg.withOpacity(0.25), width: 0.5),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          if (c.kind == CriterionKind.add) {
            s.addOne(cls, st, c);
          } else {
            s.toggle(cls, st, c);
          }
        },
        onLongPress: () {
          if (c.kind == CriterionKind.add) {
            s.removeOne(cls, st, c);
          } else {
            _push(StudentCardScreen(state: s, cls: cls, student: st));
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('$number', style: TextStyle(fontSize: 11, color: fg)),
                  Text(
                    c.kind == CriterionKind.add && count > 0
                        ? '+$count'
                        : '${fmt(score)}/${fmt(c.max)}',
                    style: TextStyle(fontSize: 11, color: fg),
                  ),
                ],
              ),
              Text(
                st.lastName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600, color: fg),
              ),
              Text(
                st.firstName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomBar(Criterion c, List<Student> students) {
    final text = c.kind == CriterionKind.add
        ? 'مجموع المشاركات: ${s.totalInSession(cls, students, c)} · مشاركون: ${s.studentsWithEvent(cls, students, c)}'
        : '${c.name}: ${s.studentsWithEvent(cls, students, c)} من ${students.length}';
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: Colors.grey.shade300)),
        ),
        child: Text(text),
      ),
    );
  }
}
