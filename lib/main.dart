import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'home_screen.dart';
import 'state.dart';
import 'storage.dart';

void main() => runApp(const MoraqabaApp());

class MoraqabaApp extends StatefulWidget {
  const MoraqabaApp({super.key});

  @override
  State<MoraqabaApp> createState() => _MoraqabaAppState();
}

class _MoraqabaAppState extends State<MoraqabaApp> {
  late final AppState state = AppState(storage: Storage());

  @override
  void initState() {
    super.initState();
    state.load();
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
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.teal),
      home: HomeScreen(state: state),
    );
  }
}
