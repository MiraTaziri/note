import 'package:flutter/foundation.dart';

import 'models.dart';
import 'scoring.dart';

class AppState extends ChangeNotifier {
  AppState({
    required this.students,
    required this.criteria,
    required this.session,
  });

  final List<Student> students;
  final List<Criterion> criteria;
  ClassSession session;

  final List<ScoreEvent> _events = [];
  final Map<String, double> _graded = {};

  void setSession(ClassSession x) {
    session = x;
    notifyListeners();
  }

  double get totalWeight => criteria.fold(0.0, (s, c) => s + c.max);

  bool _match(ScoreEvent e, Student st, Criterion c, [ClassSession? s]) =>
      e.studentNumber == st.number &&
      e.criterionKey == c.key &&
      (s == null || e.session.key == s.key);

  int countInSession(Student st, Criterion c) =>
      _events.where((e) => _match(e, st, c, session)).length;

  bool excusedInSession(Student st, Criterion c) =>
      _events.any((e) => _match(e, st, c, session) && e.excused);

  int studentsWithEvent(Criterion c) =>
      students.where((st) => countInSession(st, c) > 0).length;

  int totalInSession(Criterion c) =>
      students.fold(0, (s, st) => s + countInSession(st, c));

  ScoreEvent _newEvent(Student st, Criterion c) => ScoreEvent(
        studentNumber: st.number,
        criterionKey: c.key,
        session: session,
        excused: c.key == 'absence' && st.absenceExcused,
      );

  /// معايير الخصم: ضغطة تسجل الحالة، وضغطة ثانية تلغيها
  void toggle(Student st, Criterion c) {
    final i = _events.indexWhere((e) => _match(e, st, c, session));
    if (i >= 0) {
      _events.removeAt(i);
    } else {
      _events.add(_newEvent(st, c));
    }
    notifyListeners();
  }

  /// المشاركة: كل ضغطة تضيف حدثا
  void addOne(Student st, Criterion c) {
    _events.add(_newEvent(st, c));
    notifyListeners();
  }

  void removeOne(Student st, Criterion c) {
    final i = _events.lastIndexWhere((e) => _match(e, st, c, session));
    if (i >= 0) {
      _events.removeAt(i);
      notifyListeners();
    }
  }

  String _gKey(Student st, Criterion c, int year, int month) =>
      '${st.number}|${c.key}|$year-$month';

  void setGraded(Student st, Criterion c, int year, int month, double v) {
    _graded[_gKey(st, c, year, month)] = v;
    notifyListeners();
  }

  double scoreOf(Student st, Criterion c, {required int year, required int month}) {
    final events = _events.where((e) =>
        _match(e, st, c) &&
        e.session.date.year == year &&
        e.session.date.month == month);
    return computeScore(c, events, gradedValue: _graded[_gKey(st, c, year, month)]);
  }

  double totalOf(Student st, {required int year, required int month}) =>
      criteria.fold(0.0, (s, c) => s + scoreOf(st, c, year: year, month: month));
}
