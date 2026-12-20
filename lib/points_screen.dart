import 'package:flutter/material.dart';

import 'dialogs.dart';
import 'excel_export.dart';
import 'models.dart';
import 'scoring.dart';
import 'state.dart';

class PointsScreen extends StatefulWidget {
  const PointsScreen({super.key, required this.state, required this.cls});

  final AppState state;
  final SchoolClass cls;

  @override
  State<PointsScreen> createState() => _PointsScreenState();
}

class _PointsScreenState extends State<PointsScreen> {
  /// 0 = كل القسم (ترتيب أبجدي)، 1 و2 = الفوج
  late int _g = widget.state.group;
  late int _year = widget.state.session.date.year;
  late int _month = widget.state.session.date.month;

  AppState get state => widget.state;
  SchoolClass get cls => widget.cls;

  void _shift(int d) {
    final dt = DateTime(_year, _month + d, 1);
    setState(() {
      _year = dt.year;
      _month = dt.month;
    });
  }

  Future<void> _export() async {
    final ok = await exportClasses(state, [cls], _year, _month);
    if (!ok && mounted) snack(context, 'لا يوجد تلاميذ للتصدير');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('النقاط الشهرية'),
        actions: [
          IconButton(
            tooltip: 'تصدير Excel',
            icon: const Icon(Icons.ios_share),
            onPressed: _export,
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final students = _g == 0 ? cls.sortedAll : cls.group(_g);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 1, label: Text('فوج 1')),
                      ButtonSegment(value: 2, label: Text('فوج 2')),
                      ButtonSegment(value: 0, label: Text('كل القسم')),
                    ],
                    selected: {_g},
                    onSelectionChanged: (v) => setState(() => _g = v.first),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: () => _shift(-1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                  Text('${monthNames[_month - 1]} $_year'),
                  IconButton(
                    onPressed: () => _shift(1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columnSpacing: 14,
                      headingRowHeight: 56,
                      dataRowMinHeight: 36,
                      dataRowMaxHeight: 40,
                      columns: [
                        const DataColumn(label: Text('التلميذ')),
                        for (final c in state.criteria)
                          DataColumn(
                            label: Text('${c.name}\n/${fmt(c.max)}',
                                textAlign: TextAlign.center),
                            numeric: true,
                          ),
                        DataColumn(
                          label: Text('المجموع\n/${fmt(state.totalWeight)}',
                              textAlign: TextAlign.center),
                          numeric: true,
                        ),
                      ],
                      rows: [
                        for (var i = 0; i < students.length; i++)
                          DataRow(cells: [
                            DataCell(Text('${i + 1}. ${students[i].fullName}')),
                            for (final c in state.criteria)
                              DataCell(_scoreText(students[i], c)),
                            DataCell(Text(
                              fmt(state.totalOf(cls, students[i],
                                  year: _year, month: _month)),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            )),
                          ]),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _scoreText(Student st, Criterion c) {
    final v = state.scoreOf(cls, st, c, year: _year, month: _month);
    final low = c.kind == CriterionKind.deduct && v <= c.max * 0.4;
    return Text(
      fmt(v),
      style: TextStyle(color: low ? Colors.red.shade700 : null),
    );
  }
}
