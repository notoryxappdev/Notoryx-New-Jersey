import java.util.Properties

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

val releaseKeyFields = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
val missingReleaseKeyFields = releaseKeyFields.filter {
    (keystoreProperties[it] as String?).isNullOrBlank()
}
val releaseStoreFile = (keystoreProperties["storeFile"] as String?)
    ?.takeIf { it.isNotBlank() }
    ?.let { file(it) }
val hasReleaseKey = keystorePropertiesFile.exists() &&
    missingReleaseKeyFields.isEmpty() &&
    releaseStoreFile?.isFile == true
val allowDebugSignedRelease =
    (findProperty("notoryx.allowDebugSignedRelease") as String?)?.toBoolean() == true ||
        System.getenv("NOTORYX_ALLOW_DEBUG_SIGNED_RELEASE")?.toBoolean() == true
val releaseKeyProblem = when {
    !keystorePropertiesFile.exists() -> "android/key.properties was not found"
    missingReleaseKeyFields.isNotEmpty() ->
        "android/key.properties is missing " + missingReleaseKeyFields.joinToString(", ")
    releaseStoreFile?.isFile != true ->
        "the keystore named in android/key.properties was not found: $releaseStoreFile"
    else -> null
}

android {
    namespace = "app.notoryx.notoryx_new_jersey"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "app.notoryx.notoryx_new_jersey"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (hasReleaseKey) {
                storeFile = releaseStoreFile
                storePassword = keystoreProperties["storePassword"] as String?
                keyAlias = keystoreProperties["keyAlias"] as String?
                keyPassword = keystoreProperties["keyPassword"] as String?
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseKey) {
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

tasks.matching { it.name == "preReleaseBuild" }.configureEach {
    doFirst {
        if (releaseKeyProblem != null) {
            if (allowDebugSignedRelease) {
                logger.warn(
                    "WARNING: this release build is signed with the DEBUG key " +
                        "($releaseKeyProblem). Do not publish it.",
                )
            } else {
                throw GradleException(
                    "Release build stopped: $releaseKeyProblem.\n" +
                        "Add android/key.properties, or set " +
                        "NOTORYX_ALLOW_DEBUG_SIGNED_RELEASE=true for a debug-signed test APK.",
                )
            }
        }
    }
}
