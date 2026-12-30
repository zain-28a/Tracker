plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.disciline.disciline"
    // At least 37: flutter_local_notifications asks for it. Flutter itself still names 36.
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // The java.time classes that flutter_local_notifications schedules with.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.disciline.disciline"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // Android 10: the app never runs on the Skia backend, so shader filters are always available.
        minSdk = 29
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // The owner's private key, when CI provides it (see android/ci/README.md).
    val ownerKeystore = System.getenv("DISCILINE_KEYSTORE")
    if (ownerKeystore != null) {
        signingConfigs.create("owner") {
            storeFile = file(ownerKeystore)
            storePassword = System.getenv("DISCILINE_KEYSTORE_PASSWORD")
            keyAlias = "disciline"
            keyPassword = System.getenv("DISCILINE_KEYSTORE_PASSWORD")
        }
    }

    buildTypes {
        release {
            // Without the private key, the debug key, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName(if (ownerKeystore != null) "owner" else "debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
