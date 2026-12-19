import 'package:flutter/material.dart';

import 'dialogs.dart';
import 'models.dart';
import 'state.dart';
import 'student_card_screen.dart';

class StudentsScreen extends StatelessWidget {
  const StudentsScreen({super.key, required this.state, required this.cls});

  final AppState state;
  final SchoolClass cls;

  Future<void> _add(BuildContext context, int group) {
    return showDialog<void>(
      context: context,
      builder: (_) =>
          AddStudentDialog(state: state, cls: cls, initialGroup: group),
    );
  }

  Future<void> _action(
      BuildContext context, Student st, String v, int tabGroup) async {
    if (v == 'card') {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => StudentCardScreen(state: state, cls: cls, student: st),
      ));
    } else if (v == 'move') {
      final to = st.group == 1 ? 2 : 1;
      final ok = await confirm(
        context,
        'نقل ${st.fullName} إلى الفوج $to؟ تبقى تسجيلاته محفوظة.',
        okLabel: 'نقل',
      );
      if (ok) state.moveStudent(cls, st, to);
    } else if (v == 'delete') {
      final ok = await confirm(
        context,
        'حذف ${st.fullName} (لم يعد يزاول دراسته)؟ تُحذف كل تسجيلاته ولا يمكن التراجع.',
      );
      if (ok) state.removeStudent(cls, st);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        return DefaultTabController(
          length: 2,
          initialIndex: state.group - 1,
          child: Builder(builder: (context) {
            final tabs = DefaultTabController.of(context);
            return Scaffold(
              appBar: AppBar(
                title: Text('تلاميذ ${cls.name}'),
                bottom: TabBar(
                  tabs: [
                    Tab(text: 'فوج 1 (${cls.group(1).length})'),
                    Tab(text: 'فوج 2 (${cls.group(2).length})'),
                  ],
                ),
              ),
              floatingActionButton: FloatingActionButton.extended(
                onPressed: () => _add(context, tabs.index + 1),
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('إضافة تلميذ'),
              ),
              body: TabBarView(
                children: [
                  _list(context, 1),
                  _list(context, 2),
                ],
              ),
            );
          }),
        );
      },
    );
  }

  Widget _list(BuildContext context, int group) {
    final students = cls.group(group);
    if (students.isEmpty) {
      return const Center(child: Text('لا يوجد تلاميذ في هذا الفوج'));
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 90),
      itemCount: students.length,
      itemBuilder: (_, i) {
        final st = students[i];
        return ListTile(
          leading: CircleAvatar(child: Text('${i + 1}')),
          title: Text(st.fullName),
          onTap: () => _action(context, st, 'card', group),
          trailing: PopupMenuButton<String>(
            onSelected: (v) => _action(context, st, v, group),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'card', child: Text('بطاقة التلميذ')),
              PopupMenuItem(
                value: 'move',
                child: Text('نقل إلى الفوج ${st.group == 1 ? 2 : 1}'),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Text('حذف (لم يعد يدرس)'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class AddStudentDialog extends StatefulWidget {
  const AddStudentDialog({
    super.key,
    required this.state,
    required this.cls,
    required this.initialGroup,
  });

  final AppState state;
  final SchoolClass cls;
  final int initialGroup;

  @override
  State<AddStudentDialog> createState() => _AddStudentDialogState();
}

class _AddStudentDialogState extends State<AddStudentDialog> {
  final _last = TextEditingController();
  final _first = TextEditingController();
  final _lastFocus = FocusNode();
  late int _group = widget.initialGroup;
  String? _msg;

  @override
  void dispose() {
    _last.dispose();
    _first.dispose();
    _lastFocus.dispose();
    super.dispose();
  }

  /// يرجع اسم التلميذ المضاف، أو null إذا كانت الخانات ناقصة
  String? _add() {
    final l = _last.text.trim();
    final f = _first.text.trim();
    if (l.isEmpty || f.isEmpty) {
      setState(() => _msg = 'اكتب اللقب والاسم');
      return null;
    }
    widget.state.addStudent(widget.cls, l, f, _group);
    return '$l $f';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('إضافة تلميذ'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _last,
              focusNode: _lastFocus,
              autofocus: true,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'اللقب'),
            ),
            TextField(
              controller: _first,
              decoration: const InputDecoration(labelText: 'الاسم'),
            ),
            const SizedBox(height: 12),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 1, label: Text('فوج 1')),
                ButtonSegment(value: 2, label: Text('فوج 2')),
              ],
              selected: {_group},
              onSelectionChanged: (v) => setState(() => _group = v.first),
            ),
            if (_msg != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_msg!, style: const TextStyle(fontSize: 12)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إغلاق'),
        ),
        TextButton(
          onPressed: () {
            final name = _add();
            if (name != null) {
              setState(() {
                _msg = 'تمت إضافة $name';
                _last.clear();
                _first.clear();
              });
              _lastFocus.requestFocus();
            }
          },
          child: const Text('إضافة وآخر'),
        ),
        FilledButton(
          onPressed: () {
            if (_add() != null) Navigator.pop(context);
          },
          child: const Text('إضافة'),
        ),
      ],
    );
  }
}
