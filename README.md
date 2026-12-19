# المراقبة المستمرة — النسخة 0.1

## التشغيل
1. ثبّت Flutter: https://docs.flutter.dev/get-started/install
2. أنشئ مجلد المشروع الأصلي (فيه مجلد android):
   flutter create --org com.example --project-name moraqaba moraqaba_app
3. انسخ `lib/` و `test/` و `pubspec.yaml` من هذا المجلد فوق ما في `moraqaba_app` (استبدل الملفات).
4. شغّل:
   cd moraqaba_app
   flutter pub get
   flutter test
   flutter run

## ما في النسخة 0.3
- شاشة الأقسام: إضافة قسم وتعديل اسمه وحذفه
- لكل قسم فوجان، ولكل فوج شبكة تسجيل مستقلة
- إضافة تلميذ (يدوي)، نقله بين الفوجين، حذفه
- ترتيب أبجدي (لقب ثم اسم) في كل القوائم
- الغياب: ضغطة = غائب (أحمر ويُخصم). التبرير من بطاقة التلميذ (ضغطة مطولة على المربع)
- بطاقة التلميذ: نقاطه، تسجيلات الشهر، تبرير/حذف تسجيل، إدخال نقطة التطبيقات
- حفظ دائم في الهاتف (يعمل بدون إنترنت)

## القادم
استيراد التلاميذ من Excel، تصدير Excel، تقويم الغيابات، صفحة الأستاذ.

## بناء APK بدون حاسوب تطوير (GitHub Actions)
1. أنشئ حسابا في github.com ثم مستودعا جديدا (New repository).
2. ارفع كل محتويات هذا المجلد (Add file > Upload files)، بما فيها lib و test و pubspec.yaml.
3. أنشئ الملف .github/workflows/build-apk.yml (Add file > Create new file) والصق فيه محتوى الملف الموجود في هذا المجلد.
4. افتح تبويب Actions، اختر Build APK ثم Run workflow.
5. بعد 5 إلى 10 دقائق افتح التشغيل الناجح ونزّل moraqaba-apk من قسم Artifacts، فك الضغط وثبّت app-release.apk.
