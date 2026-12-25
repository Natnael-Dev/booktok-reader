plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Owner-managed signing inputs. No key file or password belongs in the repo.
val signingInputs = listOf(
    "BOOKTOK_KEYSTORE_PATH", "BOOKTOK_KEYSTORE_PASSWORD",
    "BOOKTOK_KEY_ALIAS", "BOOKTOK_KEY_PASSWORD"
).associateWith { providers.environmentVariable(it) }
val hasReleaseSigning = signingInputs.values.all { it.isPresent }
check(hasReleaseSigning || signingInputs.values.none { it.isPresent }) {
    "Set all four BOOKTOK signing inputs, or leave them unset for an unsigned build."
}

android {
    namespace = "app.booktok.reader"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "app.booktok.reader"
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

    if (hasReleaseSigning) {
        signingConfigs {
            create("release") {
                storeFile = file(signingInputs.getValue("BOOKTOK_KEYSTORE_PATH").get())
                storePassword = signingInputs.getValue("BOOKTOK_KEYSTORE_PASSWORD").get()
                keyAlias = signingInputs.getValue("BOOKTOK_KEY_ALIAS").get()
                keyPassword = signingInputs.getValue("BOOKTOK_KEY_PASSWORD").get()
            }
        }
    }

    buildTypes {
        release {
            // Never publish a release signed with the development key.
            signingConfig = if (hasReleaseSigning) signingConfigs.getByName("release") else null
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
