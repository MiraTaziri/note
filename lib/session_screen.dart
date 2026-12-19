import 'package:flutter/material.dart';

import 'models.dart';
import 'points_screen.dart';
import 'scoring.dart';
import 'state.dart';

class SessionScreen extends StatefulWidget {
  const SessionScreen({super.key, required this.state});

  final AppState state;

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  int _selected = 0;

  static const _hints = {
    'absence': 'الكل حاضر. اضغط على الغائب، وضغطة ثانية تلغي التسجيل.',
    'participation': 'كل ضغطة تضيف 0.5، وضغطة مطولة تنقص.',
    'behavior': 'اضغط على من أساء التصرف (خصم 0.5).',
    'supplies': 'اضغط على من نسي أدواته (خصم 0.5).',
    'lessons': 'اضغط على من لم يكتب الدرس (خصم 0.5).',
  };

  AppState get s => widget.state;

  List<Criterion> get _sessionCriteria =>
      s.criteria.where((c) => c.kind != CriterionKind.graded).toList();

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: s.session.date,
      firstDate: DateTime(2024),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      s.setSession(ClassSession(picked, s.session.period));
    }
  }

  void _changePeriod(int delta) {
    final p = (s.session.period + delta).clamp(1, 10);
    s.setSession(ClassSession(s.session.date, p));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final criteria = _sessionCriteria;
        final c = criteria[_selected];
        return Scaffold(
          appBar: AppBar(
            title: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('القسم 3 متوسط 2', style: TextStyle(fontSize: 16)),
                Text('الرياضيات', style: TextStyle(fontSize: 12)),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'النقاط الشهرية',
                icon: const Icon(Icons.table_chart_outlined),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => PointsScreen(state: s)),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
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
                child: GridView.builder(
                  padding: const EdgeInsets.all(8),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                    childAspectRatio: 1.15,
                  ),
                  itemCount: s.students.length,
                  itemBuilder: (_, i) => _tile(s.students[i], c),
                ),
              ),
              _bottomBar(c),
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

  Widget _tile(Student st, Criterion c) {
    final count = s.countInSession(st, c);
    final excused = s.excusedInSession(st, c);
    final score = s.scoreOf(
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
            s.addOne(st, c);
          } else {
            s.toggle(st, c);
          }
        },
        onLongPress: () {
          if (c.kind == CriterionKind.add) s.removeOne(st, c);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${st.number}',
                      style: TextStyle(fontSize: 11, color: fg)),
                  if (st.absenceExcused && c.key == 'absence')
                    Icon(Icons.shield_outlined, size: 12, color: fg),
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

  Widget _bottomBar(Criterion c) {
    final text = c.kind == CriterionKind.add
        ? 'مجموع المشاركات: ${s.totalInSession(c)} · مشاركون: ${s.studentsWithEvent(c)}'
        : '${c.name}: ${s.studentsWithEvent(c)} من ${s.students.length}';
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
