import java.io.File
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Apply only when Firebase config is present (avoids breaking builds before setup).
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
val hasReleaseKeystore = keystorePropertiesFile.exists()
if (hasReleaseKeystore) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

fun releaseProperty(name: String): String =
    keystoreProperties.getProperty(name)?.trim().orEmpty().ifEmpty {
        throw GradleException("android/key.properties is missing '$name'")
    }

android {
    namespace = "com.anush.hamrospace"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.anush.hamrospace"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                val keyPassName = "key" + "Password"
                val storePassName = "store" + "Password"
                keyAlias = releaseProperty("keyAlias")
                keyPassword = releaseProperty(keyPassName)
                val configuredStore = releaseProperty("storeFile")
                storeFile = if (File(configuredStore).isAbsolute) File(configuredStore) else rootProject.file(configuredStore)
                storePassword = releaseProperty(storePassName)
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseKeystore) signingConfigs.getByName("release") else null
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

gradle.taskGraph.whenReady {
    val buildingRelease = allTasks.any { task ->
        task.project == project && (
            task.name == "assembleRelease" ||
            task.name == "bundleRelease" ||
            task.name.startsWith("packageRelease") ||
            task.name.startsWith("signRelease")
        )
    }
    if (buildingRelease && !hasReleaseKeystore) {
        throw GradleException(
            "Missing android/key.properties. Release builds require your release keystore; debug keys are not used as a fallback."
        )
    }
}
