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

## ما في النسخة 0.4
- الأقسام بالمستوى والرقم (1م..4م، حتى 20 قسما لكل مستوى): الزر ينشئ القسم التالي تلقائيا
- أفواج (فوجان لكل قسم) وإدارة التلاميذ: إضافة، تعديل، نقل، حذف. الاسم واللقب 3 حروف على الأقل
- استيراد Excel: قسم واحد أو عدة أقسام (عمود "القسم" أو ورقة لكل قسم)
- تصدير Excel: ملف لكل قسم وشهر (النقاط، الغيابات، ملاحظات) بترتيب أبجدي
- تقويم الغيابات، نقاط التطبيقات، الحالات الخاصة
- صفحة الأستاذ: بياناتي، أوزان المعايير (مجموعها 20)، جدول الحصص
- حفظ دائم بدون إنترنت

## شكل ملف Excel للاستيراد
أعمدة بعناوين: اللقب، الاسم، القسم (اختياري)، الفوج (اختياري). صيغة xlsx فقط.

## بناء APK بدون حاسوب تطوير (GitHub Actions)
1. أنشئ حسابا في github.com ثم مستودعا جديدا (New repository).
2. ارفع كل محتويات هذا المجلد (Add file > Upload files)، بما فيها lib و test و pubspec.yaml.
3. أنشئ الملف .github/workflows/build-apk.yml (Add file > Create new file) والصق فيه محتوى الملف الموجود في هذا المجلد.
4. افتح تبويب Actions، اختر Build APK ثم Run workflow.
5. بعد 5 إلى 10 دقائق افتح التشغيل الناجح ونزّل moraqaba-apk من قسم Artifacts، فك الضغط وثبّت app-release.apk.
