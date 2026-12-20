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
      builder: (_) => StudentDialog(
        state: state,
        cls: cls,
        initialGroup: group,
      ),
    );
  }

  Future<void> _action(BuildContext context, Student st, String v) async {
    if (v == 'card') {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => StudentCardScreen(state: state, cls: cls, student: st),
      ));
    } else if (v == 'edit') {
      await showDialog<void>(
        context: context,
        builder: (_) => StudentDialog(
          state: state,
          cls: cls,
          initialGroup: st.group,
          editing: st,
        ),
      );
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
        final note = st.note;
        return ListTile(
          leading: CircleAvatar(child: Text('${i + 1}')),
          title: Text(st.fullName),
          subtitle: (note == null || note.isEmpty) ? null : Text(note),
          onTap: () => _action(context, st, 'card'),
          trailing: PopupMenuButton<String>(
            onSelected: (v) => _action(context, st, v),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'card', child: Text('بطاقة التلميذ')),
              const PopupMenuItem(value: 'edit', child: Text('تعديل الاسم')),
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

/// نافذة إضافة تلميذ جديد أو تعديل اسم تلميذ موجود
class StudentDialog extends StatefulWidget {
  const StudentDialog({
    super.key,
    required this.state,
    required this.cls,
    required this.initialGroup,
    this.editing,
  });

  final AppState state;
  final SchoolClass cls;
  final int initialGroup;
  final Student? editing;

  @override
  State<StudentDialog> createState() => _StudentDialogState();
}

class _StudentDialogState extends State<StudentDialog> {
  late final TextEditingController _last =
      TextEditingController(text: widget.editing?.lastName ?? '');
  late final TextEditingController _first =
      TextEditingController(text: widget.editing?.firstName ?? '');
  final _lastFocus = FocusNode();
  late int _group = widget.initialGroup;
  String? _msg;

  bool get _editing => widget.editing != null;

  @override
  void dispose() {
    _last.dispose();
    _first.dispose();
    _lastFocus.dispose();
    super.dispose();
  }

  /// يرجع اسم التلميذ إذا نجح الحفظ، وإلا null مع رسالة خطأ
  String? _submit() {
    final l = _last.text.trim();
    final f = _first.text.trim();
    if (!validName(l) || !validName(f)) {
      setState(() => _msg = 'اللقب والاسم: 3 حروف على الأقل لكل منهما');
      return null;
    }
    final key = nameKey(l, f);
    final dup = widget.cls.students.any(
      (s) => s != widget.editing && nameKey(s.lastName, s.firstName) == key,
    );
    if (dup) {
      setState(() => _msg = 'هذا التلميذ موجود مسبقا في القسم');
      return null;
    }
    final ed = widget.editing;
    if (ed != null) {
      widget.state.updateStudent(widget.cls, ed, l, f);
    } else {
      widget.state.addStudent(widget.cls, l, f, _group);
    }
    return '$l $f';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_editing ? 'تعديل تلميذ' : 'إضافة تلميذ'),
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
            if (!_editing) ...[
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
            ],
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
        if (!_editing)
          TextButton(
            onPressed: () {
              final name = _submit();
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
            if (_submit() != null) Navigator.pop(context);
          },
          child: Text(_editing ? 'حفظ' : 'إضافة'),
        ),
      ],
    );
  }
}
