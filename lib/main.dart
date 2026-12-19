import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'models.dart';
import 'scoring.dart';
import 'session_screen.dart';
import 'state.dart';

void main() => runApp(const MoraqabaApp());

class MoraqabaApp extends StatefulWidget {
  const MoraqabaApp({super.key});

  @override
  State<MoraqabaApp> createState() => _MoraqabaAppState();
}

class _MoraqabaAppState extends State<MoraqabaApp> {
  late final AppState state;

  @override
  void initState() {
    super.initState();
    state = AppState(
      students: _demoStudents(),
      criteria: defaultCriteria,
      session: ClassSession(DateTime.now(), 1),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'المراقبة المستمرة',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.teal,
      ),
      home: SessionScreen(state: state),
    );
  }
}

List<Student> _demoStudents() {
  const last = [
    'بن علي', 'حداد', 'مرابط', 'سعدي', 'قاسمي',
    'عمراني', 'بوزيد', 'تواتي', 'شريف', 'لعرابي',
  ];
  const first = [
    'أحمد', 'إيمان', 'بلال', 'جميلة', 'حمزة',
    'خديجة', 'رياض', 'سلمى', 'ياسين', 'نور',
  ];
  return List.generate(45, (i) {
    return Student(
      number: i + 1,
      lastName: last[i % last.length],
      firstName: first[(i * 3 + i ~/ 10) % first.length],
      absenceExcused: i == 4, // مثال لحالة خاصة
      note: i == 4 ? 'شهادة طبية' : null,
    );
  });
}
