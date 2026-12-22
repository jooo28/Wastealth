
import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Private test APKs retain the existing debug signer. Production signing is
// explicit and fail-closed; the secret file and keystore stay on the PC.
val productionSigning = providers.environmentVariable("WASTEALTH_PRODUCTION_SIGNING").orNull == "1"
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (productionSigning) {
    require(keystorePropertiesFile.isFile) { "Production signing requires android/key.properties" }
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
    for (field in listOf("storeFile", "storePassword", "keyAlias", "keyPassword")) {
        val value = keystoreProperties.getProperty(field)
        require(!value.isNullOrBlank() && !value.startsWith("YOUR_")) { "Missing production signing field: $field" }
    }
    val keystore = rootProject.file(keystoreProperties.getProperty("storeFile")).canonicalFile
    require(keystore.isFile) { "Production keystore file is missing" }
    // Keep the keystore outside the project folder, so zipping or copying the
    // project can never include it (the original upload was shared as a ZIP).
    val projectDir = rootProject.projectDir.parentFile.canonicalFile
    require(!keystore.path.startsWith(projectDir.path + File.separator)) {
        "Move the production keystore outside the project folder and update storeFile in android/key.properties"
    }
    require(keystore.name != "debug.keystore" && keystoreProperties.getProperty("keyAlias") != "androiddebugkey") {
        "Production signing cannot use the Android debug key"
    }
}

android {
    namespace = "com.example.waste2wealth"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17

        // Required by flutter_local_notifications
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // Google Play rejects com.example.*. Change it only with
        // release_tools/android_app_id.cjs after registering the new Android
        // app in Firebase (see OWNER_ACTION_CHECKLIST.md). The namespace above
        // stays as is; Android allows it to differ from the application ID.
        applicationId = "com.example.waste2wealth"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (productionSigning) {
            create("production") {
                storeFile = rootProject.file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (productionSigning) signingConfigs.getByName("production") else signingConfigs.getByName("debug")

            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

if (productionSigning && android.defaultConfig.applicationId.orEmpty().startsWith("com.example.")) {
    logger.warn("WARNING: production-signed build still uses ${android.defaultConfig.applicationId}. Google Play will reject it; sideload distribution only.")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

// Required by flutter_local_notifications
dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}