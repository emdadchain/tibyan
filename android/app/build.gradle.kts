import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // يجب تطبيق إضافة Flutter بعد إضافتي Android وKotlin.
    id("dev.flutter.flutter-gradle-plugin")
}

// بيانات مفتاح التوقيع تُقرأ من android/key.properties (لا يُرفع إلى Git).
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.emdadchain.tibyan"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.emdadchain.tibyan"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // رقم الإصدار يُؤخذ من version في pubspec.yaml.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = keystoreProperties["storeFile"]?.let { file(it) }
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    packaging {
        jniLibs {
            // ضغط المكتبات الأصلية يصغّر ملف APK كثيراً.
            useLegacyPackaging = true
            // مكتبة PDFium تأتي مع حزمة تقليب الصفحات لعرض ملفات PDF،
            // والتطبيق لا يعرض PDF، فلا حاجة لها.
            excludes += setOf("**/libpdfium.so")
        }
    }

    buildTypes {
        release {
            // يُستخدم مفتاح الإصدار إن وُجد key.properties، وإلا مفتاح التطوير
            // حتى يعمل `flutter run --release` للتجربة.
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
