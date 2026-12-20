import 'package:flutter/material.dart';

import 'models.dart';
import 'scoring.dart';
import 'state.dart';

/// تقويم الغيابات: كل يوم وعدد الغيابات فيه، وبالضغط تظهر الأسماء
class AbsencesScreen extends StatefulWidget {
  const AbsencesScreen({super.key, required this.state, required this.cls});

  final AppState state;
  final SchoolClass cls;

  @override
  State<AbsencesScreen> createState() => _AbsencesScreenState();
}

class _AbsencesScreenState extends State<AbsencesScreen> {
  late int _y = widget.state.session.date.year;
  late int _m = widget.state.session.date.month;

  SchoolClass get cls => widget.cls;

  void _shift(int d) {
    final dt = DateTime(_y, _m + d, 1);
    setState(() {
      _y = dt.year;
      _m = dt.month;
    });
  }

  void _showDay(int day, List<ScoreEvent> events) {
    final byId = {for (final s in cls.students) s.id: s};
    final list = events.where((e) => byId.containsKey(e.studentId)).toList()
      ..sort((a, b) {
        final p = a.period.compareTo(b.period);
        return p != 0
            ? p
            : compareStudents(byId[a.studentId]!, byId[b.studentId]!);
      });
    final date = DateTime(_y, _m, day);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                '${weekdayNames[date.weekday]} ${fmtDate(date)} · ${list.length} غياب',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final e in list)
                    ListTile(
                      dense: true,
                      title: Text(byId[e.studentId]!.fullName),
                      subtitle: Text(
                        'الحصة ${e.period} · فوج ${byId[e.studentId]!.group}${e.excused ? " · مبرَّر" : ""}',
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('غيابات ${cls.name}')),
      body: ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          final byDay = <int, List<ScoreEvent>>{};
          for (final e in cls.events) {
            if (e.criterionKey == 'absence' &&
                e.date.year == _y &&
                e.date.month == _m) {
              byDay.putIfAbsent(e.date.day, () => []).add(e);
            }
          }
          final total = byDay.values.fold(0, (s, l) => s + l.length);
          final first = DateTime(_y, _m, 1);
          final offset = (first.weekday + 1) % 7; // الأسبوع يبدأ بالسبت
          final days = DateTime(_y, _m + 1, 0).day;
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: () => _shift(-1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                  Text('${monthNames[_m - 1]} $_y',
                      style: const TextStyle(fontSize: 16)),
                  IconButton(
                    onPressed: () => _shift(1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                ],
              ),
              Row(
                children: [
                  for (final w in weekdayOrder)
                    Expanded(
                      child: Center(
                        child: Text(
                          weekdayNames[w]!,
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              GridView.count(
                crossAxisCount: 7,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 0.85,
                children: [
                  for (var i = 0; i < offset; i++) const SizedBox.shrink(),
                  for (var d = 1; d <= days; d++) _cell(d, byDay[d]),
                ],
              ),
              const SizedBox(height: 12),
              Text('مجموع الغيابات هذا الشهر: $total'),
              const Text(
                'اضغط على يوم فيه رقم أحمر لرؤية الغائبين.',
                style: TextStyle(fontSize: 12),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _cell(int day, List<ScoreEvent>? events) {
    final n = events?.length ?? 0;
    return InkWell(
      onTap: n > 0 ? () => _showDay(day, events!) : null,
      child: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: n > 0 ? Colors.red.shade50 : null,
          border: Border.all(color: Colors.grey.shade300, width: 0.5),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('$day', style: const TextStyle(fontSize: 13)),
            if (n > 0)
              Text(
                '$n',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.red.shade800,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
