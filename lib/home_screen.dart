import 'package:flutter/material.dart';

import 'dialogs.dart';
import 'models.dart';
import 'session_screen.dart';
import 'state.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.state});

  final AppState state;

  Future<void> _addClass(BuildContext context) async {
    final name = await askText(
      context,
      title: 'قسم جديد',
      hint: 'مثال: 3 متوسط 2',
    );
    if (name == null || name.isEmpty) return;
    state.addClass(name);
  }

  Future<void> _menu(BuildContext context, SchoolClass c, String v) async {
    if (v == 'rename') {
      final name = await askText(context,
          title: 'تعديل اسم القسم', initial: c.name);
      if (name != null && name.isNotEmpty) state.renameClass(c, name);
    } else if (v == 'delete') {
      final ok = await confirm(
        context,
        'حذف القسم "${c.name}" بكل تلاميذه وتسجيلاته؟ لا يمكن التراجع.',
      );
      if (ok) state.deleteClass(c);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('أقسامي')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _addClass(context),
            icon: const Icon(Icons.add),
            label: const Text('قسم جديد'),
          ),
          body: !state.loaded
              ? const Center(child: CircularProgressIndicator())
              : state.classes.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'لا توجد أقسام بعد.\nاضغط "قسم جديد" للبدء.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                      itemCount: state.classes.length,
                      itemBuilder: (_, i) {
                        final c = state.classes[i];
                        return Card(
                          child: ListTile(
                            title: Text(c.name),
                            subtitle: Text(
                              'فوج 1: ${c.group(1).length} · فوج 2: ${c.group(2).length}',
                            ),
                            trailing: PopupMenuButton<String>(
                              onSelected: (v) => _menu(context, c, v),
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                    value: 'rename', child: Text('تعديل الاسم')),
                                PopupMenuItem(
                                    value: 'delete', child: Text('حذف القسم')),
                              ],
                            ),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    SessionScreen(state: state, cls: c),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
        );
      },
    );
  }
}
