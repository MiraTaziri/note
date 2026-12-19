import 'package:flutter/foundation.dart';

import 'models.dart';
import 'scoring.dart';
import 'storage.dart';

DateTime _today() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

class AppState extends ChangeNotifier {
  AppState({this.storage});

  final Storage? storage;
  final List<SchoolClass> classes = [];
  final List<Criterion> criteria = defaultCriteria;

  bool loaded = false;
  int group = 1;
  ClassSession session = ClassSession(_today(), 1);

  Future<void> _queue = Future.value();
  int _idCounter = 0;

  String _newId() => '${DateTime.now().microsecondsSinceEpoch}-${_idCounter++}';

  void _persist(SchoolClass c) {
    final st = storage;
    if (st == null) return;
    _queue = _queue.then((_) => st.save(c)).catchError((_) {});
  }

  Future<void> load() async {
    final st = storage;
    if (st != null) {
      final list = await st.loadAll();
      classes
        ..clear()
        ..addAll(list);
    }
    loaded = true;
    notifyListeners();
  }

  double get totalWeight => criteria.fold(0.0, (s, c) => s + c.max);

  // ---------- الأقسام ----------

  SchoolClass addClass(String name) {
    final c = SchoolClass(id: _newId(), name: name.trim());
    classes.add(c);
    classes.sort((a, b) => a.name.compareTo(b.name));
    _persist(c);
    notifyListeners();
    return c;
  }

  void renameClass(SchoolClass c, String name) {
    c.name = name.trim();
    classes.sort((a, b) => a.name.compareTo(b.name));
    _persist(c);
    notifyListeners();
  }

  void deleteClass(SchoolClass c) {
    classes.remove(c);
    final st = storage;
    if (st != null) {
      _queue = _queue.then((_) => st.delete(c)).catchError((_) {});
    }
    notifyListeners();
  }

  // ---------- التلاميذ ----------

  Student addStudent(SchoolClass c, String last, String first, int g) {
    final s = Student(
      id: _newId(),
      lastName: last.trim(),
      firstName: first.trim(),
      group: g,
    );
    c.students.add(s);
    _persist(c);
    notifyListeners();
    return s;
  }

  /// تلميذ لم يعد يزاول دراسته: يُحذف مع كل تسجيلاته
  void removeStudent(SchoolClass c, Student s) {
    c.students.remove(s);
    c.events.removeWhere((e) => e.studentId == s.id);
    c.graded.removeWhere((k, _) => k.startsWith('${s.id}|'));
    _persist(c);
    notifyListeners();
  }

  void moveStudent(SchoolClass c, Student s, int toGroup) {
    s.group = toGroup;
    _persist(c);
    notifyListeners();
  }

  // ---------- الحصة ----------

  void setSession(ClassSession x) {
    session = x;
    notifyListeners();
  }

  void setGroup(int g) {
    group = g;
    notifyListeners();
  }

  // ---------- التسجيل ----------

  bool _match(ScoreEvent e, Student st, Criterion cr, [ClassSession? s]) =>
      e.studentId == st.id &&
      e.criterionKey == cr.key &&
      (s == null || e.sessionKey == s.key);

  int countInSession(SchoolClass c, Student st, Criterion cr) =>
      c.events.where((e) => _match(e, st, cr, session)).length;

  bool excusedInSession(SchoolClass c, Student st, Criterion cr) =>
      c.events.any((e) => _match(e, st, cr, session) && e.excused);

  int studentsWithEvent(SchoolClass c, List<Student> list, Criterion cr) =>
      list.where((st) => countInSession(c, st, cr) > 0).length;

  int totalInSession(SchoolClass c, List<Student> list, Criterion cr) =>
      list.fold(0, (s, st) => s + countInSession(c, st, cr));

  ScoreEvent _newEvent(Student st, Criterion cr) => ScoreEvent(
        studentId: st.id,
        criterionKey: cr.key,
        date: session.date,
        period: session.period,
      );

  /// معايير الخصم: ضغطة تسجل الحالة، وضغطة ثانية تلغيها
  void toggle(SchoolClass c, Student st, Criterion cr) {
    final i = c.events.indexWhere((e) => _match(e, st, cr, session));
    if (i >= 0) {
      c.events.removeAt(i);
    } else {
      c.events.add(_newEvent(st, cr));
    }
    _persist(c);
    notifyListeners();
  }

  void addOne(SchoolClass c, Student st, Criterion cr) {
    c.events.add(_newEvent(st, cr));
    _persist(c);
    notifyListeners();
  }

  void removeOne(SchoolClass c, Student st, Criterion cr) {
    final i = c.events.lastIndexWhere((e) => _match(e, st, cr, session));
    if (i >= 0) {
      c.events.removeAt(i);
      _persist(c);
      notifyListeners();
    }
  }

  // ---------- بطاقة التلميذ ----------

  List<ScoreEvent> eventsOf(SchoolClass c, Student st, int year, int month) {
    final list = c.events
        .where((e) =>
            e.studentId == st.id &&
            e.date.year == year &&
            e.date.month == month)
        .toList();
    list.sort((a, b) {
      final d = b.date.compareTo(a.date);
      return d != 0 ? d : b.period.compareTo(a.period);
    });
    return list;
  }

  void setExcused(SchoolClass c, ScoreEvent e, bool v) {
    e.excused = v;
    _persist(c);
    notifyListeners();
  }

  void removeEvent(SchoolClass c, ScoreEvent e) {
    c.events.remove(e);
    _persist(c);
    notifyListeners();
  }

  // ---------- النقاط ----------

  String _gKey(Student st, Criterion cr, int year, int month) =>
      '${st.id}|${cr.key}|$year-$month';

  void setGraded(SchoolClass c, Student st, Criterion cr, int year, int month,
      double v) {
    c.graded[_gKey(st, cr, year, month)] = v;
    _persist(c);
    notifyListeners();
  }

  double scoreOf(SchoolClass c, Student st, Criterion cr,
      {required int year, required int month}) {
    final events = c.events.where((e) =>
        e.studentId == st.id &&
        e.criterionKey == cr.key &&
        e.date.year == year &&
        e.date.month == month);
    return computeScore(cr, events,
        gradedValue: c.graded[_gKey(st, cr, year, month)]);
  }

  double totalOf(SchoolClass c, Student st,
          {required int year, required int month}) =>
      criteria.fold(
          0.0, (s, cr) => s + scoreOf(c, st, cr, year: year, month: month));
}
