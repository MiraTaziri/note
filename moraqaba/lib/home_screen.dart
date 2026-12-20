import 'package:flutter/material.dart';

import 'dialogs.dart';
import 'excel_export.dart';
import 'excel_import.dart';
import 'models.dart';
import 'scoring.dart';
import 'session_screen.dart';
import 'state.dart';
import 'teacher_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.state});

  final AppState state;

  static const _levelNames = ['الأولى', 'الثانية', 'الثالثة', 'الرابعة'];

  Future<void> _addClass(BuildContext context) async {
    final level = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('قسم جديد'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var l = 1; l <= 4; l++)
              ListTile(
                enabled: state.nextNumber(l) != null,
                title: Text('السنة ${_levelNames[l - 1]} متوسط'),
                subtitle: Text(
                  state.nextNumber(l) == null
                      ? 'اكتمل: $kMaxClassesPerLevel قسما'
                      : 'سيُنشأ القسم ${l}م${state.nextNumber(l)}',
                ),
                onTap: () => Navigator.pop(ctx, l),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
        ],
      ),
    );
    if (level != null) state.addClass(level);
  }

  Future<void> _deleteClass(BuildContext context, SchoolClass c) async {
    final ok = await confirm(
      context,
      'حذف القسم ${c.name} بكل تلاميذه وتسجيلاته؟ لا يمكن التراجع.',
    );
    if (ok) state.deleteClass(c);
  }

  Future<void> _menu(BuildContext context, String v) async {
    if (v == 'teacher') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => TeacherScreen(state: state)),
      );
    } else if (v == 'import') {
      await runImport(context, state);
    } else if (v == 'export') {
      final d = state.session.date;
      final ok = await exportClasses(state, state.classes, d.year, d.month);
      if (!ok && context.mounted) {
        snack(context, 'لا توجد أقسام فيها تلاميذ للتصدير');
      }
    }
  }

  void _openSlot(BuildContext context, Slot slot) {
    final c = state.classById(slot.classId);
    if (c == null) return;
    final n = DateTime.now();
    state.setGroup(slot.group);
    state.setSession(ClassSession(DateTime(n.year, n.month, n.day), slot.period));
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => SessionScreen(state: state, cls: c)),
    );
  }

  Widget _today(BuildContext context) {
    final now = DateTime.now();
    final slots = state.timetable
        .where((s) =>
            s.weekday == now.weekday && state.classById(s.classId) != null)
        .toList()
      ..sort((a, b) => a.period.compareTo(b.period));
    if (slots.isEmpty) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('حصص اليوم · ${weekdayNames[now.weekday]}',
                style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final s in slots)
                  ActionChip(
                    label: Text(
                      'الحصة ${s.period} · ${state.classById(s.classId)!.name} · فوج ${s.group}',
                    ),
                    onPressed: () => _openSlot(context, s),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('أقسامي'),
            actions: [
              PopupMenuButton<String>(
                onSelected: (v) => _menu(context, v),
                itemBuilder: (_) => [
                  const PopupMenuItem(
                      value: 'import', child: Text('استيراد تلاميذ (Excel)')),
                  PopupMenuItem(
                    value: 'export',
                    child: Text(
                        'تصدير كل الأقسام (${monthNames[state.session.date.month - 1]})'),
                  ),
                  const PopupMenuItem(
                      value: 'teacher', child: Text('صفحة الأستاذ')),
                ],
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _addClass(context),
            icon: const Icon(Icons.add),
            label: const Text('قسم جديد'),
          ),
          body: !state.loaded
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                  children: [
                    _today(context),
                    if (state.classes.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'لا توجد أقسام بعد.\nاضغط "قسم جديد" لإنشاء قسم، أو استورد تلاميذك من ملف Excel من القائمة أعلاه.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    for (final c in state.classes)
                      Card(
                        child: ListTile(
                          title: Text(c.name),
                          subtitle: Text(
                            'فوج 1: ${c.group(1).length} · فوج 2: ${c.group(2).length}',
                          ),
                          trailing: IconButton(
                            tooltip: 'حذف القسم',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _deleteClass(context, c),
                          ),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  SessionScreen(state: state, cls: c),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
        );
      },
    );
  }
}
