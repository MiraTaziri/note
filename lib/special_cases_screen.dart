import 'package:flutter/material.dart';

import 'dialogs.dart';
import 'models.dart';
import 'state.dart';

/// الحالات الخاصة: ملاحظة لكل تلميذ تحتاج انتباه الأستاذ
class SpecialCasesScreen extends StatelessWidget {
  const SpecialCasesScreen({super.key, required this.state, required this.cls});

  final AppState state;
  final SchoolClass cls;

  Future<Student?> _pick(BuildContext context) {
    final list = cls.sortedAll.where((s) => (s.note ?? '').isEmpty).toList();
    return showDialog<Student>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('اختر التلميذ'),
        content: SizedBox(
          width: double.maxFinite,
          height: 360,
          child: list.isEmpty
              ? const Center(child: Text('كل التلاميذ لديهم ملاحظات'))
              : ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (_, i) => ListTile(
                    dense: true,
                    title: Text(list[i].fullName),
                    subtitle: Text('فوج ${list[i].group}'),
                    onTap: () => Navigator.pop(ctx, list[i]),
                  ),
                ),
        ),
      ),
    );
  }

  Future<void> _edit(BuildContext context, Student st) async {
    final text = await askText(
      context,
      title: st.fullName,
      hint: 'مثال: ربو مزمن، ظرف عائلي',
      initial: st.note ?? '',
    );
    if (text == null) return;
    state.setNote(cls, st, text);
  }

  Future<void> _add(BuildContext context) async {
    final st = await _pick(context);
    if (st == null || !context.mounted) return;
    await _edit(context, st);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final list =
            cls.sortedAll.where((s) => (s.note ?? '').isNotEmpty).toList();
        return Scaffold(
          appBar: AppBar(title: Text('الحالات الخاصة · ${cls.name}')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _add(context),
            icon: const Icon(Icons.add),
            label: const Text('إضافة حالة'),
          ),
          body: list.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'لا توجد حالات خاصة.\nأضف ملاحظة لتلميذ (مرض، إعاقة، ظرف عائلي...).',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 90),
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final st = list[i];
                    return ListTile(
                      title: Text(st.fullName),
                      subtitle: Text('فوج ${st.group} · ${st.note}'),
                      onTap: () => _edit(context, st),
                      trailing: IconButton(
                        tooltip: 'حذف الملاحظة',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => state.setNote(cls, st, null),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
