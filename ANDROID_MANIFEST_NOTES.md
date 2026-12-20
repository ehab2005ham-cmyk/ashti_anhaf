# AndroidManifest.xml — تعديلات مطلوبة

أضف التصاريح التالية داخل عنصر `<manifest>` (مع إبقاء package/namespace وفق مشروعك):

```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />

<!-- Health Connect: اطلب فقط أنواع البيانات التي تستخدمها فعلياً -->
<uses-permission android:name="android.permission.health.READ_STEPS" />
<uses-permission android:name="android.permission.health.READ_WEIGHT" />

<queries>
    <package android:name="com.google.android.apps.healthdata" />
    <intent>
        <action android:name="androidx.health.ACTION_SHOW_PERMISSIONS_RATIONALE" />
    </intent>
</queries>
```

داخل `<application>` أضف activity rationale الخاصة بـ Health Connect إذا كان إصدار مكتبة `health` وإعدادها يتطلبانها، مع التأكد من مراجعة وثائق الإصدار الذي تثبته. كذلك تحقق من `minSdk` المطلوب من حزم geolocator وhealth وflutter_local_notifications في Gradle.

للتذكيرات على Android 13+ يلزم طلب إذن الإشعارات وقت التشغيل (موجود في `NotificationService`). لا تضف صلاحية المنبهات الدقيقة `SCHEDULE_EXACT_ALARM` لأن التطبيق يستخدم `inexactAllowWhileIdle`.

ملاحظة: هذا المستودع يحتوي مجلد `lib/` وملفات الأصول و`pubspec.yaml` فقط؛ أنشئ ملفات Android القياسية عبر `flutter create .` داخل مجلد المشروع، ثم طبّق التصاريح أعلاه.
