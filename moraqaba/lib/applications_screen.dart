import 'package:flutter/material.dart';

import 'dialogs.dart';
import 'models.dart';
import 'scoring.dart';
import 'state.dart';

/// إدخال نقطة التطبيقات لتلاميذ الفوج (الأستاذ يحددها بنفسه)
class ApplicationsScreen extends StatelessWidget {
  const ApplicationsScreen({super.key, required this.state, required this.cls});

  final AppState state;
  final SchoolClass cls;

  Criterion get _crit =>
      state.criteria.firstWhere((c) => c.key == 'applications');

  Future<void> _edit(BuildContext context, Student st, int y, int m) async {
    final c = _crit;
    final text = await askText(
      context,
      title: '${st.fullName} (من ${fmt(c.max)})',
      hint: 'مثال: 3.5',
      keyboard: const TextInputType.numberWithOptions(decimal: true),
    );
    if (text == null) return;
    final v = double.tryParse(normDigits(text).replaceAll(',', '.'));
    if (v == null) return;
    state.setGraded(cls, st, c, y, m, v.clamp(0.0, c.max).toDouble());
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final c = _crit;
        final d = state.session.date;
        final students = cls.group(state.group);
        return Scaffold(
          appBar: AppBar(
            title: Text('التطبيقات · ${monthNames[d.month - 1]} ${d.year}'),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 1, label: Text('فوج 1')),
                      ButtonSegment(value: 2, label: Text('فوج 2')),
                    ],
                    selected: {state.group},
                    onSelectionChanged: (v) => state.setGroup(v.first),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(12, 8, 12, 4),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    'اضغط على التلميذ لإدخال نقطته. تُحدَّد حسب عدد التطبيقات وأهميتها ونتائجها.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ),
              Expanded(
                child: students.isEmpty
                    ? const Center(child: Text('لا يوجد تلاميذ في هذا الفوج'))
                    : ListView.builder(
                        itemCount: students.length,
                        itemBuilder: (_, i) {
                          final st = students[i];
                          final v = state.scoreOf(cls, st, c,
                              year: d.year, month: d.month);
                          return ListTile(
                            dense: true,
                            leading: CircleAvatar(
                              radius: 14,
                              child: Text('${i + 1}',
                                  style: const TextStyle(fontSize: 12)),
                            ),
                            title: Text(st.fullName),
                            trailing: Text('${fmt(v)} / ${fmt(c.max)}'),
                            onTap: () => _edit(context, st, d.year, d.month),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
