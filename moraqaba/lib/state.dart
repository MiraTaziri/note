import 'dart:convert';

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
  final List<Slot> timetable = [];
  List<Criterion> criteria = List<Criterion>.of(defaultCriteria);

  String teacherName = '';
  String school = '';
  String subject = '';
  String schoolYear = '';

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

  void _persistSettings() {
    final st = storage;
    if (st == null) return;
    final json = jsonEncode({
      'teacher': {
        'name': teacherName,
        'school': school,
        'subject': subject,
        'year': schoolYear,
      },
      'weights': {for (final c in criteria) c.key: c.max},
      'timetable': timetable.map((s) => s.toJson()).toList(),
    });
    _queue = _queue.then((_) => st.saveSettings(json)).catchError((_) {});
  }

  void _applySettings(Map<String, dynamic> j) {
    final t = (j['teacher'] as Map?)?.cast<String, dynamic>();
    teacherName = (t?['name'] as String?) ?? '';
    school = (t?['school'] as String?) ?? '';
    subject = (t?['subject'] as String?) ?? '';
    schoolYear = (t?['year'] as String?) ?? '';
    final w = (j['weights'] as Map?)
        ?.map((k, v) => MapEntry(k as String, (v as num).toDouble()));
    if (w != null) _rebuildCriteria(w);
    timetable
      ..clear()
      ..addAll(((j['timetable'] as List?) ?? [])
          .map((e) => Slot.fromJson(e as Map<String, dynamic>)));
  }

  void _rebuildCriteria(Map<String, double> w) {
    criteria = defaultCriteria
        .map((c) => Criterion(c.key, c.name, w[c.key] ?? c.max, c.kind,
            step: c.step))
        .toList();
  }

  Future<void> load() async {
    final st = storage;
    if (st != null) {
      final list = await st.loadAll();
      classes
        ..clear()
        ..addAll(list);
      final raw = await st.loadSettings();
      if (raw != null) {
        try {
          _applySettings(jsonDecode(raw) as Map<String, dynamic>);
        } catch (_) {}
      }
    }
    loaded = true;
    notifyListeners();
  }

  double get totalWeight => criteria.fold(0.0, (s, c) => s + c.max);

  // ---------- صفحة الأستاذ ----------

  void updateTeacher({
    required String name,
    required String schoolName,
    required String subjectName,
    required String year,
  }) {
    teacherName = name.trim();
    school = schoolName.trim();
    subject = subjectName.trim();
    schoolYear = year.trim();
    _persistSettings();
    notifyListeners();
  }

  /// يغيّر أوزان المعايير. يرفض إذا لم يكن المجموع 20
  bool setWeights(Map<String, double> w) {
    var sum = 0.0;
    for (final c in defaultCriteria) {
      final v = w[c.key] ?? c.max;
      if (v < 0) return false;
      sum += v;
    }
    if ((sum - kTotalPoints).abs() > 0.001) return false;
    _rebuildCriteria(w);
    _persistSettings();
    notifyListeners();
    return true;
  }

  void addSlot(Slot s) {
    timetable.add(s);
    _persistSettings();
    notifyListeners();
  }

  void removeSlot(Slot s) {
    timetable.remove(s);
    _persistSettings();
    notifyListeners();
  }

  // ---------- الأقسام ----------

  SchoolClass? classById(String id) {
    for (final c in classes) {
      if (c.id == id) return c;
    }
    return null;
  }

  SchoolClass? findClass(int level, int number) {
    for (final c in classes) {
      if (c.level == level && c.number == number) return c;
    }
    return null;
  }

  /// أصغر رقم غير مستعمل في المستوى، أو null إذا اكتمل (20 قسما)
  int? nextNumber(int level) {
    for (var n = 1; n <= kMaxClassesPerLevel; n++) {
      if (findClass(level, n) == null) return n;
    }
    return null;
  }

  SchoolClass _create(int level, int number) {
    final c = SchoolClass(id: _newId(), level: level, number: number);
    classes.add(c);
    classes.sort(compareClasses);
    _persist(c);
    return c;
  }

  /// ينشئ القسم التالي في المستوى (مثلا 2م3 بعد 2م2)
  SchoolClass? addClass(int level) {
    final n = nextNumber(level);
    if (n == null) return null;
    final c = _create(level, n);
    notifyListeners();
    return c;
  }

  SchoolClass ensureClass(int level, int number) {
    final ex = findClass(level, number);
    if (ex != null) return ex;
    final c = _create(level, number);
    notifyListeners();
    return c;
  }

  void deleteClass(SchoolClass c) {
    classes.remove(c);
    timetable.removeWhere((s) => s.classId == c.id);
    final st = storage;
    if (st != null) {
      _queue = _queue.then((_) => st.delete(c)).catchError((_) {});
    }
    _persistSettings();
    notifyListeners();
  }

  // ---------- التلاميذ ----------

  Student newStudent(String last, String first, int g) => Student(
        id: _newId(),
        lastName: last.trim(),
        firstName: first.trim(),
        group: g,
      );

  Student addStudent(SchoolClass c, String last, String first, int g) {
    final s = newStudent(last, first, g);
    c.students.add(s);
    _persist(c);
    notifyListeners();
    return s;
  }

  void addStudentsBatch(SchoolClass c, List<Student> list) {
    c.students.addAll(list);
    _persist(c);
    notifyListeners();
  }

  void updateStudent(SchoolClass c, Student s, String last, String first) {
    s.lastName = last.trim();
    s.firstName = first.trim();
    _persist(c);
    notifyListeners();
  }

  void setNote(SchoolClass c, Student s, String? note) {
    final v = note?.trim();
    s.note = (v == null || v.isEmpty) ? null : v;
    _persist(c);
    notifyListeners();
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
