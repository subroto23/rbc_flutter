import java.util.Properties

plugins {
id("com.android.application")
id("kotlin-android")
// The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
id("dev.flutter.flutter-gradle-plugin")
}

// Signing key for published builds. The build workflow writes this file from repository secrets.
// Without it (a build on a developer's computer) the local debug key is used, as before.
val keyFile = rootProject.file("key.properties")
val keyProps = Properties().apply { if (keyFile.exists()) keyFile.inputStream().use { load(it) } }

android {
namespace = "com.rbc15.rbc"
compileSdk = flutter.compileSdkVersion
ndkVersion = flutter.ndkVersion

compileOptions {
isCoreLibraryDesugaringEnabled = true
sourceCompatibility = JavaVersion.VERSION_17
targetCompatibility = JavaVersion.VERSION_17
}

kotlinOptions {
jvmTarget = JavaVersion.VERSION_17.toString()
}

defaultConfig {
// TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
applicationId = "com.rbc15.rbc"
// You can update the following values to match your application needs.
// For more information, see: https://flutter.dev/to/review-gradle-config.
minSdk = flutter.minSdkVersion
targetSdk = flutter.targetSdkVersion
versionCode = flutter.versionCode
versionName = flutter.versionName
}

// One build per processor type, both with the same version code:
// flutter build apk --target-platform android-arm64 -P rbcAbi=arm64-v8a -P disable-abi-filtering=true
(project.findProperty("rbcAbi") as String?)?.let { abi ->
defaultConfig.ndk.abiFilters.add(abi)
}

signingConfigs {
if (keyFile.exists()) {
create("release") {
storeFile = file(keyProps.getProperty("storeFile"))
storePassword = keyProps.getProperty("storePassword")
keyAlias = keyProps.getProperty("keyAlias")
keyPassword = keyProps.getProperty("keyPassword")
}
}
}

buildTypes {
getByName("release") {
isMinifyEnabled = true
proguardFiles(
getDefaultProguardFile("proguard-android-optimize.txt"),
"proguard-rules.pro"
)
signingConfig = signingConfigs.getByName(if (keyFile.exists()) "release" else "debug")
}
}
}

flutter {
source = "../.."
}


dependencies {
coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}