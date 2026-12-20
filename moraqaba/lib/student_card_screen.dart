import 'package:flutter/material.dart';

import 'dialogs.dart';
import 'models.dart';
import 'scoring.dart';
import 'state.dart';

class StudentCardScreen extends StatelessWidget {
  const StudentCardScreen({
    super.key,
    required this.state,
    required this.cls,
    required this.student,
  });

  final AppState state;
  final SchoolClass cls;
  final Student student;

  Criterion _crit(String key) =>
      state.criteria.firstWhere((c) => c.key == key);

  Future<void> _editGraded(
      BuildContext context, Criterion c, int y, int m) async {
    final text = await askText(
      context,
      title: '${c.name} (من ${fmt(c.max)})',
      hint: 'مثال: 3.5',
      keyboard: const TextInputType.numberWithOptions(decimal: true),
    );
    if (text == null) return;
    final v = double.tryParse(normDigits(text).replaceAll(',', '.'));
    if (v == null) return;
    state.setGraded(cls, student, c, y, m, v.clamp(0.0, c.max).toDouble());
  }

  Future<void> _editNote(BuildContext context) async {
    final text = await askText(
      context,
      title: 'ملاحظة / حالة خاصة',
      hint: 'مثال: ربو مزمن، مقعده في الصف الأول',
      initial: student.note ?? '',
    );
    if (text == null) return;
    state.setNote(cls, student, text);
  }

  @override
  Widget build(BuildContext context) {
    final d = state.session.date;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final total = state.totalOf(cls, student, year: d.year, month: d.month);
        final events = state.eventsOf(cls, student, d.year, d.month);
        final note = student.note;
        return Scaffold(
          appBar: AppBar(title: Text(student.fullName)),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${monthNames[d.month - 1]} ${d.year} · فوج ${student.group}'),
                    Text(
                      '${fmt(total)} / ${fmt(state.totalWeight)}',
                      style: const TextStyle(
                          fontSize: 24, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              Card(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                child: ListTile(
                  dense: true,
                  title: const Text('ملاحظة / حالة خاصة'),
                  subtitle: Text(
                      (note == null || note.isEmpty) ? 'لا توجد' : note),
                  trailing: IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _editNote(context),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              for (final c in state.criteria) _criterionRow(context, c, d),
              const Divider(height: 32),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text('تسجيلات الشهر (${events.length})',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
              if (events.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('لا توجد تسجيلات هذا الشهر'),
                ),
              for (final e in events) _eventRow(context, e),
            ],
          ),
        );
      },
    );
  }

  Widget _criterionRow(BuildContext context, Criterion c, DateTime d) {
    final v = state.scoreOf(cls, student, c, year: d.year, month: d.month);
    final graded = c.kind == CriterionKind.graded;
    return InkWell(
      onTap: graded ? () => _editGraded(context, c, d.year, d.month) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(children: [
                  Text(c.name),
                  if (graded)
                    const Padding(
                      padding: EdgeInsetsDirectional.only(start: 6),
                      child: Icon(Icons.edit, size: 14),
                    ),
                ]),
                Text('${fmt(v)} / ${fmt(c.max)}'),
              ],
            ),
            const SizedBox(height: 4),
            LinearProgressIndicator(value: c.max == 0 ? 0 : v / c.max),
          ],
        ),
      ),
    );
  }

  Widget _eventRow(BuildContext context, ScoreEvent e) {
    final c = _crit(e.criterionKey);
    final isAbsence = e.criterionKey == 'absence';
    String effect;
    if (c.kind == CriterionKind.add) {
      effect = '+${fmt(c.step)}';
    } else if (e.excused) {
      effect = 'مبرَّر · لا خصم';
    } else {
      effect = '-${fmt(c.step)}';
    }
    return ListTile(
      dense: true,
      title: Text('${c.name} · ${fmtDate(e.date)}'),
      subtitle: Text(
        'الحصة ${e.period} · $effect',
        style: TextStyle(
          color: e.excused ? Colors.blue.shade700 : null,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isAbsence)
            TextButton(
              onPressed: () => state.setExcused(cls, e, !e.excused),
              child: Text(e.excused ? 'إلغاء التبرير' : 'تبرير'),
            ),
          IconButton(
            tooltip: 'حذف التسجيل',
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final ok = await confirm(context, 'حذف هذا التسجيل؟');
              if (ok) state.removeEvent(cls, e);
            },
          ),
        ],
      ),
    );
  }
}
