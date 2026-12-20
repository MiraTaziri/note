import 'package:flutter/material.dart';

import 'dialogs.dart';
import 'models.dart';
import 'scoring.dart';
import 'state.dart';

class TeacherScreen extends StatelessWidget {
  const TeacherScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('صفحة الأستاذ'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'بياناتي'),
              Tab(text: 'المعايير'),
              Tab(text: 'جدول الحصص'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _ProfileTab(state: state),
            _WeightsTab(state: state),
            _TimetableTab(state: state),
          ],
        ),
      ),
    );
  }
}

class _ProfileTab extends StatefulWidget {
  const _ProfileTab({required this.state});

  final AppState state;

  @override
  State<_ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<_ProfileTab> {
  late final _name = TextEditingController(text: widget.state.teacherName);
  late final _school = TextEditingController(text: widget.state.school);
  late final _subject = TextEditingController(text: widget.state.subject);
  late final _year = TextEditingController(text: widget.state.schoolYear);

  @override
  void dispose() {
    _name.dispose();
    _school.dispose();
    _subject.dispose();
    _year.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: _name,
          decoration: const InputDecoration(labelText: 'اسم الأستاذ'),
        ),
        TextField(
          controller: _school,
          decoration: const InputDecoration(labelText: 'المتوسطة'),
        ),
        TextField(
          controller: _subject,
          decoration: const InputDecoration(labelText: 'المادة'),
        ),
        TextField(
          controller: _year,
          decoration: const InputDecoration(
            labelText: 'السنة الدراسية',
            hintText: '2026/2027',
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () {
            widget.state.updateTeacher(
              name: _name.text,
              schoolName: _school.text,
              subjectName: _subject.text,
              year: _year.text,
            );
            snack(context, 'تم الحفظ');
          },
          child: const Text('حفظ'),
        ),
        const SizedBox(height: 8),
        const Text(
          'تظهر هذه البيانات في ملفات Excel المصدَّرة.',
          style: TextStyle(fontSize: 12),
        ),
      ],
    );
  }
}

class _WeightsTab extends StatefulWidget {
  const _WeightsTab({required this.state});

  final AppState state;

  @override
  State<_WeightsTab> createState() => _WeightsTabState();
}

class _WeightsTabState extends State<_WeightsTab> {
  late final Map<String, TextEditingController> _ctl = {
    for (final c in widget.state.criteria)
      c.key: TextEditingController(text: fmt(c.max)),
  };

  @override
  void dispose() {
    for (final c in _ctl.values) {
      c.dispose();
    }
    super.dispose();
  }

  double? _parse(String s) => double.tryParse(normDigits(s).replaceAll(',', '.'));

  double get _sum {
    var t = 0.0;
    for (final c in _ctl.values) {
      t += _parse(c.text) ?? 0;
    }
    return t;
  }

  void _reset() {
    setState(() {
      for (final c in defaultCriteria) {
        _ctl[c.key]!.text = fmt(c.max);
      }
    });
  }

  void _save() {
    final w = <String, double>{};
    for (final e in _ctl.entries) {
      final v = _parse(e.value.text);
      if (v == null || v < 0) {
        snack(context, 'تحقق من الأرقام المدخلة');
        return;
      }
      w[e.key] = v;
    }
    if (widget.state.setWeights(w)) {
      snack(context, 'تم حفظ الأوزان');
    } else {
      snack(context, 'يجب أن يكون المجموع ${fmt(kTotalPoints)} بالضبط');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ok = (_sum - kTotalPoints).abs() < 0.001;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('وزّع 20 نقطة على المعايير كما تشاء:'),
        const SizedBox(height: 8),
        for (final c in defaultCriteria)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(child: Text(c.name)),
                SizedBox(
                  width: 90,
                  child: TextField(
                    controller: _ctl[c.key],
                    textAlign: TextAlign.center,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        Text(
          'المجموع: ${fmt(_sum)} / ${fmt(kTotalPoints)}',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: ok ? Colors.green.shade800 : Colors.red.shade700,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: ok ? _save : null,
                child: const Text('حفظ'),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: _reset,
              child: const Text('الافتراضي'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'تغيير الأوزان يُطبَّق على كل الأقسام. الخصم والإضافة يبقيان 0.5 لكل حالة.',
          style: TextStyle(fontSize: 12),
        ),
      ],
    );
  }
}

class _TimetableTab extends StatelessWidget {
  const _TimetableTab({required this.state});

  final AppState state;

  Future<void> _add(BuildContext context) async {
    if (state.classes.isEmpty) {
      snack(context, 'أنشئ قسما أولا');
      return;
    }
    final slot = await showDialog<Slot>(
      context: context,
      builder: (_) => _SlotDialog(state: state),
    );
    if (slot != null) state.addSlot(slot);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            FilledButton.icon(
              onPressed: () => _add(context),
              icon: const Icon(Icons.add),
              label: const Text('إضافة حصة'),
            ),
            const SizedBox(height: 4),
            const Text(
              'حصص اليوم تظهر في الشاشة الرئيسية لفتحها بضغطة واحدة.',
              style: TextStyle(fontSize: 12),
            ),
            for (final w in weekdayOrder) ..._day(context, w),
          ],
        );
      },
    );
  }

  List<Widget> _day(BuildContext context, int weekday) {
    final slots = state.timetable.where((s) => s.weekday == weekday).toList()
      ..sort((a, b) => a.period.compareTo(b.period));
    if (slots.isEmpty) return const [];
    return [
      Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 4),
        child: Text(weekdayNames[weekday]!,
            style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
      for (final s in slots)
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text(
            'الحصة ${s.period} · ${state.classById(s.classId)?.name ?? "قسم محذوف"} · فوج ${s.group}',
          ),
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => state.removeSlot(s),
          ),
        ),
    ];
  }
}

class _SlotDialog extends StatefulWidget {
  const _SlotDialog({required this.state});

  final AppState state;

  @override
  State<_SlotDialog> createState() => _SlotDialogState();
}

class _SlotDialogState extends State<_SlotDialog> {
  int _weekday = 7;
  int _period = 1;
  int _group = 1;
  late String _classId = widget.state.classes.first.id;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('إضافة حصة'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButton<int>(
              isExpanded: true,
              value: _weekday,
              items: [
                for (final w in weekdayOrder)
                  DropdownMenuItem(value: w, child: Text(weekdayNames[w]!)),
              ],
              onChanged: (v) => setState(() => _weekday = v ?? _weekday),
            ),
            DropdownButton<int>(
              isExpanded: true,
              value: _period,
              items: [
                for (var p = 1; p <= 10; p++)
                  DropdownMenuItem(value: p, child: Text('الحصة $p')),
              ],
              onChanged: (v) => setState(() => _period = v ?? _period),
            ),
            DropdownButton<String>(
              isExpanded: true,
              value: _classId,
              items: [
                for (final c in widget.state.classes)
                  DropdownMenuItem(value: c.id, child: Text(c.name)),
              ],
              onChanged: (v) => setState(() => _classId = v ?? _classId),
            ),
            const SizedBox(height: 8),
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
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            Slot(
              weekday: _weekday,
              period: _period,
              classId: _classId,
              group: _group,
            ),
          ),
          child: const Text('إضافة'),
        ),
      ],
    );
  }
}
