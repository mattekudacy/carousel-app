plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.carousel.carousel_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "27.0.12077973"

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.carousel.carousel_app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true
    }

    // Fixed test key supplied by CI; local builds fall back to the debug key.
    val testKeystorePath = System.getenv("TEST_KEYSTORE_PATH")
    signingConfigs {
        if (testKeystorePath != null) {
            create("ciTest") {
                storeFile = file(testKeystorePath)
                storeType = "PKCS12"
                storePassword = System.getenv("TEST_KEYSTORE_PASSWORD")
                keyAlias = "carousel-test"
                keyPassword = System.getenv("TEST_KEYSTORE_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            // TODO: Use a separate release key before publishing to a store.
            signingConfig = signingConfigs.getByName(
                if (testKeystorePath != null) "ciTest" else "debug"
            )
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")
}

flutter {
    source = "../.."
}
