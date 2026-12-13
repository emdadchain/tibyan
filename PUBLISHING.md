# دليل نشر تِبيان

## 1. تجهيز جهازك (Windows)
1. ثبّت **Flutter** (الإصدار 3.47 أو أحدث) من الموقع الرسمي flutter.dev، ثم أضف مجلد `flutter\bin` إلى متغير PATH.
2. ثبّت **Android Studio**، ومن داخله ثبّت Android SDK وأداة Command-line Tools.
3. نفّذ في الطرفية:
   ```powershell
   flutter doctor --android-licenses
   flutter doctor
   ```
   يجب أن تظهر علامة ✓ بجانب Flutter وAndroid toolchain.

## 2. التجربة على هاتف حقيقي
1. فعّل «خيارات المطوّر» على هاتف Android، ثم فعّل منها «تصحيح USB».
2. صل الهاتف بالكمبيوتر بكابل USB، ووافق على رسالة الإذن التي تظهر على الهاتف.
3. داخل مجلد `tibyan` نفّذ:
   ```powershell
   flutter pub get
   flutter run --release
   ```
4. جرّب ما يلي: افتح البقرة، وشغّل التلاوة، وأوقفها مؤقتاً، وقدّمها، ثم اقفل الشاشة. افتح التفسير، واحفظ فاصلاً، ثم أغلق التطبيق وأعد فتحه. فعّل وضع الطيران وافتح سورة سبق تحميلها.

## 3. مفتاح التوقيع (Google Play)
المفتاح يثبت أنك صاحب التطبيق. **إذا فقدته لن تستطيع رفع تحديثات**، فاحفظ نسخة منه في مكان آمن خارج الجهاز.

```powershell
keytool -genkey -v -keystore $env:USERPROFILE\upload-keystore.jks `
  -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```
(أداة `keytool` موجودة داخل Android Studio في المسار `jbr\bin`.)

بعدها انسخ `android/key.properties.example` باسم `android/key.properties`، واكتب فيه كلمتي المرور ومسار الملف. إعدادات البناء تقرأ هذا الملف تلقائياً.

## 4. بناء نسخة المتجر
```powershell
flutter build appbundle --release
```
الملف الناتج: `build\app\outputs\bundle\release\app-release.aab`

## 5. Google Play Console
1. أنشئ حساب مطوّر من play.google.com/console (رسوم لمرة واحدة).
2. أنشئ تطبيقاً جديداً باسم «تِبيان»، واختر العربية لغةً افتراضية.
3. ارفع ملف `.aab` إلى مسار «الاختبار الداخلي» أولاً.
4. أكمل البيانات المطلوبة: سياسة الخصوصية، وتصنيف المحتوى، والفئة المستهدفة، وأمان البيانات. التطبيق لا يجمع أي بيانات شخصية، فالحفظ كله محلي.
5. ارفع لقطات الشاشة، وصورة العرض بمقاس 1024×500، والأيقونة `assets/icon/app_icon.png`.

## 6. App Store (iOS)
- يتطلب جهاز **Mac** فيه Xcode، وحساب Apple Developer Program (اشتراك سنوي).
- على الـ Mac: افتح `ios/Runner.xcworkspace`، واختر فريقك من Signing & Capabilities، ثم نفّذ `flutter build ipa` وارفع الملف عبر تطبيق Transporter أو Xcode.

## 7. إعادة توليد الأيقونة (عند تعديلها)
```powershell
dart run flutter_launcher_icons
```
