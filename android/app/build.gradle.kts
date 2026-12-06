import java.util.Properties

// Load the key.properties file
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(keystorePropertiesFile.inputStream())
}

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.nodgames.controlsurvive"
    compileSdk = flutter.compileSdkVersion
    // The Flutter-provided ndkVersion may reference a missing/corrupt NDK installation.
    // Use an installed NDK version present on this machine to avoid the "source.properties" error.
    ndkVersion = "27.1.12297006"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    signingConfigs {
        create("release") {
            storeFile = file(keystoreProperties["storeFile"] as String)
            storePassword = keystoreProperties["storePassword"] as String
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
        }
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.nodgames.controlsurvive"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }
    buildTypes {
        release {
            isMinifyEnabled = true // Enable code shrinking
            isShrinkResources = true // Keep resource shrinking enabled
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

flutter {
    source = "../.."
}

// Module dependencies
dependencies {
    implementation("com.google.android.gms:play-services-ads:21.0.0")
    // Play Games Services v2 (bulut kaydı); games_services eklentisiyle aynı sürüm.
    implementation("com.google.android.gms:play-services-games-v2:21.0.0")
    // WindowCompat.enableEdgeToEdge (zaten eklentilerle gelen 1.17.0 sürümü).
    implementation("androidx.core:core-ktx:1.17.0")
}

// Google Play "16 KB cihazlarda kilitlenebilir" uyarısı: shared_preferences'ın
// getirdiği androidx.datastore 1.2.0 içindeki libdatastore_shared_counter.so
// eski NDK (r20) ile derlenmiş. 1.3.0 NDK r27 ile derlenmiş sürümü kullanıyor.
configurations.all {
    resolutionStrategy.eachDependency {
        if (requested.group == "androidx.datastore") {
            useVersion("1.3.0")
            because("16 KB sayfa boyutu uyumluluğu (Play Console uyarısı)")
        }
    }
}
