import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'models.dart';

/// حفظ كل قسم في ملف JSON داخل ذاكرة التطبيق (يعمل بدون إنترنت)
class Storage {
  Directory? _dir;

  Future<Directory> _root() async {
    final existing = _dir;
    if (existing != null) return existing;
    final base = await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}/moraqaba');
    if (!await d.exists()) await d.create(recursive: true);
    _dir = d;
    return d;
  }

  Future<List<SchoolClass>> loadAll() async {
    final d = await _root();
    final out = <SchoolClass>[];
    await for (final f in d.list()) {
      if (f is File && f.path.endsWith('.json')) {
        try {
          final map = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
          out.add(SchoolClass.fromJson(map));
        } catch (_) {
          // ملف تالف: نتجاهله بدل أن يتعطل التطبيق
        }
      }
    }
    out.sort(compareClasses);
    return out;
  }

  Future<void> save(SchoolClass c) async {
    final d = await _root();
    final target = File('${d.path}/${c.id}.json');
    final tmp = File('${d.path}/${c.id}.tmp');
    await tmp.writeAsString(jsonEncode(c.toJson()), flush: true);
    await tmp.rename(target.path);
  }

  Future<void> delete(SchoolClass c) async {
    final d = await _root();
    final f = File('${d.path}/${c.id}.json');
    if (await f.exists()) await f.delete();
  }

  Future<String?> loadSettings() async {
    final d = await _root();
    final f = File('${d.path}/settings.cfg');
    if (!await f.exists()) return null;
    return f.readAsString();
  }

  Future<void> saveSettings(String json) async {
    final d = await _root();
    final tmp = File('${d.path}/settings.tmp');
    await tmp.writeAsString(json, flush: true);
    await tmp.rename('${d.path}/settings.cfg');
  }
}
