import 'package:flutter/material.dart';

import 'models.dart';
import 'scoring.dart';
import 'state.dart';

class PointsScreen extends StatelessWidget {
  const PointsScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final d = state.session.date;
    return Scaffold(
      appBar: AppBar(title: Text('النقاط · ${monthNames[d.month - 1]} ${d.year}')),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          return SingleChildScrollView(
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
                  for (final st in state.students)
                    DataRow(cells: [
                      DataCell(Text('${st.number}. ${st.fullName}')),
                      for (final c in state.criteria)
                        DataCell(Text(
                          fmt(state.scoreOf(st, c, year: d.year, month: d.month)),
                          style: TextStyle(
                            color: state.scoreOf(st, c,
                                        year: d.year, month: d.month) <=
                                    c.max * 0.4 &&
                                    c.kind != CriterionKind.add
                                ? Colors.red.shade700
                                : null,
                          ),
                        )),
                      DataCell(Text(
                        fmt(state.totalOf(st, year: d.year, month: d.month)),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      )),
                    ]),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
