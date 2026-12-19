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

## ما في هذه النسخة
- شاشة تسجيل الحصة (شبكة 4 أعمدة، 5 معايير، تاريخ وحصة)
- حساب النقاط: خصم 0.5 للغياب والسلوك والأدوات والدروس، وإضافة 0.5 للمشاركة
- غياب مبرَّر لحالة خاصة (التلميذ رقم 5 مثال)
- جدول النقاط الشهرية (زر الجدول أعلى الشاشة)
- البيانات في الذاكرة فقط: تضيع عند إغلاق التطبيق

## القادم
قاعدة بيانات محلية، التطبيقات (نقطة من 5)، استيراد Excel، بطاقة التلميذ، التصدير.

## بناء APK بدون حاسوب تطوير (GitHub Actions)
1. أنشئ حسابا في github.com ثم مستودعا جديدا (New repository).
2. ارفع كل محتويات هذا المجلد (Add file > Upload files)، بما فيها lib و test و pubspec.yaml.
3. أنشئ الملف .github/workflows/build-apk.yml (Add file > Create new file) والصق فيه محتوى الملف الموجود في هذا المجلد.
4. افتح تبويب Actions، اختر Build APK ثم Run workflow.
5. بعد 5 إلى 10 دقائق افتح التشغيل الناجح ونزّل moraqaba-apk من قسم Artifacts، فك الضغط وثبّت app-release.apk.
