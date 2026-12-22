#!/usr/bin/env bash
# =============================================================================
#  Oubangui-SmartPro 7.1 : création complète du projet Android natif (Kotlin)
# -----------------------------------------------------------------------------
#  Ce script écrit, sans rien omettre, tous les fichiers du projet :
#    - configuration Gradle (AGP 8.13.2, Kotlin 2.2.21, KSP, Compose BOM 2025.12.00, Room 2.7.2),
#    - manifeste, ressources, icône adaptative reprise de icon.svg,
#    - code Kotlin (Jetpack Compose + Material 3) : domaine scientifique, base Room, réseau,
#      exports Darwin Core / CSV / GeoJSON / PDF / JSON, authentification PBKDF2, Bluetooth, QR Code,
#      assistant IA, interface « eau, océan, liquide et glace »,
#    - les 4 documents Markdown (assets/legal), le son d'accueil (res/raw/glass_canopy.mp3),
#    - le formulaire de commentaires (messagerie de l'appareil, adresse non affichée) et la connexion permanente,
#    - le workflow GitHub Actions (écrit seulement s'il n'existe pas déjà).
#
#  Utilisation (à la racine du dépôt GitHub, par ex. dans un Codespace) :
#      bash setup_oubangui_smartpro.sh            # écrit dans le dossier courant
#      bash setup_oubangui_smartpro.sh mon-dossier
#  Le script peut être relancé : il écrase les fichiers du projet qu'il gère.
#  Prérequis : bash, coreutils et base64 (GNU).
# =============================================================================
set -euo pipefail

ROOT="${1:-.}"
mkdir -p "$ROOT"
COUNT=0

note() { printf '  + %s\n' "$1"; COUNT=$((COUNT + 1)); }

mkdir -p "$ROOT/."
cat > "$ROOT/.gitignore" <<'__OUBANGUI_EOF_7F3A__'
# Gradle / Android
.gradle/
build/
app/build/
local.properties
*.iml
.idea/
captures/
.externalNativeBuild/
.cxx/
# Clés de signature : ne jamais les versionner
*.jks
*.keystore
__OUBANGUI_EOF_7F3A__
note ".gitignore"

mkdir -p "$ROOT/."
cat > "$ROOT/build.gradle.kts" <<'__OUBANGUI_EOF_7F3A__'
// Oubangui-SmartPro 7.1 : build racine. Versions vérifiées en décembre 2026 :
// AGP 8.13.x + Gradle 8.13 + Kotlin 2.2.21 + KSP 2.2.21-2.0.5 (pile stable, sans « Kotlin intégré » d'AGP 9).
plugins {
    id("com.android.application") version "8.13.2" apply false
    id("org.jetbrains.kotlin.android") version "2.2.21" apply false
    id("org.jetbrains.kotlin.plugin.compose") version "2.2.21" apply false
    id("com.google.devtools.ksp") version "2.2.21-2.0.5" apply false
}
__OUBANGUI_EOF_7F3A__
note "build.gradle.kts"

mkdir -p "$ROOT/."
cat > "$ROOT/gradle.properties" <<'__OUBANGUI_EOF_7F3A__'
org.gradle.jvmargs=-Xmx4g -XX:MaxMetaspaceSize=1g -Dfile.encoding=UTF-8
org.gradle.parallel=true
org.gradle.caching=true
android.useAndroidX=true
android.nonTransitiveRClass=true
kotlin.code.style=official
__OUBANGUI_EOF_7F3A__
note "gradle.properties"

mkdir -p "$ROOT/."
cat > "$ROOT/settings.gradle.kts" <<'__OUBANGUI_EOF_7F3A__'
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}
rootProject.name = "OubanguiSmartPro"
include(":app")
__OUBANGUI_EOF_7F3A__
note "settings.gradle.kts"

mkdir -p "$ROOT/app"
cat > "$ROOT/app/build.gradle.kts" <<'__OUBANGUI_EOF_7F3A__'
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("org.jetbrains.kotlin.plugin.compose")
    id("com.google.devtools.ksp")
}

// Réglages modifiables au build (équivalent du bloc JSON « app-config » du HTML) :
//   OUBANGUI_SERVICE_URL  : adresse HTTPS du serveur de l'institution (vide = mode autonome)
//   OUBANGUI_CROSSREF_MAILTO : e-mail de courtoisie pour l'API Crossref
//   OUBANGUI_DAILY_QUOTA  : quota quotidien d'analyses assistées (15 par défaut)
//   OUBANGUI_FEEDBACK_URL : relais HTTPS des messages d'assistance (facultatif, jamais affiché dans l'application)
val serviceUrl: String = System.getenv("OUBANGUI_SERVICE_URL") ?: ""
val crossrefMailto: String = System.getenv("OUBANGUI_CROSSREF_MAILTO") ?: ""
val feedbackUrl: String = (System.getenv("OUBANGUI_FEEDBACK_URL") ?: "").replace("\\", "").replace("\"", "").trim()
val dailyQuota: Int = (System.getenv("OUBANGUI_DAILY_QUOTA") ?: "15").toIntOrNull()?.takeIf { it > 0 } ?: 15

android {
    namespace = "cf.oubangui.smartpro"
    compileSdk = 36

    defaultConfig {
        applicationId = "cf.oubangui.smartpro"
        minSdk = 34
        targetSdk = 36
        versionCode = 71
        versionName = "7.1.0"
        buildConfigField("String", "SERVICE_URL", "\"$serviceUrl\"")
        buildConfigField("String", "CROSSREF_MAILTO", "\"$crossrefMailto\"")
        buildConfigField("String", "FEEDBACK_URL", "\"$feedbackUrl\"")
        buildConfigField("int", "DAILY_QUOTA", dailyQuota.toString())
    }

    // Signature : keystore fourni par les secrets GitHub si présent, sinon clé de débogage (APK installable).
    val keystorePath: String? = System.getenv("OUBANGUI_KEYSTORE_PATH")
    signingConfigs {
        if (keystorePath != null && file(keystorePath).exists()) {
            create("release") {
                storeFile = file(keystorePath)
                storePassword = System.getenv("OUBANGUI_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("OUBANGUI_KEY_ALIAS")
                keyPassword = System.getenv("OUBANGUI_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
        }
        debug {
            isMinifyEnabled = false
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    buildFeatures {
        compose = true
        buildConfig = true
    }

    packaging {
        resources {
            excludes += "/META-INF/{AL2.0,LGPL2.1}"
        }
    }

    lint {
        abortOnError = false
        checkReleaseBuilds = false
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_17)
    }
}

dependencies {
    val composeBom = platform("androidx.compose:compose-bom:2025.12.00")
    implementation(composeBom)
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.ui:ui-graphics")
    implementation("androidx.compose.foundation:foundation")
    implementation("androidx.compose.animation:animation")
    implementation("androidx.compose.material3:material3")

    implementation("androidx.core:core-ktx:1.17.0")
    implementation("androidx.activity:activity-compose:1.12.1")
    implementation("androidx.lifecycle:lifecycle-runtime-ktx:2.10.0")
    implementation("androidx.lifecycle:lifecycle-runtime-compose:2.10.0")
    implementation("androidx.lifecycle:lifecycle-viewmodel-compose:2.10.0")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.10.2")

    // Persistance locale
    implementation("androidx.room:room-runtime:2.7.2")
    implementation("androidx.room:room-ktx:2.7.2")
    ksp("androidx.room:room-compiler:2.7.2")

    // Scanner de QR Code (CameraX) et génération/décodage (ZXing core)
    implementation("androidx.camera:camera-core:1.5.2")
    implementation("androidx.camera:camera-camera2:1.5.2")
    implementation("androidx.camera:camera-lifecycle:1.5.2")
    implementation("androidx.camera:camera-view:1.5.2")
    implementation("com.google.zxing:core:3.5.3")
}
__OUBANGUI_EOF_7F3A__
note "app/build.gradle.kts"

mkdir -p "$ROOT/app"
cat > "$ROOT/app/proguard-rules.pro" <<'__OUBANGUI_EOF_7F3A__'
# Oubangui-SmartPro : règles R8 minimales. Room, Compose et CameraX fournissent leurs propres règles.
-keepattributes *Annotation*, Signature, InnerClasses, EnclosingMethod
-keep class cf.oubangui.smartpro.data.Report { *; }
-keep class cf.oubangui.smartpro.data.EnvSnapshot { *; }
-keep class cf.oubangui.smartpro.data.Taxonomy { *; }
-dontwarn javax.annotation.**
-dontwarn org.jetbrains.annotations.**
__OUBANGUI_EOF_7F3A__
note "app/proguard-rules.pro"

mkdir -p "$ROOT/app/src/main"
cat > "$ROOT/app/src/main/AndroidManifest.xml" <<'__OUBANGUI_EOF_7F3A__'
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">

    <uses-feature android:name="android.hardware.camera" android:required="false" />
    <uses-feature android:name="android.hardware.location.gps" android:required="false" />
    <uses-feature android:name="android.hardware.bluetooth_le" android:required="false" />
    <uses-feature android:name="android.hardware.microphone" android:required="false" />

    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
    <uses-permission android:name="android.permission.CAMERA" />
    <uses-permission android:name="android.permission.RECORD_AUDIO" />
    <uses-permission
        android:name="android.permission.BLUETOOTH_SCAN"
        android:usesPermissionFlags="neverForLocation" />
    <uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />

    <queries>
        <intent>
            <action android:name="android.speech.action.RECOGNIZE_SPEECH" />
        </intent>
        <intent>
            <action android:name="android.intent.action.TTS_SERVICE" />
        </intent>
    </queries>

    <application
        android:name=".OubanguiApp"
        android:allowBackup="false"
        android:dataExtractionRules="@xml/data_extraction_rules"
        android:enableOnBackInvokedCallback="true"
        android:icon="@mipmap/ic_launcher"
        android:roundIcon="@mipmap/ic_launcher_round"
        android:label="@string/app_name"
        android:networkSecurityConfig="@xml/network_security_config"
        android:supportsRtl="true"
        android:theme="@style/Theme.OubanguiSmartPro">

        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:configChanges="orientation|screenSize|screenLayout|smallestScreenSize|keyboardHidden|keyboard|navigation|uiMode|density|fontScale|locale|layoutDirection"
            android:windowSoftInputMode="adjustResize">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>

        <provider
            android:name="androidx.core.content.FileProvider"
            android:authorities="${applicationId}.fileprovider"
            android:exported="false"
            android:grantUriPermissions="true">
            <meta-data
                android:name="android.support.FILE_PROVIDER_PATHS"
                android:resource="@xml/file_paths" />
        </provider>
    </application>
</manifest>
__OUBANGUI_EOF_7F3A__
note "app/src/main/AndroidManifest.xml"

mkdir -p "$ROOT/app/src/main/res/drawable"
cat > "$ROOT/app/src/main/res/drawable/ic_launcher_background.xml" <<'__OUBANGUI_EOF_7F3A__'
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:aapt="http://schemas.android.com/aapt"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="512"
    android:viewportHeight="512">
    <path android:pathData="M0,0h512v512h-512z">
        <aapt:attr name="android:fillColor">
            <gradient
                android:startX="0"
                android:startY="0"
                android:endX="0"
                android:endY="512"
                android:type="linear">
                <item android:color="#0D5C8C" android:offset="0" />
                <item android:color="#083A63" android:offset="1" />
            </gradient>
        </aapt:attr>
    </path>
</vector>
__OUBANGUI_EOF_7F3A__
note "app/src/main/res/drawable/ic_launcher_background.xml"

mkdir -p "$ROOT/app/src/main/res/drawable"
cat > "$ROOT/app/src/main/res/drawable/ic_launcher_foreground.xml" <<'__OUBANGUI_EOF_7F3A__'
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="512"
    android:viewportHeight="512">
    <path android:fillColor="#FFFFFF" android:pathData="M256,98c-18.72,25.2 -33.12,42.48 -33.12,61.2a33.12,33.12 0,0 0,66.24 0c0,-18.72 -14.4,-36 -33.12,-61.2z" />
    <group>
        <clip-path android:pathData="M153,206h206a14,14 0 0 1 14,14v128a14,14 0 0 1 -14,14h-206a14,14 0 0 1 -14,-14v-128a14,14 0 0 1 14,-14z" />
        <path android:fillColor="#003082" android:pathData="M139,206h234v39h-234z" />
        <path android:fillColor="#FFFFFF" android:pathData="M139,245h234v39h-234z" />
        <path android:fillColor="#289728" android:pathData="M139,284h234v39h-234z" />
        <path android:fillColor="#FFCE00" android:pathData="M139,323h234v39h-234z" />
        <path android:fillColor="#D21034" android:pathData="M236.5,206h39v156h-39z" />
        <path android:fillColor="#FFCE00" android:pathData="M185.8,209.1 L189.7,220.2 L201.4,220.4 L192.0,227.5 L195.4,238.8 L185.8,232.1 L176.2,238.8 L179.6,227.5 L170.2,220.4 L181.9,220.2 z" />
    </group>
    <path android:strokeColor="#FFFFFF" android:strokeWidth="3" android:pathData="M153,206h206a14,14 0 0 1 14,14v128a14,14 0 0 1 -14,14h-206a14,14 0 0 1 -14,-14v-128a14,14 0 0 1 14,-14z" />
</vector>
__OUBANGUI_EOF_7F3A__
note "app/src/main/res/drawable/ic_launcher_foreground.xml"

mkdir -p "$ROOT/app/src/main/res/drawable"
cat > "$ROOT/app/src/main/res/drawable/ic_launcher_monochrome.xml" <<'__OUBANGUI_EOF_7F3A__'
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="512"
    android:viewportHeight="512">
    <path android:fillColor="#FFFFFF" android:pathData="M256,98c-18.72,25.2 -33.12,42.48 -33.12,61.2a33.12,33.12 0,0 0,66.24 0c0,-18.72 -14.4,-36 -33.12,-61.2z" />
    <path android:strokeColor="#FFFFFF" android:strokeWidth="7" android:pathData="M153,206h206a14,14 0 0 1 14,14v128a14,14 0 0 1 -14,14h-206a14,14 0 0 1 -14,-14v-128a14,14 0 0 1 14,-14z" />
    <path android:strokeColor="#FFFFFF" android:strokeWidth="5" android:pathData="M139,245h234M139,284h234M139,323h234M236.5,206v156M275.5,206v156" />
    <path android:fillColor="#FFFFFF" android:pathData="M185.8,209.1 L189.7,220.2 L201.4,220.4 L192.0,227.5 L195.4,238.8 L185.8,232.1 L176.2,238.8 L179.6,227.5 L170.2,220.4 L181.9,220.2 z" />
</vector>
__OUBANGUI_EOF_7F3A__
note "app/src/main/res/drawable/ic_launcher_monochrome.xml"

mkdir -p "$ROOT/app/src/main/res/drawable"
cat > "$ROOT/app/src/main/res/drawable/ic_splash_icon.xml" <<'__OUBANGUI_EOF_7F3A__'
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="512"
    android:viewportHeight="512">
    <path android:fillColor="#FFFFFF" android:pathData="M256,98c-18.72,25.2 -33.12,42.48 -33.12,61.2a33.12,33.12 0,0 0,66.24 0c0,-18.72 -14.4,-36 -33.12,-61.2z" />
    <group>
        <clip-path android:pathData="M153,206h206a14,14 0 0 1 14,14v128a14,14 0 0 1 -14,14h-206a14,14 0 0 1 -14,-14v-128a14,14 0 0 1 14,-14z" />
        <path android:fillColor="#003082" android:pathData="M139,206h234v39h-234z" />
        <path android:fillColor="#FFFFFF" android:pathData="M139,245h234v39h-234z" />
        <path android:fillColor="#289728" android:pathData="M139,284h234v39h-234z" />
        <path android:fillColor="#FFCE00" android:pathData="M139,323h234v39h-234z" />
        <path android:fillColor="#D21034" android:pathData="M236.5,206h39v156h-39z" />
        <path android:fillColor="#FFCE00" android:pathData="M185.8,209.1 L189.7,220.2 L201.4,220.4 L192.0,227.5 L195.4,238.8 L185.8,232.1 L176.2,238.8 L179.6,227.5 L170.2,220.4 L181.9,220.2 z" />
    </group>
    <path android:strokeColor="#FFFFFF" android:strokeWidth="3" android:pathData="M153,206h206a14,14 0 0 1 14,14v128a14,14 0 0 1 -14,14h-206a14,14 0 0 1 -14,-14v-128a14,14 0 0 1 14,-14z" />
</vector>
__OUBANGUI_EOF_7F3A__
note "app/src/main/res/drawable/ic_splash_icon.xml"

mkdir -p "$ROOT/app/src/main/res/mipmap-anydpi-v26"
cat > "$ROOT/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml" <<'__OUBANGUI_EOF_7F3A__'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_launcher_background" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
    <monochrome android:drawable="@drawable/ic_launcher_monochrome" />
</adaptive-icon>
__OUBANGUI_EOF_7F3A__
note "app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml"

mkdir -p "$ROOT/app/src/main/res/mipmap-anydpi-v26"
cat > "$ROOT/app/src/main/res/mipmap-anydpi-v26/ic_launcher_round.xml" <<'__OUBANGUI_EOF_7F3A__'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_launcher_background" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
    <monochrome android:drawable="@drawable/ic_launcher_monochrome" />
</adaptive-icon>
__OUBANGUI_EOF_7F3A__
note "app/src/main/res/mipmap-anydpi-v26/ic_launcher_round.xml"

mkdir -p "$ROOT/app/src/main/res/raw"
base64 -d > "$ROOT/app/src/main/res/raw/glass_canopy.mp3" <<'__OUBANGUI_B64_7F3A__'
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
KCzmVDdv7IWu6Fu///IiRwbCBf/+//uSZCIAAwJbW/nlFDBHJpt/PEacC9Vvb6egT5EuDq19hJ1g
RqFcjzodjiyIzIyvX///0UOBgZRYJkCK5AzS5CAADp3eEktBYCP3Xo0XMB2KYlgMqbqwK6qJXCqz
jcKKwRim/wrhQjq+VaaZmO6Usip////+3sYSGC0Dkb1f///ieoLqLFDNmYB0abjcYKADSFyoaQow
exMFobIvwJphMtOvmRGLoKdVDwO/yVaxo04QAmCIf8c3d76zFmupsvoPj0TR6rYv//JDODHp7dP5
Cua69pXb7rT///3dBQs5xmWPIYQUrciAAEiWdWkuoAAnmvfNXpQxicGRCSFaIHDAgIAogLDkWdqE
qJXWn3tUUFxAW0MlXXTSTGCQICjxIxDhhyfZ/1hk1////+9TBQRJGCyVggMst0mft+SwBXT+2dpT
C1idMi5BLiYHuJop3axOEzP3qPliybWN/J0hBRg8UhX3HfT0h5S9ex0mmSqMVm//1IziweHlV///
/3v7N////oytCBB4SxU4TqasfSG9rLZLaCAQwDTZcvmlivooYFAP8//7kmQ4AALVV1z56StQSKQL
zS8GKIv9ZXmnoLNRFatwdPMdkhGOwzuGJ0Y77uqzC0C9qmh1weDN5/hOWKbcl6Hg05mmaFwaLA7J
BVP/nBT/////pPXVhnIkXS2OWUlAgbjLoQNLiwLzRAPsr1MnzIUr9INpY8yyeNI6pujorgYegSB1
V1xIsfx0lkQZKfx9cQtOrolX1X/6TjCloc5h////v+rbM+///+kjIEBxgKVInAgEcGKdtfQL/u1l
toITLcW34/XetjVPolCaNCMfWC7yMymV6EPshgXd/f3fY91VUZ/2+/P///6f/////////9jDEZB0
pSZMTFyUvoVxEQp2eWF/wABTLrJnq4XM/1SfCiHqeR7yLp7Klrz0tF8uNYzH+swRqqKMd9WnQyzd
1ad6nd92fL/+MHBwRZEML1Rv////9f////889U+0D5ChoKJPJcPijk08zNEIPINBhk++VXgABzEs
6tDgBBCUh4+Wl1+EYlok4ZOHTSUezkNLb+uhP/+QGGVVKlUf////kI9tJP/////l////saJXD3X9
qwb/+5JkUoADK13c+eVdcECK6781ghpM+Xtv542xQQCqb3TUiGoroCA07RC1bUAgCVEC5UtAWgqc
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
qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq//uSZG8P
80IkUN88wAA5oXsc4YwBgAABpAAAACAAADSAAAAEqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq
qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq
qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq
qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq
qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq
qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq
qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq
qqqqqqqqqqqqqqqqqg==
__OUBANGUI_B64_7F3A__
note "app/src/main/res/raw/glass_canopy.mp3"

mkdir -p "$ROOT/app/src/main/res/values"
cat > "$ROOT/app/src/main/res/values/colors.xml" <<'__OUBANGUI_EOF_7F3A__'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="brand_blue">#0D5C8C</color>
    <color name="brand_blue_dark">#083A63</color>
</resources>
__OUBANGUI_EOF_7F3A__
note "app/src/main/res/values/colors.xml"

mkdir -p "$ROOT/app/src/main/res/values"
cat > "$ROOT/app/src/main/res/values/strings.xml" <<'__OUBANGUI_EOF_7F3A__'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="app_name">Oubangui-SmartPro</string>
</resources>
__OUBANGUI_EOF_7F3A__
note "app/src/main/res/values/strings.xml"

mkdir -p "$ROOT/app/src/main/res/values"
cat > "$ROOT/app/src/main/res/values/themes.xml" <<'__OUBANGUI_EOF_7F3A__'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="Theme.OubanguiSmartPro" parent="android:Theme.DeviceDefault.DayNight">
        <item name="android:windowActionBar">false</item>
        <item name="android:windowNoTitle">true</item>
        <item name="android:windowSplashScreenBackground">@color/brand_blue</item>
        <item name="android:windowSplashScreenAnimatedIcon">@drawable/ic_splash_icon</item>
        <item name="android:windowSplashScreenAnimationDuration">500</item>
        <item name="android:enforceNavigationBarContrast">false</item>
        <item name="android:enforceStatusBarContrast">false</item>
    </style>
</resources>
__OUBANGUI_EOF_7F3A__
note "app/src/main/res/values/themes.xml"

mkdir -p "$ROOT/app/src/main/res/xml"
cat > "$ROOT/app/src/main/res/xml/data_extraction_rules.xml" <<'__OUBANGUI_EOF_7F3A__'
<?xml version="1.0" encoding="utf-8"?>
<data-extraction-rules>
    <cloud-backup>
        <exclude domain="root" />
        <exclude domain="file" />
        <exclude domain="database" />
        <exclude domain="sharedpref" />
        <exclude domain="external" />
    </cloud-backup>
    <device-transfer>
        <exclude domain="root" />
        <exclude domain="file" />
        <exclude domain="database" />
        <exclude domain="sharedpref" />
        <exclude domain="external" />
    </device-transfer>
</data-extraction-rules>
__OUBANGUI_EOF_7F3A__
note "app/src/main/res/xml/data_extraction_rules.xml"

mkdir -p "$ROOT/app/src/main/res/xml"
cat > "$ROOT/app/src/main/res/xml/file_paths.xml" <<'__OUBANGUI_EOF_7F3A__'
<?xml version="1.0" encoding="utf-8"?>
<paths>
    <cache-path name="camera" path="camera/" />
</paths>
__OUBANGUI_EOF_7F3A__
note "app/src/main/res/xml/file_paths.xml"

mkdir -p "$ROOT/app/src/main/res/xml"
cat > "$ROOT/app/src/main/res/xml/network_security_config.xml" <<'__OUBANGUI_EOF_7F3A__'
<?xml version="1.0" encoding="utf-8"?>
<network-security-config>
    <base-config cleartextTrafficPermitted="false">
        <trust-anchors>
            <certificates src="system" />
        </trust-anchors>
    </base-config>
    <domain-config cleartextTrafficPermitted="true">
        <domain includeSubdomains="false">localhost</domain>
        <domain includeSubdomains="false">127.0.0.1</domain>
    </domain-config>
</network-security-config>
__OUBANGUI_EOF_7F3A__
note "app/src/main/res/xml/network_security_config.xml"

mkdir -p "$ROOT/app/src/main/assets/legal"
cat > "$ROOT/app/src/main/assets/legal/conditions_utilisation.md" <<'__OUBANGUI_EOF_7F3A__'
# Conditions Générales d'Utilisation (CGU) — Oubangui-SmartPro

**Dernière mise à jour :** Décembre 2026  
**Application :** Oubangui-SmartPro

---

## 1. Objet et acceptation des conditions
Les présentes Conditions Générales d'Utilisation (ci-après « CGU ») régissent l'accès et l'utilisation de l'application mobile **Oubangui-SmartPro**, dédiée à la collecte de données de terrain, au suivi hydrobiologique et écologique, au contrôle qualité et à l'exportation standardisée de données scientifiques.

En accédant à l'application et en l'utilisant, vous reconnaissez avoir pris connaissance des présentes CGU et les accepter sans réserve.

---

## 2. Description des fonctionnalités
**Oubangui-SmartPro** met à disposition des utilisateurs, chercheurs, étudiants, gestionnaires de ressources en eau et observateurs de terrain :
* Un module d'acquisition de paramètres physico-chimiques de l'eau et de données météorologiques/hydrologiques contextuelles ;
* Des outils de calcul scientifique (saturation en oxygène dissous, contrôle qualité inspiré de QARTOD, indices de biodiversité de Shannon, Piélou et Simpson) ;
* Des outils de recherche taxonomique et bibliographique connectés à des référentiels internationaux (WoRMS, GBIF, UICN, Crossref) ;
* Des fonctions d'exportation et d'interopérabilité aux formats scientifiques internationaux (**Darwin Core Archive**, **EML**, **GeoJSON**, **JSON**, **PDF**).

---

## 3. Engagements et responsabilités de l'utilisateur
En utilisant **Oubangui-SmartPro**, vous vous engagez à :
1. **Exactitude et intégrité scientifique :** Saisir des observations sincères, rigoureuses et conformes aux protocoles de terrain applicables, et ne pas falsifier délibérément des données environnementales ou taxonomiques.
2. **Respect de la réglementation environnementale :** Respecter les lois nationales et internationales relatives à la protection de la faune, de la flore, des aires protégées et aux autorisations de prélèvement ou d'échantillonnage sur le terrain.
3. **Sécurité physique sur le terrain :** Ne jamais mettre votre sécurité ou celle d'autrui en danger lors de la prise de mesures (crues, courants forts, berges instables, conditions météorologiques extrêmes). L'utilisation de l'application ne dispense jamais des équipements de protection individuelle et des règles de prudence sur le terrain.
4. **Usage licite :** Ne pas tenter de compromettre la sécurité de l'application, de détourner les API externes intégrées ou d'utiliser l'outil à des fins illicites.

---

## 4. Propriété intellectuelle et licences des données
* **Code et interface de l'application :** L'architecture logicielle, les textes, éléments graphiques et marques associés à **Oubangui-SmartPro** sont protégés par les règles applicables en matière de propriété intellectuelle.
* **Données collectées par l'utilisateur :** Vous conservez la responsabilité scientifique et éditoriale des observations que vous produisez. Lorsque vous exportez un jeu de données (notamment au format Darwin Core Archive / EML), vous êtes responsable du choix de la licence de diffusion (**CC0**, **CC-BY** ou **CC-BY-NC**) et du respect des droits des co-auteurs ou institutions partenaires.

---

## 5. Disponibilité et évolution du service
**Oubangui-SmartPro** est conçu pour fonctionner en mode autonome sur le terrain. Toutefois, certaines fonctionnalités (météo, modèles hydrologiques, interrogation des bases taxonomiques ou bibliographiques) dépendent de la disponibilité des réseaux et de services tiers externes sur lesquels l'éditeur n'exerce aucun contrôle. L'application peut faire l'objet de mises à jour techniques et scientifiques sans préavis afin d'en améliorer la fiabilité.

---

## 6. Limitation de responsabilité
L'application est fournie « en l'état » en tant qu'outil d'aide à la collecte et à l'analyse scientifique. L'éditeur ne saurait être tenu responsable :
* D'une mauvaise calibration des instruments de mesure externes utilisés par l'opérateur ;
* D'une interprétation erronée des résultats, indices ou alertes automatiques ;
* De toute perte de données résultant d'une défaillance matérielle de l'appareil mobile, d'une suppression volontaire ou d'une absence de sauvegarde externe par l'utilisateur.
__OUBANGUI_EOF_7F3A__
note "app/src/main/assets/legal/conditions_utilisation.md"

mkdir -p "$ROOT/app/src/main/assets/legal"
cat > "$ROOT/app/src/main/assets/legal/ecran_bienvenue_integration.md" <<'__OUBANGUI_EOF_7F3A__'
# Spécifications de l'Écran de Bienvenue (Onboarding) — Oubangui-SmartPro

Ce document définit le contenu exact et le comportement attendu dès la première ouverture de l'application **Oubangui-SmartPro** sous Android (Kotlin / Jetpack Compose) afin d'informer l'utilisateur et de lui donner un accès direct aux documents juridiques et scientifiques.

---

## 1. Structure visuelle et contenu de l'écran de bienvenue

### En-tête
* **Logo / Drapeau / Identité visuelle :** Oubangui-SmartPro
* **Titre principal :**  
  > **Bonjour et bienvenue sur Oubangui-SmartPro**

### Présentation courte de l'application (Corps du message)
> **Votre compagnon scientifique de terrain pour l'hydrobiologie, la biodiversité aquatique et le suivi environnemental.**
>
> Oubangui-SmartPro vous permet de :
> * **Collecter et qualifier vos relevés sur le terrain** (paramètres physico-chimiques de l'eau, météo, débit hydrologique et contrôle qualité QARTOD) même sans connexion Internet ;
> * **Identifier et documenter les espèces** grâce aux référentiels scientifiques internationaux (WoRMS, GBIF, UICN, Crossref) et aux indices écologiques ;
> * **Exporter vos données aux standards internationaux** (Darwin Core Archive, GeoJSON, JSON, PDF) en gardant le contrôle total sur vos données et vos licences de partage.

### Encadré d'information rapide sur vos données
> **Vos données restent sous votre contrôle :** Vos relevés sont enregistrés localement et de manière sécurisée sur votre appareil. Aucune donnée personnelle n'est vendue ou partagée sans votre action explicite.

---

## 2. Liens interactifs en bas d'écran (Accès aux documents)
En bas de l'écran de bienvenue (et accessibles à tout moment depuis le menu **Paramètres > Informations légales et scientifiques**), afficher trois boutons ou liens cliquables ouvrant chacun une vue de lecture dédiée (BottomSheet ou écran plein écran avec défilement) chargée à partir des fichiers Markdown intégrés aux assets (`assets/legal/`) :

1. **Politique de confidentialité** (`politique_confidentialite.md`) — *Comment vos données et votre localisation sont protégées et traitées.*
2. **Conditions d'utilisation** (`conditions_utilisation.md`) — *Règles d'usage, responsabilités sur le terrain et licences scientifiques.*
3. **Sécurité et guide scientifique** (`informations_securite_scientifique.md`) — *Limites des modèles, sécurité des données et conseils d'utilisation.*

### Action principale en bas de l'écran
* Case à cocher ou mention de confirmation : *« J'ai pris connaissance des informations d'utilisation et de confidentialité. »*
* Bouton principal d'action : **« Commencer sur le terrain »** (enregistre la validation de l'accueil dans les préférences locales pour ne pas bloquer les ouvertures suivantes, tout en laissant les 3 documents consultables à tout moment dans les Paramètres).
__OUBANGUI_EOF_7F3A__
note "app/src/main/assets/legal/ecran_bienvenue_integration.md"

mkdir -p "$ROOT/app/src/main/assets/legal"
cat > "$ROOT/app/src/main/assets/legal/informations_securite_scientifique.md" <<'__OUBANGUI_EOF_7F3A__'
# Informations de Sécurité, Limites Scientifiques et Guide d'Utilisation — Oubangui-SmartPro

**Dernière mise à jour :** Décembre 2026  
**Application :** Oubangui-SmartPro

---

## 1. Avertissement scientifique et méthodologique

### 1.1. Outil d'aide à l'acquisition et à l'analyse
**Oubangui-SmartPro** intègre des modèles, formules et référentiels reconnus internationalement :
* Calcul de la concentration de saturation en oxygène dissous selon **Benson & Krause (1980, 1984 / USGS)** ;
* Drapeaux de contrôle qualité inspirés du standard **QARTOD** (`1` Bon, `3` Suspect, `4` Échoué, `9` Manquant) ;
* Indices écologiques classiques (Richesse spécifique $S$, Abondance $N$, Shannon $H'$, Piélou $J$, Simpson $1 - D$) ;
* Interrogation des bases **WoRMS**, **GBIF**, **UICN** et **Crossref**.

### 1.2. Limites d'interprétation
* **Données de modèles vs mesures *in situ* :** Les valeurs issues de modèles globaux (débit hydrologique GloFAS, prévisions météorologiques) sont des données contextuelles indicatives et ne remplacent pas les mesures directes effectuées sur site avec des instruments étalonnés.
* **Validation taxonomique :** Les suggestions ou correspondances issues de bases de données externes ou d'outils d'assistance constituent une aide à l'identification et doivent être confirmées par un taxonomiste qualifié avant toute publication officielle ou décision réglementaire.
* **Seuils écologiques :** Les alertes automatiques (telles que l'hypoxie sous $2\text{ mg/L}$) sont des repères généraux qui doivent toujours être interprétés en fonction du contexte hydrologique, thermique et biologique local.

---

## 2. Bonnes pratiques de sécurité des données (Cybersécurité)
Pour garantir l'intégrité et la confidentialité de vos campagnes de terrain :
1. **Authentification locale :** Protégez votre session avec un mot de passe robuste (au moins 8 caractères variés, évitant les mots de passe courants). L'application verrouille automatiquement la session après une période d'inactivité afin d'empêcher tout accès non autorisé sur le terrain.
2. **Sauvegardes régulières :** Effectuez régulièrement des exports de sauvegarde (**JSON**, **GeoJSON** ou **Darwin Core Archive `.zip`**) vers un support externe sécurisé ou un espace institutionnel, en particulier avant toute mise à jour de l'application ou réinitialisation de l'appareil.
3. **Vérification des connexions :** Si vous connectez l'application à un serveur institutionnel personnalisé dans les paramètres, assurez-vous d'utiliser exclusivement une adresse chiffrée en **HTTPS**.
4. **Permissions Android :** Accordez uniquement les autorisations nécessaires au fonctionnement sur le terrain (Localisation GPS précise pour les relevés, Appareil photo / Stockage pour la documentation des spécimens et l'export de fichiers).

---

## 3. Sécurité physique et environnementale sur le terrain
Lors de l'utilisation d'**Oubangui-SmartPro** en milieu aquatique ou riverain (fleuve Oubangui, affluents, zones humides, lacs) :
* Évaluez toujours la stabilité des berges, la vitesse du courant et le niveau des eaux avant de procéder à un prélèvement ;
* Protégez votre appareil mobile contre l'humidité, l'immersion, la chaleur excessive et les chocs ;
* Préparez vos fiches ou relevés hors ligne avant le départ en zone sans couverture réseau ;
* Respectez strictement la faune sauvage et les écosystèmes lors des observations.
__OUBANGUI_EOF_7F3A__
note "app/src/main/assets/legal/informations_securite_scientifique.md"

mkdir -p "$ROOT/app/src/main/assets/legal"
cat > "$ROOT/app/src/main/assets/legal/politique_confidentialite.md" <<'__OUBANGUI_EOF_7F3A__'
# Politique de Confidentialité — Oubangui-SmartPro

**Dernière mise à jour :** Décembre 2026  
**Application :** Oubangui-SmartPro (Version Android / Terrain Scientifique)

---

## 1. Préambule et engagement
La protection de votre vie privée et l'intégrité des données scientifiques collectées sur le terrain sont au cœur de la conception d'**Oubangui-SmartPro**. La présente Politique de Confidentialité explique quelles données sont collectées, comment elles sont traitées, stockées et partagées, ainsi que vos droits en tant qu'utilisateur, chercheur, observateur ou institution.

L'application fonctionne selon le principe de **minimisation des données** et privilégie le **stockage local prioritaire (mode autonome / hors ligne)**.

---

## 2. Données collectées et finalités du traitement

### 2.1. Données d'identification et de profil scientifique (facultatives)
Afin d'assurer la traçabilité scientifique des relevés (notamment lors de l'export au format international *Darwin Core Archive* / EML), vous pouvez renseigner volontairement :
* Votre nom, prénom ou identifiant d'observateur (`recordedBy`) ;
* Votre identifiant chercheur **ORCID** (`recordedByID`) ;
* Votre affiliation institutionnelle ou laboratoire ;
* Votre adresse e-mail (uniquement si vous activez une synchronisation avec un serveur institutionnel dédié).

### 2.2. Données de géolocalisation (GPS)
* **Finalité :** Associer des coordonnées géographiques précises (latitude, longitude, altitude, précision horizontale) à chaque relevé hydrobiologique ou observation taxonomique sur le bassin de l'Oubangui et les milieux aquatiques étudiés.
* **Fonctionnement :** La géolocalisation est activée uniquement lorsque vous utilisez les fonctions de terrain ou de saisie de relevés. Aucun suivi de position en arrière-plan n'est effectué à des fins publicitaires ou commerciales.

### 2.3. Données scientifiques, physico-chimiques et médias
* Mesures environnementales saisies (température de l'eau, pH, oxygène dissous, conductivité, TDS, transparence Secchi, salinité, profondeur, indices de qualité QARTOD) ;
* Observations taxonomiques, abondances, notes de terrain et photographies prises ou importées pour documenter un spécimen ou un site ;
* Métadonnées de session et journaux techniques locaux (horodatage, identifiants uniques `occurrenceID`, paramètres de licence choisis).

### 2.4. Données issues de services scientifiques tiers (requêtes réseau)
Lorsque vous disposez d'une connexion Internet et déclenchez une vérification ou un enrichissement de données, l'application interroge des bases publiques reconnues (telles que **WoRMS**, **GBIF**, **UICN**, **Crossref**, ou **Open-Meteo / GloFAS**) en transmettant uniquement les paramètres nécessaires à la requête (nom de taxon, DOI, ou coordonnées du site).

---

## 3. Stockage, sécurité et conservation des données
* **Stockage local sécurisé :** Vos relevés, paramètres et identifiants locaux sont conservés directement dans la mémoire sécurisée de votre appareil Android.
* **Protection des accès :** L'authentification locale repose sur des mécanismes cryptographiques robustes (dérivation de mot de passe PBKDF2-SHA256 avec sel aléatoire et verrouillage automatique de session en cas d'inactivité).
* **Durée de conservation :** Vous gardez le contrôle total sur la durée de conservation de vos données locales. Vous pouvez exporter, modifier ou supprimer vos relevés à tout moment depuis l'application.

---

## 4. Partage des données et licences ouvertes
**Oubangui-SmartPro ne vend, ne loue et ne monétise jamais vos données personnelles ou scientifiques.**

Le partage de vos jeux de données n'intervient que sur votre action explicite :
* Lors de l'exportation manuelle de fichiers (**Darwin Core Archive `.zip`**, **GeoJSON**, **JSON**, **PDF**) ;
* Selon la licence scientifique que vous sélectionnez expressément avant export (**CC0**, **CC-BY**, ou **CC-BY-NC**) ;
* Lors d'une synchronisation volontaire vers un serveur institutionnel configuré par vos soins dans les paramètres.

---

## 5. Vos droits
Conformément aux principes internationaux de protection des données personnelles, vous disposez des droits suivants :
* **Droit d'accès et de portabilité :** Vous pouvez consulter et exporter l'intégralité de vos données dans des formats standards ouverts (CSV, JSON, GeoJSON, DwC-A).
* **Droit de rectification :** Vous pouvez modifier votre profil, votre identifiant ORCID et vos relevés à tout moment.
* **Droit à l'effacement :** Vous pouvez supprimer individuellement des relevés ou réinitialiser l'ensemble des données locales stockées sur votre appareil.

---

## 6. Contact
Pour toute question relative à la confidentialité, au traitement des données scientifiques ou à la gestion de vos informations dans **Oubangui-SmartPro**, veuillez contacter l'équipe de coordination scientifique et technique du projet via le dépôt officiel ou l'administrateur de votre instance institutionnelle.
__OUBANGUI_EOF_7F3A__
note "app/src/main/assets/legal/politique_confidentialite.md"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/MainActivity.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro

import android.os.Bundle
import android.os.SystemClock
import android.view.WindowManager
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.contract.ActivityResultContracts
import androidx.activity.viewModels
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.setValue
import androidx.compose.runtime.collectAsState
import cf.oubangui.smartpro.device.Perms
import cf.oubangui.smartpro.device.WelcomeSound
import cf.oubangui.smartpro.ui.AppRoot
import cf.oubangui.smartpro.ui.PermissionBridge
import cf.oubangui.smartpro.vm.AppViewModel

class MainActivity : ComponentActivity() {
    private val vm: AppViewModel by viewModels()
    private lateinit var welcome: WelcomeSound
    private var pendingCallback: ((Map<String, Boolean>) -> Unit)? = null
    private var stoppedAt = 0L
    private val permissionVersion = mutableIntStateOf(0)

    private val permissionLauncher = registerForActivityResult(ActivityResultContracts.RequestMultiplePermissions()) { result ->
        permissionVersion.intValue = permissionVersion.intValue + 1
        val cb = pendingCallback
        pendingCallback = null
        cb?.invoke(result)
    }

    private val prefs get() = (application as OubanguiApp).prefs

    /** Demande des autorisations ; marque comme « déjà demandées » pour distinguer un refus définitif. */
    private fun requestWithCallback(permissions: List<String>, onDone: (Map<String, Boolean>) -> Unit) {
        val missing = permissions.filter { !Perms.granted(this, it) }.distinct()
        if (missing.isEmpty()) {
            onDone(permissions.associateWith { true })
            return
        }
        prefs.permissionsAsked = prefs.permissionsAsked + missing
        pendingCallback = onDone
        permissionLauncher.launch(missing.toTypedArray())
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        // Captures d'écran et enregistrement d'écran toujours autorisés : aucun FLAG_SECURE n'est posé.
        window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        welcome = WelcomeSound(this)
        // Jingle d'ouverture : à chaque lancement (y compris le tout premier), sans aucun clic, sauf s'il est désactivé.
        if (savedInstanceState == null && prefs.welcomeSound) welcome.play()
        val bridge = PermissionBridge(this, permissionVersion) { perms, cb -> requestWithCallback(perms, cb) }
        setContent {
            AppRoot(vm, bridge)
        }
    }

    override fun onStart() {
        super.onStart()
        // Retour au premier plan après une longue absence : considéré comme une nouvelle ouverture.
        if (stoppedAt != 0L && SystemClock.elapsedRealtime() - stoppedAt > 10 * 60 * 1000L && prefs.welcomeSound) welcome.play()
        permissionVersion.intValue = permissionVersion.intValue + 1
        vm.touchSession()
    }

    override fun onStop() {
        stoppedAt = SystemClock.elapsedRealtime()
        welcome.release()
        super.onStop()
    }

    override fun onDestroy() {
        welcome.release()
        super.onDestroy()
    }

    override fun onUserInteraction() {
        super.onUserInteraction()
        vm.touchSession()
    }
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/MainActivity.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/OubanguiApp.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro

import android.app.Application
import cf.oubangui.smartpro.data.AppDatabase
import cf.oubangui.smartpro.data.AppPrefs
import cf.oubangui.smartpro.data.PhotoStore

/** Conteneur des singletons : préférences, base Room et photographies. */
class OubanguiApp : Application() {
    lateinit var prefs: AppPrefs
        private set
    lateinit var db: AppDatabase
        private set
    lateinit var photos: PhotoStore
        private set

    override fun onCreate() {
        super.onCreate()
        prefs = AppPrefs(this)
        db = AppDatabase.build(this)
        photos = PhotoStore(this)
    }
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/OubanguiApp.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/core"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/core/Util.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.core

import java.security.SecureRandom
import java.text.Normalizer
import java.text.NumberFormat
import java.time.Instant
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.OffsetDateTime
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.time.format.FormatStyle
import java.util.Locale
import java.util.UUID
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sqrt

/** Utilitaires transverses : identifiants, formats français, dates, géodésie. */
val FR: Locale = Locale.FRANCE

private const val BASE36 = "0123456789abcdefghijklmnopqrstuvwxyz"
private val secureRandom = SecureRandom()

fun uid(): String {
    val rnd = buildString { repeat(6) { append(BASE36[secureRandom.nextInt(BASE36.length)]) } }
    return "r_" + java.lang.Long.toString(System.currentTimeMillis(), 36) + "_" + rnd
}

fun uuid(): String = UUID.randomUUID().toString()

fun todayKey(): String = LocalDate.now().toString()

fun nowIso(): String = Instant.now().toString()

fun isNum(v: Double?): Boolean = v != null && v.isFinite()

/** Retire les accents et met en minuscules (recherche tolérante). */
fun fold(v: String?): String =
    Normalizer.normalize(v ?: "", Normalizer.Form.NFD).replace(Regex("\\p{M}+"), "").lowercase()

/** Formatage numérique français (virgule décimale), « — » si la valeur est absente. */
fun fmt(v: Double?, digits: Int = 1): String {
    if (v == null || !v.isFinite()) return "—"
    val nf = NumberFormat.getNumberInstance(FR)
    nf.maximumFractionDigits = digits
    nf.minimumFractionDigits = 0
    return nf.format(v)
}

/** Nombre au format « JavaScript » : 45.0 devient « 45 », -2.5 reste « -2.5 ». */
fun jsNum(d: Double): String = if (d % 1.0 == 0.0 && kotlin.math.abs(d) < 1e15) d.toLong().toString() else d.toString()

fun parseInstant(s: String?): Instant? {
    if (s.isNullOrBlank()) return null
    val t = s.trim()
    return try { Instant.parse(t) } catch (e1: Exception) {
        try { OffsetDateTime.parse(t).toInstant() } catch (e2: Exception) {
            try { LocalDateTime.parse(t).atZone(ZoneId.systemDefault()).toInstant() } catch (e3: Exception) {
                try { LocalDate.parse(t.take(10)).atStartOfDay(ZoneId.systemDefault()).toInstant() } catch (e4: Exception) { null }
            }
        }
    }
}

fun fmtDate(iso: String?, withTime: Boolean = true): String {
    val inst = parseInstant(iso) ?: return "Date inconnue"
    val zoned = inst.atZone(ZoneId.systemDefault())
    val f = if (withTime) DateTimeFormatter.ofLocalizedDateTime(FormatStyle.MEDIUM, FormatStyle.SHORT)
    else DateTimeFormatter.ofLocalizedDate(FormatStyle.MEDIUM)
    return f.withLocale(FR).format(zoned)
}

fun fmtDateMillis(ms: Long, withTime: Boolean = true): String = fmtDate(Instant.ofEpochMilli(ms).toString(), withTime)

/** Date du jour, en toutes lettres (ex. « vendredi 11 décembre »). */
fun heroDate(): String =
    DateTimeFormatter.ofPattern("EEEE d MMMM", FR).format(LocalDate.now())

fun greeting(): String {
    val h = LocalDateTime.now().hour
    return if (h in 5..17) "Bonjour" else "Bonsoir"
}

fun haversineKm(lat1: Double, lon1: Double, lat2: Double, lon2: Double): Double {
    val r = 6371.0
    val dLat = Math.toRadians(lat2 - lat1)
    val dLon = Math.toRadians(lon2 - lon1)
    val a = sin(dLat / 2).pow(2) + cos(Math.toRadians(lat1)) * cos(Math.toRadians(lat2)) * sin(dLon / 2).pow(2)
    return r * 2 * atan2(sqrt(a), sqrt(1 - a))
}

fun fix(v: Double, digits: Int): String = String.format(Locale.US, "%.${digits}f", v)

fun stripTags(s: String): String = s.replace(Regex("<[^>]+>"), "")

/** Lit un nombre saisi (virgule ou point) ; null si vide ou invalide. */
fun parseInput(raw: String?): Double? {
    val t = raw?.trim()?.replace(',', '.') ?: return null
    if (t.isEmpty()) return null
    val d = t.toDoubleOrNull() ?: return null
    return if (d.isFinite()) d else null
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/core/Util.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/data"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/data/AppPrefs.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.data

import android.content.Context
import android.content.SharedPreferences
import cf.oubangui.smartpro.BuildConfig
import cf.oubangui.smartpro.core.isNum
import cf.oubangui.smartpro.core.todayKey
import org.json.JSONArray
import org.json.JSONObject

data class Profile(
    val name: String = "",
    val orcid: String = "",
    val institution: String = "",
    val license: String = "CC-BY",
    val units: String = "metric"
)

data class Session(val email: String, val start: Long, val last: Long)

data class AuthGuard(val count: Int = 0, val level: Int = 0, val until: Long = 0L)

data class Quota(val date: String, val count: Int)

data class ChatMsg(val owner: String, val role: String, val text: String, val t: Long)

data class FeedbackMsg(val date: String, val text: String, val from: String)

/** Réglages avancés : équivalent du bloc JSON « app-config » du HTML, plus les identifiants BLE du fabricant. */
data class AppConfig(
    val serviceUrl: String,
    val crossrefMailto: String,
    val dailyQuota: Int,
    val bleServiceUuid: String,
    val blePhUuid: String,
    val bleSalinityUuid: String
) {
    val serviceEnabled: Boolean
        get() = Regex("^https://\\S+$|^http://(localhost|127\\.0\\.0\\.1)(:\\d+)?(/\\S*)?$").matches(serviceUrl.trim())
}

data class EnvData(
    val lat: Double,
    val lon: Double,
    val label: String,
    val fetched: Long,
    val series: List<Pair<String, Double>> = emptyList(),
    val today: String = "",
    val airTemp: Double? = null,
    val humidity: Double? = null,
    val precipitation: Double? = null,
    val pressure: Double? = null,
    val wind: Double? = null,
    val elevation: Double? = null,
    val discharge: Double? = null,
    val seaTemp: Double? = null
) {
    fun snapshot() = EnvSnapshot(airTemp, humidity, pressure, precipitation, wind, discharge, elevation)

    fun toJson(): JSONObject {
        val o = JSONObject()
        o.put("lat", lat); o.put("lon", lon); o.put("label", label); o.put("fetched", fetched); o.put("today", today)
        val s = JSONArray()
        series.forEach { s.put(JSONArray().put(it.first).put(it.second)) }
        o.put("series", s)
        airTemp?.let { o.put("airTemp", it) }
        humidity?.let { o.put("humidity", it) }
        precipitation?.let { o.put("precipitation", it) }
        pressure?.let { o.put("pressure", it) }
        wind?.let { o.put("wind", it) }
        elevation?.let { o.put("elevation", it) }
        discharge?.let { o.put("discharge", it) }
        seaTemp?.let { o.put("seaTemp", it) }
        return o
    }

    companion object {
        private fun JSONObject.d(k: String): Double? = if (has(k) && !isNull(k)) optDouble(k).takeIf { isNum(it) } else null

        fun fromJson(o: JSONObject): EnvData {
            val arr = o.optJSONArray("series") ?: JSONArray()
            val series = (0 until arr.length()).mapNotNull { i ->
                val p = arr.optJSONArray(i) ?: return@mapNotNull null
                val v = p.optDouble(1)
                if (v.isNaN()) null else p.optString(0) to v
            }
            return EnvData(
                o.optDouble("lat"), o.optDouble("lon"), o.optString("label"), o.optLong("fetched"), series, o.optString("today"),
                o.d("airTemp"), o.d("humidity"), o.d("precipitation"), o.d("pressure"), o.d("wind"), o.d("elevation"), o.d("discharge"), o.d("seaTemp")
            )
        }
    }
}

/** Chiffrement du jeton de session : clé AES-256 non exportable, conservée dans l'Android Keystore. */
private object TokenVault {
    private const val ALIAS = "oubangui_session_key"

    private fun key(): javax.crypto.SecretKey {
        val ks = java.security.KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (ks.getKey(ALIAS, null) as? javax.crypto.SecretKey)?.let { return it }
        val gen = javax.crypto.KeyGenerator.getInstance(android.security.keystore.KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        gen.init(
            android.security.keystore.KeyGenParameterSpec.Builder(
                ALIAS, android.security.keystore.KeyProperties.PURPOSE_ENCRYPT or android.security.keystore.KeyProperties.PURPOSE_DECRYPT
            ).setBlockModes(android.security.keystore.KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(android.security.keystore.KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256).build()
        )
        return gen.generateKey()
    }

    fun seal(plain: String): String = try {
        val c = javax.crypto.Cipher.getInstance("AES/GCM/NoPadding")
        c.init(javax.crypto.Cipher.ENCRYPT_MODE, key())
        android.util.Base64.encodeToString(c.iv + c.doFinal(plain.toByteArray(Charsets.UTF_8)), android.util.Base64.NO_WRAP)
    } catch (e: Exception) {
        ""
    }

    fun open(sealed: String): String {
        if (sealed.isEmpty()) return ""
        return try {
            val raw = android.util.Base64.decode(sealed, android.util.Base64.NO_WRAP)
            val c = javax.crypto.Cipher.getInstance("AES/GCM/NoPadding")
            c.init(javax.crypto.Cipher.DECRYPT_MODE, key(), javax.crypto.spec.GCMParameterSpec(128, raw.copyOfRange(0, 12)))
            String(c.doFinal(raw, 12, raw.size - 12), Charsets.UTF_8)
        } catch (e: Exception) {
            ""
        }
    }
}

/** Stockage local clé-valeur (équivalent de AppStorage / localStorage). */
class AppPrefs(context: Context) {
    private val sp: SharedPreferences = context.getSharedPreferences("oubangui_prefs", Context.MODE_PRIVATE)

    /** Jeton de session serveur : conservé chiffré (clé AES-GCM dans l'Android Keystore) pour rester connecté après la fermeture. */
    @Volatile
    private var tokenCache: String? = null

    var token: String
        get() = tokenCache ?: TokenVault.open(str("tok_enc", "")).also { tokenCache = it }
        set(v) {
            tokenCache = v
            if (v.isEmpty()) sp.edit().remove("tok_enc").apply() else sp.edit().putString("tok_enc", TokenVault.seal(v)).apply()
        }

    private fun str(key: String, def: String = ""): String = sp.getString(key, def) ?: def

    // -------- Affichage et accessibilité
    var theme: String
        get() = str("theme", "system")
        set(v) = sp.edit().putString("theme", v).apply()

    var fontScale: Float
        get() = sp.getFloat("font_scale", 1f)
        set(v) = sp.edit().putFloat("font_scale", v).apply()

    var voiceGuidance: Boolean
        get() = sp.getBoolean("voiceGuidance", false)
        set(v) = sp.edit().putBoolean("voiceGuidance", v).apply()

    // -------- Accueil, son d'ouverture et autorisations
    var onboardingDone: Boolean
        get() = sp.getBoolean("onboardingDone", false)
        set(v) = sp.edit().putBoolean("onboardingDone", v).apply()

    /** Son d'accueil à l'ouverture : activé par défaut. */
    var welcomeSound: Boolean
        get() = sp.getBoolean("welcomeSound", true)
        set(v) = sp.edit().putBoolean("welcomeSound", v).apply()

    /** Ancien réglage de blocage des captures : conservé pour la compatibilité des sauvegardes, sans effet (captures toujours autorisées). */
    var secureScreen: Boolean
        get() = sp.getBoolean("secureScreen", false)
        set(v) = sp.edit().putBoolean("secureScreen", v).apply()

    /** Autorisations déjà demandées au moins une fois (distingue « jamais demandée » de « refus définitif »). */
    var permissionsAsked: Set<String>
        get() = sp.getStringSet("permissionsAsked", emptySet()) ?: emptySet()
        set(v) = sp.edit().putStringSet("permissionsAsked", HashSet(v)).apply()

    // -------- Profil scientifique
    var profile: Profile
        get() = try {
            val o = JSONObject(str("researcherProfile", "{}"))
            Profile(o.optString("name"), o.optString("orcid"), o.optString("institution"), o.optString("license", "CC-BY").ifBlank { "CC-BY" }, o.optString("units", "metric").ifBlank { "metric" })
        } catch (e: Exception) { Profile() }
        set(v) = sp.edit().putString(
            "researcherProfile",
            JSONObject().put("name", v.name).put("orcid", v.orcid).put("institution", v.institution).put("license", v.license).put("units", v.units).toString()
        ).apply()

    // -------- Configuration avancée
    var config: AppConfig
        get() {
            val o = try { JSONObject(str("appConfig", "{}")) } catch (e: Exception) { JSONObject() }
            val quota = o.optInt("dailyQuota", BuildConfig.DAILY_QUOTA).takeIf { it > 0 } ?: BuildConfig.DAILY_QUOTA
            return AppConfig(
                o.optString("serviceUrl", BuildConfig.SERVICE_URL).trim(),
                o.optString("crossrefMailto", BuildConfig.CROSSREF_MAILTO).trim(),
                quota,
                o.optString("bleServiceUuid", "").trim(),
                o.optString("blePhUuid", "").trim(),
                o.optString("bleSalinityUuid", "").trim()
            )
        }
        set(v) = sp.edit().putString(
            "appConfig",
            JSONObject().put("serviceUrl", v.serviceUrl).put("crossrefMailto", v.crossrefMailto).put("dailyQuota", v.dailyQuota)
                .put("bleServiceUuid", v.bleServiceUuid).put("blePhUuid", v.blePhUuid).put("bleSalinityUuid", v.bleSalinityUuid).toString()
        ).apply()

    // -------- Comptes et session
    var accounts: JSONObject
        get() = try { JSONObject(str("localAccounts", "{}")) } catch (e: Exception) { JSONObject() }
        set(v) = sp.edit().putString("localAccounts", v.toString()).apply()

    var session: Session?
        get() = try {
            val o = JSONObject(str("session", "{}"))
            if (o.optString("email").isEmpty() || o.optLong("start") == 0L || o.optLong("last") == 0L) null
            else Session(o.getString("email"), o.getLong("start"), o.getLong("last"))
        } catch (e: Exception) { null }
        set(v) {
            if (v == null) sp.edit().remove("session").apply()
            else sp.edit().putString("session", JSONObject().put("email", v.email).put("start", v.start).put("last", v.last).toString()).apply()
        }

    var authGuard: AuthGuard
        get() = try {
            val o = JSONObject(str("authGuard", "{}"))
            AuthGuard(o.optInt("count"), o.optInt("level"), o.optLong("until"))
        } catch (e: Exception) { AuthGuard() }
        set(v) = sp.edit().putString("authGuard", JSONObject().put("count", v.count).put("level", v.level).put("until", v.until).toString()).apply()

    // -------- Quota quotidien d'analyses assistées
    var quota: Quota
        get() {
            val o = try { JSONObject(str("quota", "{}")) } catch (e: Exception) { JSONObject() }
            return if (o.optString("date") == todayKey()) Quota(o.optString("date"), o.optInt("count")) else Quota(todayKey(), 0)
        }
        set(v) = sp.edit().putString("quota", JSONObject().put("date", v.date).put("count", v.count).toString()).apply()

    // -------- Cache des conditions environnementales
    var envCache: EnvData?
        get() = try {
            val raw = str("envCache", "")
            if (raw.isEmpty()) null else EnvData.fromJson(JSONObject(raw))
        } catch (e: Exception) { null }
        set(v) {
            if (v == null) sp.edit().remove("envCache").apply() else sp.edit().putString("envCache", v.toJson().toString()).apply()
        }

    // -------- Historique de l'assistant
    var chatHistory: List<ChatMsg>
        get() = try {
            val a = JSONArray(str("chatHistory", "[]"))
            (0 until a.length()).mapNotNull { i ->
                val o = a.optJSONObject(i) ?: return@mapNotNull null
                val role = o.optString("role")
                if (role != "user" && role != "bot") null else ChatMsg(o.optString("owner"), role, o.optString("text"), o.optLong("t"))
            }
        } catch (e: Exception) { emptyList() }
        set(v) {
            val a = JSONArray()
            v.forEach { a.put(JSONObject().put("owner", it.owner).put("role", it.role).put("text", it.text).put("t", it.t)) }
            sp.edit().putString("chatHistory", a.toString()).apply()
        }

    // -------- File d'attente des messages
    var feedbackQueue: List<FeedbackMsg>
        get() = try {
            val a = JSONArray(str("feedback_queue", "[]"))
            (0 until a.length()).mapNotNull { i ->
                val o = a.optJSONObject(i) ?: return@mapNotNull null
                FeedbackMsg(o.optString("date"), o.optString("text"), o.optString("from"))
            }
        } catch (e: Exception) { emptyList() }
        set(v) {
            val a = JSONArray()
            v.forEach { a.put(JSONObject().put("date", it.date).put("text", it.text).put("from", it.from)) }
            sp.edit().putString("feedback_queue", a.toString()).apply()
        }
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/data/AppPrefs.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/data"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/data/PhotoStore.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.data

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.ImageDecoder
import android.net.Uri
import cf.oubangui.smartpro.core.uid
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.File
import java.io.FileOutputStream
import java.util.Base64
import kotlin.math.max
import kotlin.math.roundToInt
import kotlin.math.sqrt

sealed class PhotoResult {
    data class Ok(val name: String) : PhotoResult()
    data class Rejected(val reason: String) : PhotoResult()
}

object PhotoLimits {
    const val MAX_PHOTOS = 3
    const val MAX_PHOTO_MB = 5
    const val MAX_PHOTO_DIMENSION = 1280
    const val JPEG_QUALITY = 82
}

/** Les photographies sont conservées en JPEG réduit (1280 px au plus) dans le stockage interne de l'application. */
class PhotoStore(private val context: Context) {
    private val dir = File(context.filesDir, "photos").apply { mkdirs() }

    fun file(name: String): File = File(dir, File(name).name)

    fun delete(name: String) {
        file(name).delete()
    }

    fun deleteAll(names: List<String>) = names.forEach { delete(it) }

    /**
     * Importe une image (caméra ou galerie) : contrôle du type et du poids, réduction, filtre rapide qui écarte
     * les images minuscules, noires, blanches ou uniformes, puis enregistrement en JPEG.
     */
    suspend fun importUri(uri: Uri, enforceSize: Boolean): PhotoResult = withContext(Dispatchers.IO) {
        try {
            val type = context.contentResolver.getType(uri) ?: ""
            if (type.isNotEmpty() && !Regex("^image/(jpeg|png|webp|gif|bmp|heic|heif)$", RegexOption.IGNORE_CASE).matches(type)) {
                return@withContext PhotoResult.Rejected("Fichier ignoré : seules les images JPEG, PNG ou WebP sont acceptées.")
            }
            val size = context.contentResolver.openAssetFileDescriptor(uri, "r")?.use { it.length } ?: -1L
            if (enforceSize && size > PhotoLimits.MAX_PHOTO_MB * 1048576L) {
                return@withContext PhotoResult.Rejected("Image ignorée : plus de ${PhotoLimits.MAX_PHOTO_MB} Mo.")
            }
            val source = ImageDecoder.createSource(context.contentResolver, uri)
            val bitmap = ImageDecoder.decodeBitmap(source) { decoder, info, _ ->
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
                val w = info.size.width
                val h = info.size.height
                val longest = max(w, h)
                if (longest > PhotoLimits.MAX_PHOTO_DIMENSION) {
                    val f = PhotoLimits.MAX_PHOTO_DIMENSION.toFloat() / longest
                    decoder.setTargetSize(max(1, (w * f).roundToInt()), max(1, (h * f).roundToInt()))
                }
            }
            if (!looksUsable(bitmap)) {
                bitmap.recycle()
                return@withContext PhotoResult.Rejected("Image ignorée : trop sombre, trop claire ou uniforme.")
            }
            val name = "p_" + uid() + ".jpg"
            FileOutputStream(file(name)).use { bitmap.compress(Bitmap.CompressFormat.JPEG, PhotoLimits.JPEG_QUALITY, it) }
            bitmap.recycle()
            PhotoResult.Ok(name)
        } catch (e: Exception) {
            PhotoResult.Rejected("Une image n’a pas pu être lue.")
        }
    }

    /** Filtre rapide : image d'au moins 64 px, luminance moyenne entre 12 et 245, écart-type supérieur à 6. */
    private fun looksUsable(bitmap: Bitmap): Boolean {
        if (bitmap.width < 64 || bitmap.height < 64) return false
        return try {
            val small = Bitmap.createScaledBitmap(bitmap, 32, 32, true)
            val px = IntArray(32 * 32)
            small.getPixels(px, 0, 32, 0, 0, 32, 32)
            if (small !== bitmap) small.recycle()
            var sum = 0.0
            var sq = 0.0
            for (p in px) {
                val r = (p shr 16) and 255
                val g = (p shr 8) and 255
                val b = p and 255
                val l = 0.299 * r + 0.587 * g + 0.114 * b
                sum += l
                sq += l * l
            }
            val n = px.size.toDouble()
            val mean = sum / n
            val sd = sqrt(max(0.0, sq / n - mean * mean))
            mean > 12 && mean < 245 && sd > 6
        } catch (e: Exception) {
            true
        }
    }

    fun toDataUrl(name: String): String? {
        val f = file(name)
        if (!f.exists()) return null
        return "data:image/jpeg;base64," + Base64.getEncoder().encodeToString(f.readBytes())
    }

    fun toDataUrls(names: List<String>): List<String> = names.mapNotNull { toDataUrl(it) }

    /** Convertit une URL de données (sauvegarde JSON, HTML ou native) en fichier ; null si l'image est invalide. */
    suspend fun fromDataUrl(url: String): String? = withContext(Dispatchers.IO) {
        val m = Regex("^data:image/(jpeg|png|webp|gif);base64,([A-Za-z0-9+/=]+)$").matchEntire(url) ?: return@withContext null
        try {
            val bytes = Base64.getDecoder().decode(m.groupValues[2])
            val bmp = BitmapFactory.decodeByteArray(bytes, 0, bytes.size) ?: return@withContext null
            val name = "p_" + uid() + ".jpg"
            FileOutputStream(file(name)).use { bmp.compress(Bitmap.CompressFormat.JPEG, PhotoLimits.JPEG_QUALITY, it) }
            bmp.recycle()
            name
        } catch (e: Exception) {
            null
        }
    }

    /** Décode une miniature (échantillonnage) pour l'affichage ou le rapport PDF. */
    fun decode(name: String, maxSide: Int): Bitmap? {
        val f = file(name)
        if (!f.exists()) return null
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(f.absolutePath, bounds)
        var sample = 1
        while (max(bounds.outWidth, bounds.outHeight) / (sample * 2) >= maxSide) sample *= 2
        val opts = BitmapFactory.Options().apply { inSampleSize = sample }
        return BitmapFactory.decodeFile(f.absolutePath, opts)
    }
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/data/PhotoStore.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/data"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/data/Report.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.data

import android.content.Context
import androidx.room.Dao
import androidx.room.Database
import androidx.room.Embedded
import androidx.room.Entity
import androidx.room.Index
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.PrimaryKey
import androidx.room.Query
import androidx.room.Room
import androidx.room.RoomDatabase
import androidx.room.TypeConverter
import androidx.room.TypeConverters
import kotlinx.coroutines.flow.Flow
import org.json.JSONArray

/** Conditions du site mémorisées avec un relevé (météo et débit modélisé). */
data class EnvSnapshot(
    val airTemp: Double? = null,
    val humidity: Double? = null,
    val pressure: Double? = null,
    val precipitation: Double? = null,
    val wind: Double? = null,
    val discharge: Double? = null,
    val elevation: Double? = null
)

data class Taxonomy(
    val family: String? = null,
    val genus: String? = null,
    val species: String? = null
)

/**
 * Relevé de terrain : observation d'un spécimen, mesures physico-chimiques, conditions du site.
 * Les clés reprennent exactement celles de la version HTML 7.1 (sauvegardes JSON compatibles).
 */
@Entity(tableName = "reports", indices = [Index("date"), Index("owner")])
data class Report(
    @PrimaryKey val id: String,
    val occurrenceID: String,
    val date: String,
    val type: String = "analyse",
    val owner: String = "",
    val lat: Double? = null,
    val lon: Double? = null,
    val gpsAccuracy: Double? = null,
    val altitude: Double? = null,
    val locality: String = "",
    val habitat: String = "",
    val commonName: String = "",
    val individualCount: Int? = null,
    val notes: String = "",
    val photos: List<String> = emptyList(),
    @Embedded(prefix = "env_") val env: EnvSnapshot? = null,
    val temperature: Double? = null,
    val ph: Double? = null,
    val oxygen: Double? = null,
    val conductivity: Double? = null,
    val tds: Double? = null,
    val secchi: Double? = null,
    val salinity: Double? = null,
    val depth: Double? = null,
    val oxygenSat: Double? = null,
    val temperatureSource: String? = null,
    val scientificName: String = "",
    val authorship: String = "",
    val taxonRank: String = "",
    val kingdom: String = "",
    val aphiaID: Long? = null,
    val gbifKey: Long? = null,
    val iucn: String = "",
    @Embedded(prefix = "tax_") val taxonomy: Taxonomy? = null,
    val confidence: Double? = null,
    val identificationStatus: String = "pending",
    val identifiedBy: String = "",
    val identificationMethod: String = "",
    val scientificReport: String = "",
    val audioSummary: String = "",
    val reportText: String = "",
    val summary: String = "",
    val suggestion: String = "",
    val species: String = "",
    val synced: Boolean = false,
    val priority: Boolean = false,
    val identifyQueued: Boolean = false
)

class Converters {
    @TypeConverter
    fun fromList(list: List<String>?): String = JSONArray(list ?: emptyList<String>()).toString()

    @TypeConverter
    fun toList(raw: String?): List<String> = try {
        val a = JSONArray(raw ?: "[]")
        (0 until a.length()).map { a.getString(it) }
    } catch (e: Exception) {
        emptyList()
    }
}

@Dao
interface ReportDao {
    @Query("SELECT * FROM reports WHERE owner = :owner OR owner = '' ORDER BY date DESC")
    fun observe(owner: String): Flow<List<Report>>

    @Query("SELECT * FROM reports WHERE owner = :owner OR owner = '' ORDER BY date DESC")
    suspend fun all(owner: String): List<Report>

    @Query("SELECT * FROM reports WHERE id = :id AND (owner = :owner OR owner = '') LIMIT 1")
    suspend fun get(id: String, owner: String): Report?

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun put(report: Report)

    @Query("DELETE FROM reports WHERE id = :id")
    suspend fun delete(id: String)

    @Query("DELETE FROM reports WHERE owner = :owner OR owner = ''")
    suspend fun deleteAll(owner: String)

    /** Les relevés sans propriétaire (anciennes sauvegardes) reviennent au premier compte connecté. */
    @Query("UPDATE reports SET owner = :owner WHERE owner = ''")
    suspend fun claimLegacy(owner: String)

    @Query("SELECT COUNT(*) FROM reports WHERE owner = :owner OR owner = ''")
    suspend fun count(owner: String): Int
}

@Database(entities = [Report::class], version = 1, exportSchema = false)
@TypeConverters(Converters::class)
abstract class AppDatabase : RoomDatabase() {
    abstract fun reports(): ReportDao

    companion object {
        fun build(context: Context): AppDatabase =
            Room.databaseBuilder(context.applicationContext, AppDatabase::class.java, "oubangui_smartpro.db").build()
    }
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/data/Report.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/data"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/data/ReportExt.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.data

import cf.oubangui.smartpro.core.isNum
import cf.oubangui.smartpro.core.uid
import cf.oubangui.smartpro.core.uuid
import org.json.JSONArray
import org.json.JSONObject

fun Report.taxonName(): String {
    if (scientificName.isNotBlank()) return scientificName
    val t = taxonomy ?: return ""
    val genus = t.genus ?: ""
    if (genus.isBlank() || genus == "Indéterminé") return ""
    val sp = t.species ?: ""
    return genus + if (sp.isNotBlank() && sp != "Indéterminé") " $sp" else ""
}

fun Report.title(): String {
    if (type == "urgence") return "Alerte écologique"
    return commonName.ifBlank { taxonName().ifBlank { "Observation à identifier" } }
}

val Report.isUrgence: Boolean get() = type == "urgence"

fun Report.measure(key: String): Double? = when (key) {
    "temperature" -> temperature
    "ph" -> ph
    "oxygen" -> oxygen
    "conductivity" -> conductivity
    "tds" -> tds
    "secchi" -> secchi
    "salinity" -> salinity
    "depth" -> depth
    "oxygenSat" -> oxygenSat
    else -> null
}

fun Report.withMeasure(key: String, value: Double?): Report = when (key) {
    "temperature" -> copy(temperature = value)
    "ph" -> copy(ph = value)
    "oxygen" -> copy(oxygen = value)
    "conductivity" -> copy(conductivity = value)
    "tds" -> copy(tds = value)
    "secchi" -> copy(secchi = value)
    "salinity" -> copy(salinity = value)
    "depth" -> copy(depth = value)
    "oxygenSat" -> copy(oxygenSat = value)
    else -> this
}

/** Aucun fichier importé ni QR Code ne doit pouvoir injecter de contenu actif ou de valeurs aberrantes. */
fun Report.sanitized(): Report {
    fun cap(s: String) = if (s.length > 5000) s.substring(0, 5000) else s
    val validCoords = lat != null && lon != null && lat.isFinite() && lon.isFinite() && kotlin.math.abs(lat) <= 90 && kotlin.math.abs(lon) <= 180
    val status = if (identificationStatus in listOf("pending", "proposed", "verified")) identificationStatus
    else if (taxonName().isNotBlank()) "proposed" else "pending"
    return copy(
        id = if (Regex("^[\\w-]+$").matches(id)) id else uid(),
        occurrenceID = occurrenceID.ifBlank { uuid() },
        lat = if (validCoords) lat else null,
        lon = if (validCoords) lon else null,
        locality = cap(locality), habitat = cap(habitat), commonName = cap(commonName), notes = cap(notes),
        scientificName = cap(scientificName), authorship = cap(authorship), taxonRank = cap(taxonRank), kingdom = cap(kingdom),
        iucn = cap(iucn), identifiedBy = cap(identifiedBy), identificationMethod = cap(identificationMethod),
        scientificReport = cap(scientificReport), audioSummary = cap(audioSummary), reportText = cap(reportText),
        summary = cap(summary), suggestion = cap(suggestion), species = cap(species),
        identificationStatus = status
    )
}

private fun JSONObject.dbl(key: String): Double? {
    if (!has(key) || isNull(key)) return null
    val v = opt(key)
    val d = when (v) {
        is Number -> v.toDouble()
        is String -> v.trim().replace(',', '.').toDoubleOrNull()
        else -> null
    }
    return if (d != null && d.isFinite()) d else null
}

private fun JSONObject.str(key: String): String = if (has(key) && !isNull(key)) optString(key, "") else ""

/**
 * Sérialisation compatible avec la sauvegarde JSON de la version HTML : photographies en URL de données
 * (photoBase64 / photosBase64), clé « confidenceIndexPercentage ».
 */
fun Report.toJson(photoData: List<String>): JSONObject {
    val o = JSONObject()
    o.put("id", id)
    o.put("occurrenceID", occurrenceID)
    o.put("date", date)
    o.put("type", type)
    if (owner.isNotEmpty()) o.put("owner", owner)
    o.put("lat", lat ?: JSONObject.NULL)
    o.put("lon", lon ?: JSONObject.NULL)
    o.put("gpsAccuracy", gpsAccuracy ?: JSONObject.NULL)
    o.put("altitude", altitude ?: JSONObject.NULL)
    o.put("locality", locality)
    o.put("habitat", habitat)
    o.put("commonName", commonName)
    o.put("individualCount", individualCount ?: JSONObject.NULL)
    o.put("notes", notes)
    o.put("photoBase64", photoData.firstOrNull() ?: JSONObject.NULL)
    o.put("photosBase64", JSONArray(photoData))
    if (env != null) {
        val e = JSONObject()
        env.airTemp?.let { e.put("airTemp", it) }
        env.humidity?.let { e.put("humidity", it) }
        env.pressure?.let { e.put("pressure", it) }
        env.precipitation?.let { e.put("precipitation", it) }
        env.wind?.let { e.put("wind", it) }
        env.discharge?.let { e.put("discharge", it) }
        env.elevation?.let { e.put("elevation", it) }
        o.put("env", e)
    } else o.put("env", JSONObject.NULL)
    listOf("temperature", "ph", "oxygen", "conductivity", "tds", "secchi", "salinity", "depth", "oxygenSat").forEach { k ->
        o.put(k, measure(k) ?: JSONObject.NULL)
    }
    o.put("temperatureSource", temperatureSource ?: JSONObject.NULL)
    o.put("scientificName", scientificName)
    o.put("authorship", authorship)
    o.put("taxonRank", taxonRank)
    o.put("kingdom", kingdom)
    o.put("aphiaID", aphiaID ?: JSONObject.NULL)
    o.put("gbifKey", gbifKey ?: JSONObject.NULL)
    o.put("iucn", iucn)
    if (taxonomy != null) {
        o.put("taxonomy", JSONObject().put("family", taxonomy.family ?: "").put("genus", taxonomy.genus ?: "").put("species", taxonomy.species ?: ""))
    } else o.put("taxonomy", JSONObject.NULL)
    o.put("confidenceIndexPercentage", confidence ?: JSONObject.NULL)
    o.put("identificationStatus", identificationStatus)
    o.put("identifiedBy", identifiedBy)
    o.put("identificationMethod", identificationMethod)
    o.put("scientificReport", scientificReport)
    o.put("audioSummary", audioSummary)
    o.put("reportText", reportText)
    o.put("summary", summary)
    o.put("suggestion", suggestion)
    o.put("species", species)
    o.put("synced", synced)
    o.put("priority", priority)
    o.put("identifyQueued", identifyQueued)
    return o
}

/** Relevé issu d'un objet JSON (sauvegarde HTML ou native). Les photographies doivent être déjà converties en fichiers. */
fun reportFromJson(o: JSONObject, photoNames: List<String>, owner: String): Report {
    val envObj = o.optJSONObject("env")
    val env = if (envObj != null) {
        EnvSnapshot(envObj.dbl("airTemp"), envObj.dbl("humidity"), envObj.dbl("pressure"), envObj.dbl("precipitation"), envObj.dbl("wind"), envObj.dbl("discharge"), envObj.dbl("elevation"))
    } else null
    val taxObj = o.optJSONObject("taxonomy")
    val tax = if (taxObj != null) Taxonomy(taxObj.str("family"), taxObj.str("genus"), taxObj.str("species")) else null
    val count = o.dbl("individualCount")
    val r = Report(
        id = uid(),
        occurrenceID = o.str("occurrenceID").ifBlank { uuid() },
        date = o.str("date"),
        type = o.str("type").ifBlank { "analyse" },
        owner = owner,
        lat = o.dbl("lat"), lon = o.dbl("lon"), gpsAccuracy = o.dbl("gpsAccuracy"), altitude = o.dbl("altitude"),
        locality = o.str("locality"), habitat = o.str("habitat"), commonName = o.str("commonName"),
        individualCount = count?.toInt(), notes = o.str("notes"),
        photos = photoNames, env = env,
        temperature = o.dbl("temperature"), ph = o.dbl("ph"), oxygen = o.dbl("oxygen"), conductivity = o.dbl("conductivity"),
        tds = o.dbl("tds"), secchi = o.dbl("secchi"), salinity = o.dbl("salinity"), depth = o.dbl("depth"),
        oxygenSat = o.dbl("oxygenSat"), temperatureSource = o.str("temperatureSource").ifBlank { null },
        scientificName = o.str("scientificName"), authorship = o.str("authorship"), taxonRank = o.str("taxonRank"), kingdom = o.str("kingdom"),
        aphiaID = o.dbl("aphiaID")?.toLong(), gbifKey = o.dbl("gbifKey")?.toLong(), iucn = o.str("iucn"),
        taxonomy = tax, confidence = o.dbl("confidenceIndexPercentage"),
        identificationStatus = o.str("identificationStatus"), identifiedBy = o.str("identifiedBy"),
        identificationMethod = o.str("identificationMethod"), scientificReport = o.str("scientificReport"),
        audioSummary = o.str("audioSummary"), reportText = o.str("reportText"), summary = o.str("summary"),
        suggestion = o.str("suggestion"), species = o.str("species"),
        synced = false, priority = o.optBoolean("priority", false), identifyQueued = false
    )
    return r.sanitized()
}

fun JSONObject.dataUrls(): List<String> {
    val list = mutableListOf<String>()
    val arr = optJSONArray("photosBase64")
    if (arr != null) for (i in 0 until arr.length()) arr.optString(i)?.takeIf { it.startsWith("data:image/") }?.let { list += it }
    if (list.isEmpty()) {
        val single = optString("photoBase64", "")
        if (single.startsWith("data:image/")) list += single
    }
    return list
}

fun hasValue(v: Double?): Boolean = isNum(v)
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/data/ReportExt.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/device"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/device/Device.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.device

import android.Manifest
import android.annotation.SuppressLint
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothGatt
import android.bluetooth.BluetoothGattCallback
import android.bluetooth.BluetoothGattCharacteristic
import android.bluetooth.BluetoothGattDescriptor
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothProfile
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanFilter
import android.bluetooth.le.ScanResult
import android.bluetooth.le.ScanSettings
import android.content.Context
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationManager
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.CancellationSignal
import android.os.ParcelUuid
import android.speech.tts.TextToSpeech
import androidx.core.content.ContextCompat
import cf.oubangui.smartpro.R
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withTimeoutOrNull
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.Locale
import java.util.UUID
import kotlin.coroutines.resume
import kotlin.math.pow

// ------------------------------------------------------------------ Position GPS

/** Codes alignés sur l'API de géolocalisation du HTML : 1 refusé, 2 indisponible, 3 délai dépassé. */
class PositionException(val code: Int) : Exception("POSITION_$code")

data class Position(val lat: Double, val lon: Double, val accuracy: Double?, val altitude: Double?)

class LocationProvider(private val context: Context) {
    fun hasPermission(): Boolean =
        ContextCompat.checkSelfPermission(context, Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED ||
            ContextCompat.checkSelfPermission(context, Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED

    private fun hasFine(): Boolean =
        ContextCompat.checkSelfPermission(context, Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED

    @SuppressLint("MissingPermission")
    suspend fun current(timeoutMs: Long = 12000L): Position {
        if (!hasPermission()) throw PositionException(1)
        val lm = context.getSystemService(LocationManager::class.java) ?: throw PositionException(2)
        try {
            val enabled = lm.getProviders(true)
            val provider = when {
                enabled.contains(LocationManager.FUSED_PROVIDER) -> LocationManager.FUSED_PROVIDER
                hasFine() && enabled.contains(LocationManager.GPS_PROVIDER) -> LocationManager.GPS_PROVIDER
                enabled.contains(LocationManager.NETWORK_PROVIDER) -> LocationManager.NETWORK_PROVIDER
                else -> throw PositionException(2)
            }
            val fresh: Location? = withTimeoutOrNull(timeoutMs) {
                suspendCancellableCoroutine<Location?> { cont ->
                    val signal = CancellationSignal()
                    cont.invokeOnCancellation { signal.cancel() }
                    lm.getCurrentLocation(provider, signal, ContextCompat.getMainExecutor(context)) { loc ->
                        if (cont.isActive) cont.resume(loc)
                    }
                }
            }
            val loc = fresh ?: lm.getLastKnownLocation(provider)?.takeIf { System.currentTimeMillis() - it.time < 120000L }
                ?: throw PositionException(3)
            return Position(
                loc.latitude, loc.longitude,
                if (loc.hasAccuracy()) loc.accuracy.toDouble() else null,
                if (loc.hasAltitude()) loc.altitude else null
            )
        } catch (e: SecurityException) {
            throw PositionException(1)
        }
    }
}

// ------------------------------------------------------------------ Sondes Bluetooth Low Energy

class BleException(message: String) : Exception(message)

class BleTarget(val service: UUID, val characteristic: UUID, val kind: String)

object BleUuids {
    fun short(v: Int): UUID = UUID.fromString(String.format(Locale.US, "%08x-0000-1000-8000-00805f9b34fb", v))
    val HEALTH_THERMOMETER: UUID = short(0x1809)
    val TEMPERATURE_MEASUREMENT: UUID = short(0x2A1C)
    val CCCD: UUID = short(0x2902)

    fun parse(v: String): UUID? = try {
        val t = v.trim()
        if (t.isEmpty()) null else if (t.length <= 8 && Regex("^[0-9a-fA-F]+$").matches(t)) short(t.toInt(16)) else UUID.fromString(t)
    } catch (e: Exception) { null }
}

/** Thermomètre standard (0x1809 / 0x2A1C, IEEE-11073 FLOAT) et, si configurés, caractéristiques pH et salinité (float 32 bits). */
class BleProbe(private val context: Context, private val onReading: (String, Double) -> Unit, private val onState: (String) -> Unit) {
    private var gatt: BluetoothGatt? = null
    private val pending = ArrayDeque<BluetoothGattCharacteristic>()
    private val kinds = HashMap<UUID, String>()

    @SuppressLint("MissingPermission")
    suspend fun scan(services: List<UUID>, durationMs: Long = 8000L): List<BluetoothDevice> {
        val adapter = context.getSystemService(BluetoothManager::class.java)?.adapter ?: throw BleException("Le Bluetooth n’est pas disponible sur cet appareil.")
        if (!adapter.isEnabled) throw BleException("Le Bluetooth est désactivé. Activez-le puis réessayez.")
        val scanner = adapter.bluetoothLeScanner ?: throw BleException("Le Bluetooth n’est pas disponible sur cet appareil.")
        val found = LinkedHashMap<String, BluetoothDevice>()
        val callback = object : ScanCallback() {
            override fun onScanResult(callbackType: Int, result: ScanResult) {
                found[result.device.address] = result.device
            }
        }
        val filters = services.map { ScanFilter.Builder().setServiceUuid(ParcelUuid(it)).build() }
        val settings = ScanSettings.Builder().setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY).build()
        scanner.startScan(filters, settings, callback)
        try {
            delay(durationMs)
        } finally {
            scanner.stopScan(callback)
        }
        return found.values.toList()
    }

    @SuppressLint("MissingPermission")
    fun connect(device: BluetoothDevice, targets: List<BleTarget>) {
        disconnect()
        kinds.clear()
        targets.forEach { kinds[it.characteristic] = it.kind }
        onState("Connexion à la sonde…")
        val callback = object : BluetoothGattCallback() {
            override fun onConnectionStateChange(g: BluetoothGatt, status: Int, newState: Int) {
                if (newState == BluetoothProfile.STATE_CONNECTED) {
                    g.discoverServices()
                } else if (newState == BluetoothProfile.STATE_DISCONNECTED) {
                    onState("Sonde déconnectée.")
                    g.close()
                    if (gatt === g) gatt = null
                }
            }

            override fun onServicesDiscovered(g: BluetoothGatt, status: Int) {
                pending.clear()
                targets.forEach { t ->
                    g.getService(t.service)?.getCharacteristic(t.characteristic)?.let { pending.addLast(it) }
                }
                if (pending.isEmpty()) {
                    onState("Aucune mesure compatible n’a été trouvée sur cette sonde.")
                    return
                }
                subscribeNext(g)
            }

            override fun onDescriptorWrite(g: BluetoothGatt, descriptor: BluetoothGattDescriptor, status: Int) {
                subscribeNext(g)
            }

            override fun onCharacteristicChanged(g: BluetoothGatt, characteristic: BluetoothGattCharacteristic, value: ByteArray) {
                val kind = kinds[characteristic.uuid] ?: return
                val v = if (kind == "temperature") parseTemperature(value) else parseFloat32(value)
                if (v != null && v.isFinite()) onReading(kind, v)
            }
        }
        gatt = device.connectGatt(context, false, callback, android.bluetooth.BluetoothDevice.TRANSPORT_LE)
    }

    @SuppressLint("MissingPermission")
    private fun subscribeNext(g: BluetoothGatt) {
        val ch = pending.removeFirstOrNull()
        if (ch == null) {
            onState("Sonde connectée. En attente des mesures…")
            return
        }
        g.setCharacteristicNotification(ch, true)
        val cccd = ch.getDescriptor(BleUuids.CCCD)
        if (cccd == null) {
            subscribeNext(g)
            return
        }
        val value = if (ch.properties and BluetoothGattCharacteristic.PROPERTY_INDICATE != 0)
            BluetoothGattDescriptor.ENABLE_INDICATION_VALUE else BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE
        g.writeDescriptor(cccd, value)
    }

    @SuppressLint("MissingPermission")
    fun disconnect() {
        pending.clear()
        gatt?.let {
            it.disconnect()
            it.close()
        }
        gatt = null
    }

    companion object {
        /** Mesure de température : octet de drapeaux (bit 0 = °F), puis FLOAT IEEE-11073 (mantisse 24 bits, exposant 8 bits). */
        fun parseTemperature(v: ByteArray): Double? {
            if (v.size < 5) return null
            val flags = v[0].toInt() and 0xFF
            var mantissa = (v[1].toInt() and 0xFF) or ((v[2].toInt() and 0xFF) shl 8) or ((v[3].toInt() and 0xFF) shl 16)
            if (mantissa == 0x7FFFFF) return null
            if (mantissa and 0x800000 != 0) mantissa = mantissa or -0x1000000
            val exponent = v[4].toInt()
            val t = mantissa * 10.0.pow(exponent)
            return if (flags and 1 != 0) (t - 32) * 5 / 9 else t
        }

        fun parseFloat32(v: ByteArray): Double? {
            if (v.size < 4) return null
            return ByteBuffer.wrap(v, 0, 4).order(ByteOrder.LITTLE_ENDIAN).float.toDouble()
        }
    }
}

// ------------------------------------------------------------------ Voix : lecture et enregistrement

class Tts(context: Context) : TextToSpeech.OnInitListener {
    private var engine: TextToSpeech? = TextToSpeech(context.applicationContext, this)
    @Volatile private var ready = false

    override fun onInit(status: Int) {
        if (status == TextToSpeech.SUCCESS) {
            val r = engine?.setLanguage(Locale.FRANCE)
            ready = r != TextToSpeech.LANG_MISSING_DATA && r != TextToSpeech.LANG_NOT_SUPPORTED
        }
    }

    val available: Boolean get() = ready

    fun speak(text: String) {
        if (!ready || text.isBlank()) return
        engine?.stop()
        engine?.speak(text.take(3500), TextToSpeech.QUEUE_FLUSH, null, "oubangui")
    }

    fun stop() {
        engine?.stop()
    }

    fun shutdown() {
        engine?.stop()
        engine?.shutdown()
        engine = null
        ready = false
    }
}

/** Enregistrement vocal (Ogg/Opus) pour la transcription par le serveur de l'institution. */
class AudioRecorder(private val context: Context) {
    private var recorder: MediaRecorder? = null
    private var file: File? = null

    val recording: Boolean get() = recorder != null

    fun start(): Boolean {
        return try {
            val f = File(context.cacheDir, "dictation.ogg")
            val r = MediaRecorder(context)
            r.setAudioSource(MediaRecorder.AudioSource.MIC)
            r.setOutputFormat(MediaRecorder.OutputFormat.OGG)
            r.setAudioEncoder(MediaRecorder.AudioEncoder.OPUS)
            r.setAudioSamplingRate(16000)
            r.setAudioEncodingBitRate(24000)
            r.setOutputFile(f.absolutePath)
            r.prepare()
            r.start()
            recorder = r
            file = f
            true
        } catch (e: Exception) {
            cancel()
            false
        }
    }

    fun stop(): ByteArray? {
        val r = recorder ?: return null
        val f = file
        recorder = null
        file = null
        return try {
            r.stop()
            r.release()
            val bytes = f?.readBytes()
            f?.delete()
            bytes
        } catch (e: Exception) {
            try { r.release() } catch (e2: Exception) { /* déjà libéré */ }
            f?.delete()
            null
        }
    }

    fun cancel() {
        val r = recorder
        recorder = null
        try { r?.release() } catch (e: Exception) { /* déjà libéré */ }
        file?.delete()
        file = null
    }
}

// ------------------------------------------------------------------ Connectivité

class ConnectivityMonitor(context: Context) {
    private val cm = context.getSystemService(ConnectivityManager::class.java)
    private val _online = MutableStateFlow(readNow())
    val online: StateFlow<Boolean> = _online

    private fun readNow(): Boolean {
        val manager = cm ?: return false
        val caps = manager.getNetworkCapabilities(manager.activeNetwork) ?: return false
        return caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
    }

    init {
        try {
            cm?.registerDefaultNetworkCallback(object : ConnectivityManager.NetworkCallback() {
                override fun onAvailable(network: Network) { _online.value = true }
                override fun onLost(network: Network) { _online.value = false }
                override fun onCapabilitiesChanged(network: Network, caps: NetworkCapabilities) {
                    _online.value = caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
                }
            })
        } catch (e: Exception) {
            _online.value = readNow()
        }
    }
}

// ------------------------------------------------------------------ Son d'accueil

/**
 * Jingle d'ouverture (res/raw/glass_canopy). Une seule instance de MediaPlayer à la fois, ressources libérées
 * à la fin de la lecture, à l'arrêt de l'activité et à sa destruction : aucune fuite lors des ouvertures successives.
 */
class WelcomeSound(private val context: Context) {
    private var player: MediaPlayer? = null
    private var focus: AudioFocusRequest? = null
    private val attrs = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_MEDIA)
        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
        .build()

    fun play() {
        release()
        try {
            val am = context.getSystemService(AudioManager::class.java)
            val request = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
                .setAudioAttributes(attrs)
                .setOnAudioFocusChangeListener { }
                .build()
            focus = request
            am?.requestAudioFocus(request)
            val mp = MediaPlayer()
            mp.setAudioAttributes(attrs)
            context.resources.openRawResourceFd(R.raw.glass_canopy).use { afd -> mp.setDataSource(afd) }
            mp.setOnPreparedListener { it.start() }
            mp.setOnCompletionListener { release() }
            mp.setOnErrorListener { _, _, _ -> release(); true }
            player = mp
            mp.prepareAsync()
        } catch (e: Exception) {
            release()
        }
    }

    fun release() {
        player?.let {
            try { if (it.isPlaying) it.stop() } catch (e: Exception) { /* état invalide */ }
            try { it.release() } catch (e: Exception) { /* déjà libéré */ }
        }
        player = null
        focus?.let {
            try { context.getSystemService(AudioManager::class.java)?.abandonAudioFocusRequest(it) } catch (e: Exception) { /* ignoré */ }
        }
        focus = null
    }
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/device/Device.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/device"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/device/Permissions.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.device

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat

enum class PermState { GRANTED, PARTIAL, DENIED, BLOCKED, UNASKED }

/** Groupe d'autorisations présenté à l'utilisateur avec son utilité scientifique. */
class PermGroup(
    val id: String,
    val title: String,
    val icon: String,
    val why: String,
    val permissions: List<String>,
    /** Autorisations dont l'accord suffit pour que la fonction marche (ex. position approximative). */
    val sufficient: List<String> = permissions
)

object Perms {
    val GROUPS: List<PermGroup> = listOf(
        PermGroup(
            "location", "Localisation", "pin",
            "Géolocalise chaque station et chaque relevé (latitude, longitude, altitude, précision). Aucun suivi en arrière-plan.",
            listOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION),
            listOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION)
        ),
        PermGroup(
            "camera", "Appareil photo", "camera",
            "Photographie les spécimens et les milieux aquatiques, et lit les QR Codes de partage de relevés.",
            listOf(Manifest.permission.CAMERA)
        ),
        PermGroup(
            "microphone", "Microphone", "mic",
            "Dicte les notes de terrain et les questions à l’assistant ; teste aussi le micro dans le diagnostic.",
            listOf(Manifest.permission.RECORD_AUDIO)
        ),
        PermGroup(
            "bluetooth", "Appareils à proximité (Bluetooth)", "plug",
            "Connecte une sonde Bluetooth basse consommation (thermomètre, pH, salinité) pour saisir les mesures sans les taper.",
            listOf(Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.BLUETOOTH_CONNECT)
        )
    )

    fun allPermissions(): List<String> = GROUPS.flatMap { it.permissions }.distinct()

    fun granted(context: Context, permission: String): Boolean =
        ContextCompat.checkSelfPermission(context, permission) == PackageManager.PERMISSION_GRANTED

    fun groupGranted(context: Context, g: PermGroup): Boolean =
        if (g.id == "location") g.permissions.any { granted(context, it) } else g.permissions.all { granted(context, it) }

    fun state(activity: Activity, g: PermGroup, asked: Set<String>): PermState {
        if (g.id == "location") {
            val fine = granted(activity, Manifest.permission.ACCESS_FINE_LOCATION)
            val coarse = granted(activity, Manifest.permission.ACCESS_COARSE_LOCATION)
            if (fine) return PermState.GRANTED
            if (coarse) return PermState.PARTIAL
        } else if (groupGranted(activity, g)) {
            return PermState.GRANTED
        }
        val wasAsked = g.permissions.any { asked.contains(it) }
        if (!wasAsked) return PermState.UNASKED
        val canAskAgain = g.permissions.any { ActivityCompat.shouldShowRequestPermissionRationale(activity, it) }
        return if (canAskAgain) PermState.DENIED else PermState.BLOCKED
    }

    /** Autorisations manquantes que le système acceptera encore d'afficher (jamais demandées, ou refus simple). */
    fun requestable(activity: Activity, asked: Set<String>): List<String> {
        val out = mutableListOf<String>()
        GROUPS.forEach { g ->
            val st = state(activity, g, asked)
            if (st == PermState.UNASKED || st == PermState.DENIED || (st == PermState.PARTIAL && g.id == "location")) {
                g.permissions.filter { !granted(activity, it) }.forEach { out += it }
            }
        }
        return out.distinct()
    }

    fun openAppSettings(context: Context) {
        val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", context.packageName, null))
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            context.startActivity(intent)
        } catch (e: Exception) {
            context.startActivity(Intent(Settings.ACTION_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }
    }
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/device/Permissions.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/domain"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/domain/Glossary.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.domain

import java.text.Collator
import java.util.Locale

/** Encyclopédie aquatique : termes et définitions (identiques à la version HTML 7.1), triés selon l'ordre alphabétique français. */
val GLOSSARY: List<Pair<String, String>> = listOf(
    "ADN environnemental" to "Traces génétiques laissées dans l’eau ou les sédiments, permettant de détecter des espèces sans les capturer.",
    "Bassin versant" to "Territoire dont toutes les eaux rejoignent un même cours d’eau.",
    "Conductivité" to "Aptitude de l’eau à conduire le courant ; elle renseigne sur la quantité d’ions dissous (µS/cm).",
    "Crue" to "Montée du niveau et du débit d’un cours d’eau.",
    "Débit" to "Volume d’eau traversant une section d’un cours d’eau par seconde (m³/s).",
    "Disque de Secchi" to "Disque immergé jusqu’à disparition visuelle ; la profondeur atteinte mesure la transparence.",
    "Espèce endémique" to "Espèce dont l’aire de répartition naturelle est limitée à une région précise.",
    "Étiage" to "Période et niveau des plus basses eaux d’un cours d’eau.",
    "Halocline" to "Couche où la salinité varie fortement sur une faible épaisseur.",
    "Hypoxie" to "Déficit en oxygène dissous, couramment défini sous 2 mg/L.",
    "Macroinvertébrés benthiques" to "Invertébrés visibles à l’œil nu vivant sur le fond, utilisés comme indicateurs de qualité.",
    "Oxygène dissous" to "Oxygène présent dans l’eau, vital pour la faune aquatique (mg/L).",
    "Phytoplancton" to "Organismes microscopiques photosynthétiques à la base des réseaux alimentaires aquatiques.",
    "Plaine inondable" to "Zone régulièrement recouverte par les crues, souvent essentielle à la reproduction des poissons.",
    "Solides dissous totaux" to "Masse des substances dissoutes dans un litre d’eau (mg/L).",
    "Thermocline" to "Couche où la température change rapidement avec la profondeur.",
    "Turbidité" to "Trouble de l’eau dû aux particules en suspension.",
    "Upwelling" to "Remontée d’eaux marines profondes, froides et riches en nutriments.",
    "Zone benthique" to "Fond d’un milieu aquatique et organismes qui y vivent.",
    "Zone photique" to "Couche superficielle où la lumière permet la photosynthèse.",
    "Zooplancton" to "Petits animaux dérivant dans la colonne d’eau.",
    "Alcalinité" to "Capacité de l’eau à neutraliser les acides, due surtout aux carbonates et aux bicarbonates.",
    "Anoxie" to "Absence totale d’oxygène dissous, mortelle pour la plupart des animaux aquatiques.",
    "Benthos" to "Ensemble des organismes vivant sur le fond ou dans les sédiments d’un milieu aquatique.",
    "Biotope" to "Milieu physique aux caractéristiques homogènes qui abrite une communauté d’êtres vivants.",
    "Chlorophylle a" to "Pigment des végétaux photosynthétiques ; sa concentration estime la biomasse du phytoplancton.",
    "Darwin Core" to "Standard international de description des données de biodiversité, utilisé par le GBIF et l’OBIS.",
    "DBO5" to "Demande biochimique en oxygène sur cinq jours : oxygène consommé par la dégradation biologique de la matière organique.",
    "Embâcle" to "Accumulation de débris (troncs, branches) qui obstrue un cours d’eau.",
    "Espèce invasive" to "Espèce introduite hors de son aire naturelle, qui prolifère et menace la biodiversité locale.",
    "Espèce sentinelle" to "Espèce dont la présence, l’absence ou la santé renseigne sur l’état d’un milieu.",
    "Eutrophisation" to "Enrichissement excessif en nutriments (azote, phosphore) provoquant une prolifération d’algues et un déficit en oxygène.",
    "Frayère" to "Zone où des poissons ou des amphibiens se reproduisent et déposent leurs œufs.",
    "Ichtyofaune" to "Ensemble des espèces de poissons d’un milieu donné.",
    "Indice de Shannon" to "Mesure de la diversité tenant compte du nombre de taxons et de la régularité de leurs effectifs (en bits).",
    "Jaugeage" to "Mesure du débit d’un cours d’eau.",
    "Limnimètre" to "Échelle graduée ou capteur indiquant la hauteur d’eau d’un cours d’eau ou d’un lac.",
    "Marnage" to "Différence de hauteur d’eau entre la pleine mer et la basse mer.",
    "Matières en suspension" to "Particules solides non dissoutes transportées par l’eau (mg/L), responsables de la turbidité.",
    "Nitrates et phosphates" to "Sels nutritifs issus notamment des engrais et des rejets domestiques, moteurs de l’eutrophisation.",
    "Occurrence" to "Observation d’un organisme en un lieu et à un instant donnés, unité de base des données de biodiversité.",
    "pH" to "Mesure de l’acidité de l’eau sur une échelle de 0 à 14 ; la plupart des eaux naturelles se situent entre 6 et 9.",
    "Rapides" to "Secteur d’un cours d’eau où le courant s’accélère sur un fond rocheux, habitat d’espèces spécialisées.",
    "Salinité pratique" to "Teneur en sels dissous déduite de la conductivité, exprimée en PSU.",
    "Saturation en oxygène" to "Rapport entre l’oxygène dissous mesuré et la concentration maximale possible à même température, salinité et pression.",
    "Taxon" to "Unité de classification du vivant : espèce, genre, famille, etc."
).sortedWith { a, b -> Collator.getInstance(Locale.FRANCE).compare(a.first, b.first) }

val CHAT_SUGGESTIONS: List<String> = listOf(
    "Quels facteurs réduisent l’oxygène dissous d’un fleuve ?",
    "Comment mesurer la transparence avec un disque de Secchi ?",
    "Que signifie un indice de Shannon faible ?",
    "Comment photographier un poisson pour faciliter son identification ?"
)
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/domain/Glossary.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/domain"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/domain/Science.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.domain

import cf.oubangui.smartpro.core.fmt
import cf.oubangui.smartpro.core.isNum
import cf.oubangui.smartpro.core.jsNum
import cf.oubangui.smartpro.data.EnvSnapshot
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.ln
import kotlin.math.pow
import kotlin.math.roundToLong

const val NERC = "http://vocab.nerc.ac.uk/collection/"

/**
 * Paramètre physico-chimique. Bornes « fail » : valeur refusée ; bornes « suspect » : valeur à vérifier.
 * Identifiants NERC : P01 = paramètre, P06 = unité.
 */
data class MeasureSpec(
    val key: String,
    val label: String,
    val unit: String,
    val failMin: Double,
    val failMax: Double,
    val suspectMin: Double,
    val suspectMax: Double,
    val type: String? = null,
    val unitName: String,
    val unitId: String? = null,
    val decimals: Int = 2
)

val MEASURES: List<MeasureSpec> = listOf(
    MeasureSpec("temperature", "Température de l’eau", "°C", -2.5, 45.0, 5.0, 36.0, NERC + "P01/current/TEMPPR01/", "Degrees Celsius", NERC + "P06/current/UPAA/"),
    MeasureSpec("ph", "pH", "", 0.0, 14.0, 5.0, 9.5, NERC + "P01/current/PHXXZZXX/", "pH units", NERC + "P06/current/UUPH/"),
    MeasureSpec("oxygen", "Oxygène dissous", "mg/L", 0.0, 25.0, 0.0, 15.0, NERC + "P01/current/DOXYZZXX/", "Milligrams per litre", NERC + "P06/current/UMGL/"),
    MeasureSpec("conductivity", "Conductivité", "µS/cm", 0.0, 100000.0, 5.0, 60000.0, NERC + "P01/current/CNDCZZ01/", "Microsiemens per centimetre", null),
    MeasureSpec("tds", "Solides dissous totaux", "mg/L", 0.0, 100000.0, 0.0, 45000.0, null, "Milligrams per litre", NERC + "P06/current/UMGL/"),
    MeasureSpec("secchi", "Transparence (disque de Secchi)", "m", 0.0, 80.0, 0.0, 40.0, NERC + "P01/current/SECCSDNX/", "Metres", NERC + "P06/current/ULAA/"),
    MeasureSpec("salinity", "Salinité", "PSU", 0.0, 50.0, 0.0, 42.0, NERC + "P01/current/PSLTZZ01/", "Dimensionless (practical salinity)", NERC + "P06/current/UUUU/"),
    MeasureSpec("depth", "Profondeur de prélèvement", "m", 0.0, 11000.0, 0.0, 6000.0, null, "Metres", NERC + "P06/current/ULAA/")
)

/** Saturation en oxygène : spécification pseudo-mesure utilisée par la synthèse. */
val OXYGEN_SAT_SPEC = MeasureSpec("oxygenSat", "Saturation en oxygène", "%", 0.0, 400.0, 0.0, 400.0, null, "Percent", null)

/** Indicateur inspiré des codes QARTOD : 1 acceptable, 3 suspect, 4 rejeté, 9 manquant. */
fun qcFlag(m: MeasureSpec, value: Double?): Int {
    if (!isNum(value)) return 9
    val v = value!!
    if (v < m.failMin || v > m.failMax) return 4
    if (v < m.suspectMin || v > m.suspectMax) return 3
    return 1
}

/**
 * Benson et Krause (1980, 1984), formulation reprise par l'USGS.
 * t en °C, salinité en PSU, pression en hPa ; résultat en mg/L.
 */
fun oxygenSaturationConcentration(t: Double, salinity: Double = 0.0, pressureHpa: Double = 1013.25): Double {
    val tk = t + 273.15
    val fresh = exp(-139.34411 + 1.575701e5 / tk - 6.642308e7 / tk.pow(2) + 1.243800e10 / tk.pow(3) - 8.621949e11 / tk.pow(4))
    val salt = exp(-salinity * (0.017674 - 10.754 / tk + 2140.7 / tk.pow(2)))
    val p = pressureHpa / 1013.25
    val u = exp(11.8571 - 3840.70 / tk - 216961 / tk.pow(2))
    val theta = 0.000975 - 1.426e-5 * t + 6.436e-8 * t.pow(2)
    val pressure = ((p - u) * (1 - theta * p)) / ((1 - u) * (1 - theta))
    return fresh * salt * pressure
}

/** Pression de l'atmosphère standard à partir de l'altitude (formule barométrique). */
fun pressureFromElevation(h: Double): Double = 1013.25 * (1 - 2.25577e-5 * h).pow(5.25588)

data class SitePressure(val hpa: Double, val basis: String)

/**
 * Pression atmosphérique du site : valeur du modèle si elle existe ; sinon altitude (atmosphère standard) ;
 * sinon pression standard (la saturation est alors surestimée en altitude).
 */
fun sitePressure(env: EnvSnapshot?, manualAltitude: Double?, gpsAltitude: Double?): SitePressure {
    if (env != null && isNum(env.pressure)) return SitePressure(env.pressure!!, "pression du site")
    val h = listOf(manualAltitude, env?.elevation, gpsAltitude).firstOrNull { isNum(it) }
    return if (h != null) SitePressure(pressureFromElevation(h), "pression déduite de l’altitude")
    else SitePressure(1013.25, "pression standard")
}

enum class QcLevel { FAIL, SUSPECT, INFO }

data class QcMessage(val level: QcLevel, val text: String)

data class WaterAssessment(val messages: List<QcMessage>, val saturation: Double?)

fun assessWater(values: Map<String, Double?>, site: SitePressure?): WaterAssessment {
    val messages = mutableListOf<QcMessage>()
    val hpa = site?.hpa ?: 1013.25
    val basis = site?.basis ?: "pression standard"
    MEASURES.forEach { m ->
        val flag = qcFlag(m, values[m.key])
        if (flag == 4) {
            messages += QcMessage(
                QcLevel.FAIL,
                m.label + " : valeur impossible (attendu entre " + jsNum(m.failMin) + " et " + jsNum(m.failMax) + (if (m.unit.isNotEmpty()) " " + m.unit else "") + ")."
            )
        }
        if (flag == 3) messages += QcMessage(QcLevel.SUSPECT, m.label + " : valeur inhabituelle, à vérifier avec l’instrument.")
    }
    var saturation: Double? = null
    val t = values["temperature"]
    val o = values["oxygen"]
    if (t != null && isNum(t) && qcFlag(MEASURES[0], t) != 4 && o != null && isNum(o) && o >= 0) {
        val sal = values["salinity"]
        val salinity = if (sal != null && isNum(sal) && sal >= 0) sal else 0.0
        val equilibrium = oxygenSaturationConcentration(t, salinity, hpa)
        saturation = (o / equilibrium * 1000).roundToLong() / 10.0
        messages += QcMessage(
            if (saturation > 140) QcLevel.SUSPECT else QcLevel.INFO,
            "Saturation en oxygène : " + fmt(saturation) + " % (équilibre " + fmt(equilibrium, 2) + " mg/L, " + basis + ")."
        )
    }
    if (o != null && isNum(o) && o >= 0 && o < 2) messages += QcMessage(QcLevel.SUSPECT, "Eau hypoxique : moins de 2 mg/L d’oxygène dissous.")
    val tds = values["tds"]
    val cond = values["conductivity"]
    if (tds != null && isNum(tds) && cond != null && cond > 0) {
        val ratio = tds / cond
        if (ratio < 0.4 || ratio > 1) messages += QcMessage(QcLevel.SUSPECT, "Rapport solides dissous / conductivité inhabituel (" + fmt(ratio, 2) + ").")
    }
    val sal = values["salinity"]
    if (sal != null && isNum(sal) && cond != null && isNum(cond) && sal > 2 && cond < 1000) {
        messages += QcMessage(QcLevel.SUSPECT, "Salinité et conductivité incohérentes : une eau à plus de 2 PSU dépasse largement 1 000 µS/cm.")
    }
    return WaterAssessment(messages, saturation)
}

data class Diversity(val n: Int, val s: Int, val h: Double?, val j: Double?, val d: Double?, val chao: Double?)

/** Richesse S, abondance N, Shannon H' (base 2), Piélou J, Simpson sans biais (Hurlbert) et Chao1 corrigé du biais. */
fun diversity(counts: List<Int>): Diversity {
    val n = counts.sum()
    val s = counts.size
    if (n == 0) return Diversity(0, 0, null, null, null, null)
    val h = abs(counts.sumOf { c -> val p = c.toDouble() / n; p * (ln(p) / ln(2.0)) })
    val d = if (n > 1) 1 - counts.sumOf { c -> c.toDouble() * (c - 1) } / (n.toDouble() * (n - 1)) else null
    val f1 = counts.count { it == 1 }
    val f2 = counts.count { it == 2 }
    val chao = s + (f1.toDouble() * (f1 - 1)) / (2.0 * (f2 + 1))
    return Diversity(n, s, h, if (s > 1) h / (ln(s.toDouble()) / ln(2.0)) else null, d, chao)
}

fun median(sorted: List<Double>): Double {
    val m = sorted.size / 2
    return if (sorted.size % 2 == 1) sorted[m] else (sorted[m - 1] + sorted[m]) / 2
}

/** Identifiant ORCID : format 0000-0000-0000-000X et clé de contrôle ISO 7064 (mod 11-2). */
fun validOrcid(v: String): Boolean {
    if (!Regex("^\\d{4}-\\d{4}-\\d{4}-\\d{3}[\\dX]$").matches(v)) return false
    val digits = v.replace("-", "")
    var total = 0
    for (i in 0 until 15) total = (total + (digits[i] - '0')) * 2
    val check = (12 - total % 11) % 11
    return (if (check == 10) "X" else check.toString()) == digits[15].toString()
}

val IUCN_LABELS: Map<String, String> = mapOf(
    "EX" to "Éteinte", "EW" to "Éteinte à l’état sauvage", "CR" to "En danger critique", "EN" to "En danger",
    "VU" to "Vulnérable", "NT" to "Quasi menacée", "LC" to "Préoccupation mineure", "DD" to "Données insuffisantes", "NE" to "Non évaluée"
)

val RANKS_FR: List<Pair<String, String>> = listOf(
    "kingdom" to "Règne", "phylum" to "Embranchement", "class" to "Classe", "order" to "Ordre", "family" to "Famille", "genus" to "Genre"
)

val HABITATS: List<String> = listOf(
    "Chenal principal", "Rive ou berge", "Affluent", "Rapides", "Plaine inondable", "Mare ou lac",
    "Zone humide forestière", "Littoral marin", "Pleine mer"
)

val LICENSES: Map<String, Pair<String, String>> = mapOf(
    "CC0" to ("CC0 1.0" to "https://creativecommons.org/publicdomain/zero/1.0/legalcode"),
    "CC-BY" to ("CC BY 4.0" to "https://creativecommons.org/licenses/by/4.0/legalcode"),
    "CC-BY-NC" to ("CC BY-NC 4.0" to "https://creativecommons.org/licenses/by-nc/4.0/legalcode")
)

// ---------------------------------------------------------------- Sécurité des comptes

object Security {
    const val MIN_PASSWORD = 8
    const val MIN_DISTINCT = 5
    const val MAX_ATTEMPTS = 5
    const val LOCK_BASE_S = 60
    const val IDLE_MIN = 15
    const val SESSION_MAX_H = 12
    const val PBKDF2_ITERATIONS = 600000
}

const val PASSWORD_PROMPT = "Veuillez saisir un mot de passe avec des caractères différents (8 au minimum)."

private val COMMON_PASSWORDS: Set<String> = setOf(
    "12345678", "123456789", "1234567890", "87654321", "123123123", "147258369", "12341234", "password", "password1",
    "password123", "passw0rd", "p@ssw0rd", "motdepasse", "motdepasse1", "azertyui", "azertyuiop", "azerty12", "azerty123",
    "qwertyui", "qwertyuiop", "qwerty123", "qsdfghjk", "1q2w3e4r", "1qaz2wsx", "abcd1234", "admin123", "administrateur",
    "welcome1", "iloveyou", "sunshine", "princess", "football", "baseball", "trustno1", "bonjour123", "soleil123",
    "doudou123", "loulou123", "chouchou", "marseille", "jesus123", "jetaime123", "bangui123", "centrafrique", "oubangui",
    "oubangui123", "smartpro", "aquasmart"
)

data class PasswordCheck(val ok: Boolean, val level: Int, val message: String)

fun normalizeEmail(v: String?): String = (v ?: "").trim().lowercase()

private val EMAIL_RE = Regex(
    "^[a-z0-9!#\$%&'*+/=?^_`{|}~-]+(\\.[a-z0-9!#\$%&'*+/=?^_`{|}~-]+)*@([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\\.)+[a-z]{2,}\$"
)
private val EMAIL_TYPOS: Map<String, String> = mapOf(
    "gmial.com" to "gmail.com", "gmai.com" to "gmail.com", "gmail.co" to "gmail.com", "gnail.com" to "gmail.com",
    "yahooo.com" to "yahoo.com", "hotmial.com" to "hotmail.com", "outlok.com" to "outlook.com"
)
private val DISPOSABLE_RE = Regex("^(mailinator\\.com|yopmail\\.com|guerrillamail\\.com|10minutemail\\.com|tempmail\\.com|temp-mail\\.org|trashmail\\.com)\$")

fun emailError(email: String): String {
    if (email.isEmpty()) return "Saisissez votre adresse e-mail."
    if (email.length > 254 || email.substringBefore('@').length > 64 || !EMAIL_RE.matches(email)) {
        return "Adresse e-mail invalide (exemple : nom@institut.cf)."
    }
    val domain = email.substringAfter('@')
    EMAIL_TYPOS[domain]?.let { return "Vouliez-vous écrire @$it ?" }
    if (DISPOSABLE_RE.matches(domain)) return "Les adresses e-mail temporaires sont refusées."
    return ""
}

fun checkPassword(password: String, email: String): PasswordCheck {
    val low = password.lowercase()
    val local = email.substringBefore('@').lowercase()
    if (password.length < Security.MIN_PASSWORD || low.toSet().size < Security.MIN_DISTINCT) {
        return PasswordCheck(false, if (password.isNotEmpty()) 1 else 0, PASSWORD_PROMPT)
    }
    val steps = low.zipWithNext { a, b -> b.code - a.code }
    val sequence = steps.all { it == 1 } || steps.all { it == -1 }
    val tail = Regex("[\\d!.@_-]+\$")
    fun stem(v: String) = v.replace(tail, "")
    val fromEmail = stem(local).length >= 3 && stem(low) == stem(local)
    if (sequence || fromEmail || COMMON_PASSWORDS.contains(low)) {
        return PasswordCheck(false, 1, "Ce mot de passe est trop facile à deviner. Veuillez en saisir un autre.")
    }
    return PasswordCheck(true, 2, "Mot de passe accepté.")
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/domain/Science.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/io"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/io/Exporters.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.io

import cf.oubangui.smartpro.core.fmt
import cf.oubangui.smartpro.core.isNum
import cf.oubangui.smartpro.core.jsNum
import cf.oubangui.smartpro.core.todayKey
import cf.oubangui.smartpro.data.PhotoStore
import cf.oubangui.smartpro.data.Profile
import cf.oubangui.smartpro.data.Report
import cf.oubangui.smartpro.data.isUrgence
import cf.oubangui.smartpro.data.measure
import cf.oubangui.smartpro.data.taxonName
import cf.oubangui.smartpro.data.title
import cf.oubangui.smartpro.data.toJson
import cf.oubangui.smartpro.domain.LICENSES
import cf.oubangui.smartpro.domain.MEASURES
import cf.oubangui.smartpro.domain.NERC
import cf.oubangui.smartpro.domain.qcFlag
import org.json.JSONArray
import org.json.JSONObject
import java.io.ByteArrayOutputStream
import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream
import kotlin.math.max
import kotlin.math.roundToInt

class ExportFile(val name: String, val mime: String, val bytes: ByteArray)

/** Résultat d'un export : fichier prêt à enregistrer (ou null) et message de statut. */
class ExportResult(val file: ExportFile?, val status: String)

private const val DWC = "http://rs.tdwg.org/dwc/terms/"
private const val OBIS = "http://rs.iobis.org/obis/terms/"

private val FORMULA_RE = Regex("^[=+\\-@\\t\\r]")
private val CSV_SPECIAL_RE = Regex("[\";\\r\\n]")

private fun cellText(v: Any?): String = when (v) {
    null -> ""
    is Double -> jsNum(v)
    else -> v.toString()
}

/**
 * Injection de formules (OWASP) : tout texte débutant par = + - @ tabulation ou retour chariot reçoit une
 * apostrophe en préfixe. L'import la retire, ce qui préserve l'aller-retour des données.
 */
fun csvCell(v: Any?): String {
    var s = cellText(v)
    if (v is String && FORMULA_RE.containsMatchIn(s)) s = "'$s"
    return if (CSV_SPECIAL_RE.containsMatchIn(s)) "\"" + s.replace("\"", "\"\"") + "\"" else s
}

fun unprotectCell(v: String?): String = (v ?: "").replace(Regex("^'(?=[=+\\-@\\t\\r])"), "")

fun toCsv(header: List<String>, rows: List<List<Any?>>): String =
    (listOf(header) + rows).joinToString("\r\n") { r -> r.joinToString(";") { csvCell(it) } } + "\r\n"

fun xml(v: String?): String = (v ?: "")
    .replace(Regex("[\\u0000-\\u0008\\u000B\\u000C\\u000E-\\u001F]"), "")
    .replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;")

private fun eventId(r: Report) = "evt:" + r.occurrenceID

private fun elevationOf(r: Report): Any? =
    if (isNum(r.altitude)) r.altitude else if (r.env != null && isNum(r.env.elevation)) r.env.elevation!!.roundToInt() else ""

private fun eventColumns(): List<Pair<String, (Report) -> Any?>> = listOf(
    "eventID" to { r -> eventId(r) },
    "eventDate" to { r -> r.date },
    "samplingProtocol" to { _ -> "Observation de terrain, relevé opportuniste" },
    "decimalLatitude" to { r -> r.lat },
    "decimalLongitude" to { r -> r.lon },
    "geodeticDatum" to { r -> if (r.lat != null) "WGS84" else "" },
    "coordinateUncertaintyInMeters" to { r -> if (isNum(r.gpsAccuracy)) max(1, r.gpsAccuracy!!.roundToInt()) else "" },
    "minimumElevationInMeters" to { r -> elevationOf(r) },
    "maximumElevationInMeters" to { r -> elevationOf(r) },
    "minimumDepthInMeters" to { r -> r.depth },
    "maximumDepthInMeters" to { r -> r.depth },
    "locality" to { r -> r.locality },
    "habitat" to { r -> r.habitat },
    "eventRemarks" to { r -> r.notes }
)

private fun occurrenceColumns(p: Profile): List<Pair<String, (Report) -> Any?>> {
    val orcid = if (p.orcid.isNotEmpty()) "https://orcid.org/" + p.orcid else ""
    fun known(v: String?): String = if (!v.isNullOrBlank() && v != "Indéterminé") v else ""
    return listOf(
        "eventID" to { r -> eventId(r) },
        "occurrenceID" to { r -> r.occurrenceID },
        "basisOfRecord" to { _ -> "HumanObservation" },
        "occurrenceStatus" to { _ -> "present" },
        "recordedBy" to { _ -> p.name },
        "recordedByID" to { _ -> orcid },
        "institutionCode" to { _ -> p.institution },
        "scientificName" to { r -> r.taxonName() },
        "scientificNameID" to { r ->
            if (r.aphiaID != null) "urn:lsid:marinespecies.org:taxname:" + r.aphiaID
            else if (r.gbifKey != null) "https://www.gbif.org/species/" + r.gbifKey else ""
        },
        "scientificNameAuthorship" to { r -> r.authorship },
        "taxonRank" to { r -> r.taxonRank },
        "kingdom" to { r -> r.kingdom },
        "family" to { r -> known(r.taxonomy?.family) },
        "genus" to { r -> known(r.taxonomy?.genus) },
        "vernacularName" to { r -> r.commonName },
        "individualCount" to { r -> r.individualCount },
        "identifiedBy" to { r -> if (r.identifiedBy.contains('@')) p.name else r.identifiedBy },
        "identificationVerificationStatus" to { r -> if (r.identificationStatus == "verified") "ValidatedByHuman" else "unverified" },
        "identificationRemarks" to { r -> listOf(r.identificationMethod, r.scientificReport).filter { it.isNotEmpty() }.joinToString(". ") }
    )
}

private val EMOF_HEADER = listOf(
    "eventID", "measurementID", "measurementType", "measurementTypeID", "measurementValue",
    "measurementUnit", "measurementUnitID", "measurementMethod", "measurementRemarks"
)

private fun emofRows(r: Report): List<List<Any?>> {
    val rows = mutableListOf<List<Any?>>()
    val id = eventId(r)
    MEASURES.filter { it.key != "depth" }.forEach { m ->
        val v = r.measure(m.key)
        if (!isNum(v)) return@forEach
        rows += listOf(
            id, id + "/" + m.key, m.label, m.type ?: "", v, m.unitName.ifEmpty { m.unit }, m.unitId ?: "",
            if (m.key == "temperature") r.temperatureSource ?: "" else "mesure sur place", "QC " + qcFlag(m, v)
        )
    }
    if (isNum(r.oxygenSat)) rows += listOf(id, "$id/oxygenSat", "Saturation en oxygène dissous", "", r.oxygenSat, "Percent", "", "calcul Benson et Krause", "")
    val env = r.env
    if (env != null && isNum(env.discharge)) {
        rows += listOf(id, "$id/discharge", "Débit du cours d’eau", "", env.discharge, "Cubic metres per second", "", "modèle GloFAS via Open-Meteo", "valeur modélisée")
    }
    if (env != null && isNum(env.airTemp)) {
        rows += listOf(id, "$id/airTemp", "Température de l’air", "", env.airTemp, "Degrees Celsius", NERC + "P06/current/UPAA/", "Open-Meteo", "valeur modélisée")
    }
    return rows
}

private fun metaXml(eventCols: List<String>, occCols: List<String>, withOcc: Boolean, withEmof: Boolean): String {
    fun fields(terms: List<String>, from: Int) =
        terms.mapIndexedNotNull { i, t -> if (i >= from) "    <field index=\"$i\" term=\"$t\"/>" else null }.joinToString("\n")
    val attrs = "encoding=\"UTF-8\" fieldsTerminatedBy=\";\" linesTerminatedBy=\"\\r\\n\" fieldsEnclosedBy=\"&quot;\" ignoreHeaderLines=\"1\""
    val ev = eventCols.map { DWC + it }
    val oc = occCols.map { DWC + it }
    val mf = EMOF_HEADER.map { (if (it == "measurementTypeID" || it == "measurementUnitID") OBIS else DWC) + it }
    val sb = StringBuilder()
    sb.append("<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<archive xmlns=\"http://rs.tdwg.org/dwc/text/\" metadata=\"eml.xml\">\n")
    sb.append("  <core $attrs rowType=\"${DWC}Event\">\n    <files><location>event.csv</location></files>\n    <id index=\"0\"/>\n    <field index=\"0\" term=\"${ev[0]}\"/>\n")
    sb.append(fields(ev, 1)).append("\n  </core>\n")
    if (withOcc) {
        sb.append("  <extension $attrs rowType=\"${DWC}Occurrence\">\n    <files><location>occurrence.csv</location></files>\n    <coreid index=\"0\"/>\n")
        sb.append(fields(oc, 1)).append("\n  </extension>\n")
    }
    if (withEmof) {
        sb.append("  <extension $attrs rowType=\"${OBIS}ExtendedMeasurementOrFact\">\n    <files><location>extendedmeasurementorfact.csv</location></files>\n    <coreid index=\"0\"/>\n")
        sb.append(fields(mf, 1)).append("\n  </extension>\n")
    }
    sb.append("</archive>\n")
    return sb.toString()
}

/** Métadonnées EML 2.2.0 (profil GBIF). */
private fun emlXml(p: Profile, records: List<Report>, email: String): String {
    val today = todayKey()
    val license = LICENSES[p.license] ?: LICENSES.getValue("CC-BY")
    val person = (if (p.name.isNotEmpty()) "<individualName><surName>" + xml(p.name) + "</surName></individualName>" else "") +
        "<organizationName>" + xml(p.institution.ifEmpty { "Non renseigné" }) + "</organizationName><electronicMailAddress>" + xml(email) + "</electronicMailAddress>"
    val orcid = if (p.orcid.isNotEmpty()) "<userId directory=\"https://orcid.org/\">https://orcid.org/" + xml(p.orcid) + "</userId>" else ""
    val located = records.filter { it.lat != null && it.lon != null }
    val lats = located.mapNotNull { it.lat }
    val lons = located.mapNotNull { it.lon }
    val days = records.map { it.date.take(10) }.filter { Regex("^\\d{4}-\\d{2}-\\d{2}$").matches(it) }.sorted()
    val geo = if (located.isNotEmpty()) {
        "<geographicCoverage><geographicDescription>Étendue des observations</geographicDescription><boundingCoordinates><westBoundingCoordinate>" +
            jsNum(lons.min()) + "</westBoundingCoordinate><eastBoundingCoordinate>" + jsNum(lons.max()) +
            "</eastBoundingCoordinate><northBoundingCoordinate>" + jsNum(lats.max()) + "</northBoundingCoordinate><southBoundingCoordinate>" +
            jsNum(lats.min()) + "</southBoundingCoordinate></boundingCoordinates></geographicCoverage>"
    } else ""
    val time = if (days.isNotEmpty()) {
        "<temporalCoverage><rangeOfDates><beginDate><calendarDate>" + days.first() + "</calendarDate></beginDate><endDate><calendarDate>" +
            days.last() + "</calendarDate></endDate></rangeOfDates></temporalCoverage>"
    } else ""
    val coverage = if (geo.isNotEmpty() || time.isNotEmpty()) "<coverage>$geo$time</coverage>\n" else ""
    return "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n" +
        "<eml:eml xmlns:eml=\"https://eml.ecoinformatics.org/eml-2.2.0\" xmlns:xsi=\"http://www.w3.org/2001/XMLSchema-instance\" " +
        "xsi:schemaLocation=\"https://eml.ecoinformatics.org/eml-2.2.0 https://rs.gbif.org/schema/eml-gbif-profile/1.2/eml.xsd\" " +
        "packageId=\"oubangui-smartpro-$today\" system=\"oubangui-smartpro\" scope=\"system\" xml:lang=\"fr\">\n<dataset>\n" +
        "<title xml:lang=\"fr\">Observations de terrain en milieux aquatiques, Oubangui-SmartPro</title>\n" +
        "<creator>$person$orcid</creator>\n<metadataProvider>$person</metadataProvider>\n" +
        "<pubDate>$today</pubDate>\n<language>fr</language>\n" +
        "<abstract><para>Observations d’organismes aquatiques et mesures environnementales associées, collectées sur le terrain avec Oubangui-SmartPro.</para></abstract>\n" +
        "<keywordSet><keyword>biodiversité aquatique</keyword><keyword>qualité de l’eau</keyword><keyword>République centrafricaine</keyword><keyword>Oubangui</keyword><keywordThesaurus>Mots-clés libres</keywordThesaurus></keywordSet>\n" +
        "<intellectualRights><para>Données sous licence <ulink url=\"" + license.second + "\"><citetitle>" + license.first + "</citetitle></ulink>.</para></intellectualRights>\n" +
        coverage + "<contact>$person</contact>\n</dataset>\n</eml:eml>\n"
}

object Exporters {
    /** Archive Darwin Core à noyau Event : un événement par relevé, extension Occurrence et extension EMOF (OBIS). */
    fun dwca(all: List<Report>, verifiedOnly: Boolean, p: Profile, email: String): ExportResult {
        fun hasMeasures(r: Report) = MEASURES.any { it.key != "depth" && isNum(r.measure(it.key)) } || isNum(r.oxygenSat)
        fun isOccurrence(r: Report) = r.taxonName().isNotEmpty() && (!verifiedOnly || r.identificationStatus == "verified")
        val events = all.filter { !it.isUrgence && (isOccurrence(it) || hasMeasures(it)) }
        if (events.isEmpty()) {
            return ExportResult(null, "Aucune donnée exportable : un nom scientifique" + (if (verifiedOnly) " vérifié" else "") + " ou une mesure est nécessaire.")
        }
        val ev = eventColumns()
        val oc = occurrenceColumns(p)
        val occurrences = events.filter { isOccurrence(it) }
        val measures = events.flatMap { emofRows(it) }
        val buffer = ByteArrayOutputStream()
        ZipOutputStream(buffer).use { zip ->
            fun put(name: String, content: String) {
                zip.putNextEntry(ZipEntry(name))
                zip.write(content.toByteArray(Charsets.UTF_8))
                zip.closeEntry()
            }
            put("event.csv", toCsv(ev.map { it.first }, events.map { r -> ev.map { c -> c.second(r) } }))
            if (occurrences.isNotEmpty()) put("occurrence.csv", toCsv(oc.map { it.first }, occurrences.map { r -> oc.map { c -> c.second(r) } }))
            if (measures.isNotEmpty()) put("extendedmeasurementorfact.csv", toCsv(EMOF_HEADER, measures))
            put("meta.xml", metaXml(ev.map { it.first }, oc.map { it.first }, occurrences.isNotEmpty(), measures.isNotEmpty()))
            put("eml.xml", emlXml(p, events, email))
        }
        val unlocated = events.count { it.lat == null }
        val status = events.size.toString() + " événement(s), " + occurrences.size + " occurrence(s) et " + measures.size + " mesure(s) exportés." +
            (if (unlocated > 0) " $unlocated événement(s) sans coordonnées ne seront pas cartographiés par le GBIF." else "") +
            " " + (all.size - events.size) + " relevé(s) non inclus."
        return ExportResult(ExportFile("oubangui_smartpro_dwca_" + todayKey() + ".zip", "application/zip", buffer.toByteArray()), status)
    }

    fun geoJson(all: List<Report>): ExportResult {
        val records = all.filter { it.lat != null && it.lon != null }
        if (records.isEmpty()) return ExportResult(null, "Aucun relevé géolocalisé à exporter.")
        val features = JSONArray()
        records.forEach { r ->
            val props = JSONObject()
            fun put(k: String, v: Any?) { props.put(k, v ?: JSONObject.NULL) }
            put("occurrenceID", r.occurrenceID); put("date", r.date); put("type", r.type); put("nom", r.title())
            put("scientificName", r.taxonName()); put("statut", r.identificationStatus); put("individus", r.individualCount)
            put("lieu", r.locality); put("habitat", r.habitat); put("saturationOxygene", r.oxygenSat)
            MEASURES.forEach { m -> put(m.key, r.measure(m.key)) }
            features.put(
                JSONObject().put("type", "Feature")
                    .put("geometry", JSONObject().put("type", "Point").put("coordinates", JSONArray().put(r.lon).put(r.lat)))
                    .put("properties", props)
            )
        }
        val fc = JSONObject().put("type", "FeatureCollection").put("features", features)
        return ExportResult(ExportFile("oubangui_smartpro_" + todayKey() + ".geojson", "application/geo+json", fc.toString(2).toByteArray(Charsets.UTF_8)), "${records.size} relevé(s) géolocalisé(s) exporté(s).")
    }

    private val CSV_COLUMNS: List<Pair<String, (Report) -> Any?>> = listOf(
        "occurrenceID" to { r -> r.occurrenceID }, "eventDate" to { r -> r.date }, "decimalLatitude" to { r -> r.lat }, "decimalLongitude" to { r -> r.lon },
        "coordinateUncertaintyInMeters" to { r -> if (isNum(r.gpsAccuracy)) max(1, r.gpsAccuracy!!.roundToInt()) else "" },
        "altitude_m" to { r -> r.altitude }, "locality" to { r -> r.locality }, "habitat" to { r -> r.habitat },
        "scientificName" to { r -> r.taxonName() }, "vernacularName" to { r -> r.commonName }, "family" to { r -> r.taxonomy?.family },
        "individualCount" to { r -> r.individualCount }, "identificationStatus" to { r -> r.identificationStatus },
        "waterTemperature_C" to { r -> r.temperature }, "pH" to { r -> r.ph }, "dissolvedOxygen_mgL" to { r -> r.oxygen },
        "oxygenSaturation_pct" to { r -> r.oxygenSat }, "conductivity_uScm" to { r -> r.conductivity }, "tds_mgL" to { r -> r.tds },
        "secchi_m" to { r -> r.secchi }, "salinity_PSU" to { r -> r.salinity }, "depth_m" to { r -> r.depth },
        "airTemperature_C" to { r -> r.env?.airTemp }, "discharge_m3s" to { r -> r.env?.discharge }, "notes" to { r -> r.notes }
    )

    /** Tableur : séparateur point-virgule, virgule décimale et marque d'ordre d'octets (ouverture directe dans Excel en français). */
    fun csv(all: List<Report>): ExportResult {
        val records = all.filter { !it.isUrgence }
        if (records.isEmpty()) return ExportResult(null, "Aucune donnée à exporter.")
        fun cell(v: Any?): Any? = when (v) {
            is Double -> jsNum(v).replace('.', ',')
            is Int -> v.toString()
            else -> v
        }
        val body = toCsv(CSV_COLUMNS.map { it.first }, records.map { r -> CSV_COLUMNS.map { c -> cell(c.second(r)) } })
        val bytes = ("\uFEFF" + body).toByteArray(Charsets.UTF_8)
        return ExportResult(ExportFile("oubangui_smartpro_tableur_" + todayKey() + ".csv", "text/csv", bytes), records.size.toString() + " ligne(s) exportée(s). Les nombres utilisent la virgule décimale.")
    }

    /** Sauvegarde complète, compatible avec la sauvegarde JSON de la version HTML (photographies en URL de données). */
    fun json(all: List<Report>, photos: PhotoStore): ExportResult {
        if (all.isEmpty()) return ExportResult(null, "Aucune donnée à exporter.")
        val arr = JSONArray()
        all.forEach { arr.put(it.toJson(photos.toDataUrls(it.photos))) }
        return ExportResult(ExportFile("oubangui_smartpro_sauvegarde_" + todayKey() + ".json", "application/json", arr.toString(2).toByteArray(Charsets.UTF_8)), "${all.size} relevé(s) sauvegardé(s).")
    }
}

/** Libellé de saturation, utilisé dans les rapports. */
fun satText(v: Double?): String = fmt(v) + " %"
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/io/Exporters.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/io"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/io/Importer.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.io

import cf.oubangui.smartpro.core.fold
import cf.oubangui.smartpro.core.nowIso
import cf.oubangui.smartpro.core.uid
import cf.oubangui.smartpro.core.uuid
import cf.oubangui.smartpro.data.EnvSnapshot
import cf.oubangui.smartpro.data.PhotoStore
import cf.oubangui.smartpro.data.Report
import cf.oubangui.smartpro.data.Taxonomy
import cf.oubangui.smartpro.data.dataUrls
import cf.oubangui.smartpro.data.reportFromJson
import cf.oubangui.smartpro.data.sanitized
import cf.oubangui.smartpro.data.withMeasure
import cf.oubangui.smartpro.domain.MEASURES
import org.json.JSONArray
import org.json.JSONObject
import java.io.ByteArrayInputStream
import java.util.zip.ZipInputStream

class ImportException(val kind: String) : Exception(kind)

object Importer {
    const val MAX_FILE_BYTES = 40L * 1048576L
    private const val MAX_UNZIPPED = 60L * 1048576L

    // -------- CSV : délimiteur détecté (; , tabulation), champs entre guillemets, sauts de ligne dans les champs

    fun splitCsvRows(text: String, delimiter: Char): List<List<String>> {
        val rows = mutableListOf<List<String>>()
        var row = mutableListOf<String>()
        val cell = StringBuilder()
        var quoted = false
        var i = 0
        while (i < text.length) {
            val c = text[i]
            if (quoted) {
                if (c == '"') {
                    if (i + 1 < text.length && text[i + 1] == '"') { cell.append('"'); i++ } else quoted = false
                } else cell.append(c)
            } else when {
                c == '"' -> quoted = true
                c == delimiter -> { row.add(cell.toString()); cell.setLength(0) }
                c == '\n' || c == '\r' -> {
                    if (c == '\r' && i + 1 < text.length && text[i + 1] == '\n') i++
                    row.add(cell.toString()); cell.setLength(0)
                    if (!(row.size == 1 && row[0].isEmpty())) rows.add(row)
                    row = mutableListOf()
                }
                else -> cell.append(c)
            }
            i++
        }
        if (cell.isNotEmpty() || row.isNotEmpty()) {
            row.add(cell.toString())
            if (!(row.size == 1 && row[0].isEmpty())) rows.add(row)
        }
        return rows
    }

    fun csvToObjects(raw: String): List<Map<String, String>> {
        val clean = raw.removePrefix("\uFEFF")
        val first = clean.lineSequence().firstOrNull() ?: ""
        val delimiter = listOf(';', ',', '\t').maxByOrNull { d -> first.split(d).size } ?: ';'
        val rows = splitCsvRows(clean, delimiter)
        if (rows.size < 2) return emptyList()
        val headers = rows[0].map { it.trim() }
        return rows.drop(1).filter { it.size == headers.size }.map { cells ->
            val o = LinkedHashMap<String, String>()
            headers.forEachIndexed { i, h -> o[h] = unprotectCell(cells[i]) }
            o
        }
    }

    private fun num(v: String?): Double? {
        if (v == null) return null
        val t = v.trim().replace(',', '.')
        if (t.isEmpty()) return null
        val d = t.toDoubleOrNull() ?: return null
        return if (d.isFinite()) d else null
    }

    /** Équivalent de l'opérateur « ?? » : première colonne présente, même vide. */
    private fun pick(o: Map<String, String>, vararg keys: String): String? {
        for (k in keys) if (o.containsKey(k)) return o[k]
        return null
    }

    private fun txt(o: Map<String, String>, vararg keys: String): String {
        for (k in keys) { val v = o[k]; if (!v.isNullOrEmpty()) return v }
        return ""
    }

    fun recordFromRow(o: Map<String, String>, owner: String): Report {
        val name = (o["scientificName"] ?: "").trim()
        val parts = name.split(Regex("\\s+")).filter { it.isNotEmpty() }
        val temperature = num(pick(o, "waterTemperature_C", "waterTemperatureInCelsius", "temperature"))
        val status = (pick(o, "identificationVerificationStatus", "identificationStatus") ?: "").trim()
        val verified = Regex("^(verified|validatedbyhuman|validated|valid)$", RegexOption.IGNORE_CASE).matches(status)
        val air = num(o["airTemperature_C"])
        val flow = num(o["discharge_m3s"])
        val tax = if (parts.isNotEmpty()) Taxonomy(txt(o, "family"), parts[0], parts.getOrNull(1) ?: "") else null
        val report = Report(
            id = uid(),
            occurrenceID = txt(o, "occurrenceID").ifEmpty { uuid() },
            date = txt(o, "eventDate").ifEmpty { nowIso() },
            owner = owner,
            lat = num(o["decimalLatitude"]), lon = num(o["decimalLongitude"]), gpsAccuracy = num(o["coordinateUncertaintyInMeters"]),
            altitude = num(pick(o, "altitude_m", "minimumElevationInMeters")),
            locality = txt(o, "locality"), habitat = txt(o, "habitat"),
            commonName = txt(o, "vernacularName"),
            individualCount = num(o["individualCount"])?.toInt(),
            notes = txt(o, "eventRemarks", "occurrenceRemarks", "notes"),
            env = if (air != null || flow != null) EnvSnapshot(airTemp = air, discharge = flow) else null,
            temperature = temperature,
            ph = num(pick(o, "pH", "ph")),
            oxygen = num(pick(o, "dissolvedOxygen_mgL", "oxygen")),
            oxygenSat = num(o["oxygenSaturation_pct"]),
            conductivity = num(pick(o, "conductivity_uScm", "conductivity")),
            tds = num(pick(o, "tds_mgL", "tds")),
            secchi = num(pick(o, "secchi_m", "secchi")),
            salinity = num(pick(o, "salinity_PSU", "salinity")),
            depth = num(pick(o, "depth_m", "minimumDepthInMeters", "depthInMeters")),
            temperatureSource = if (temperature != null) "importé" else null,
            scientificName = name,
            authorship = txt(o, "scientificNameAuthorship"),
            taxonomy = tax,
            identificationStatus = if (verified) "verified" else if (name.isNotEmpty()) "proposed" else "pending",
            identifiedBy = txt(o, "identifiedBy"),
            scientificReport = txt(o, "identificationRemarks")
        )
        return report.sanitized()
    }

    private fun applyMeasures(rec: Report, list: List<Map<String, String>>): Report {
        var r = rec
        list.forEach { m ->
            val value = num(m["measurementValue"]) ?: return@forEach
            val label = fold(m["measurementType"])
            val spec = MEASURES.firstOrNull { x -> (x.type != null && m["measurementTypeID"] == x.type) || label == fold(x.label) }
            if (spec != null) r = r.withMeasure(spec.key, value)
            else if (label.contains("saturation")) r = r.copy(oxygenSat = value)
            else if (label.contains("debit")) r = r.copy(env = (r.env ?: EnvSnapshot()).copy(discharge = value))
            else if (Regex("temperature de l.air").containsMatchIn(label)) r = r.copy(env = (r.env ?: EnvSnapshot()).copy(airTemp = value))
        }
        return r
    }

    private fun readZip(bytes: ByteArray): Map<String, String> {
        val out = LinkedHashMap<String, String>()
        var total = 0L
        ZipInputStream(ByteArrayInputStream(bytes)).use { zip ->
            while (true) {
                val entry = zip.nextEntry ?: break
                if (entry.isDirectory) continue
                val buffer = java.io.ByteArrayOutputStream()
                val chunk = ByteArray(8192)
                while (true) {
                    val n = zip.read(chunk)
                    if (n < 0) break
                    total += n
                    if (total > MAX_UNZIPPED) throw ImportException("SIZE")
                    buffer.write(chunk, 0, n)
                }
                out[entry.name.substringAfterLast('/').lowercase()] = buffer.toString("UTF-8")
            }
        }
        return out
    }

    private fun parseDwcaZip(bytes: ByteArray, owner: String): List<Report> {
        val files = readZip(bytes)
        val events = csvToObjects(files["event.csv"] ?: "")
        val occurrences = csvToObjects(files["occurrence.csv"] ?: "")
        val emof = csvToObjects(files["extendedmeasurementorfact.csv"] ?: "")
        if (events.isEmpty() && occurrences.isEmpty()) throw ImportException("FORMAT")
        val measuresBy = HashMap<String, MutableList<Map<String, String>>>()
        emof.forEach { m ->
            val k = (m["eventID"] ?: "").ifEmpty { m["occurrenceID"] ?: "" }
            if (k.isNotEmpty()) measuresBy.getOrPut(k) { mutableListOf() }.add(m)
        }
        val out = mutableListOf<Report>()
        if (events.isNotEmpty()) {
            val byEvent = HashMap<String, MutableList<Map<String, String>>>()
            occurrences.forEach { o -> byEvent.getOrPut(o["eventID"] ?: "") { mutableListOf() }.add(o) }
            events.forEach { ev ->
                val eventId = ev["eventID"] ?: ""
                if (eventId.isEmpty()) return@forEach
                val matches: List<Map<String, String>?> = byEvent[eventId] ?: listOf(null)
                matches.forEach { oc ->
                    val row = LinkedHashMap<String, String>()
                    row.putAll(ev)
                    if (oc != null) row.putAll(oc)
                    row["occurrenceID"] = if (oc != null && !oc["occurrenceID"].isNullOrEmpty()) oc["occurrenceID"]!! else eventId.removePrefix("evt:")
                    out += applyMeasures(recordFromRow(row, owner), measuresBy[eventId] ?: emptyList())
                }
            }
        } else {
            occurrences.forEach { o -> out += applyMeasures(recordFromRow(o, owner), measuresBy[o["occurrenceID"] ?: ""] ?: emptyList()) }
        }
        return out
    }

    /** Lit un fichier importé : archive Darwin Core (.zip), CSV ou sauvegarde JSON (HTML ou native). */
    suspend fun parse(bytes: ByteArray, photos: PhotoStore, owner: String): List<Report> {
        if (bytes.size >= 4 && bytes[0] == 0x50.toByte() && bytes[1] == 0x4B.toByte()) return parseDwcaZip(bytes, owner)
        val text = String(bytes, Charsets.UTF_8).removePrefix("\uFEFF")
        if (Regex("^\\s*[\\[{]").containsMatchIn(text)) {
            val trimmed = text.trim()
            val array = if (trimmed.startsWith("[")) JSONArray(trimmed) else JSONArray().put(JSONObject(trimmed))
            val out = mutableListOf<Report>()
            for (i in 0 until array.length()) {
                val o = array.optJSONObject(i) ?: continue
                val names = mutableListOf<String>()
                for (url in o.dataUrls().take(3)) photos.fromDataUrl(url)?.let { names += it }
                out += reportFromJson(o, names, owner)
            }
            return out
        }
        val rows = csvToObjects(text)
        if (rows.isEmpty() || !(rows[0].containsKey("occurrenceID") || rows[0].containsKey("eventDate") || rows[0].containsKey("scientificName"))) {
            throw ImportException("FORMAT")
        }
        return rows.map { recordFromRow(it, owner) }
    }

    fun hasUsableDate(r: Report): Boolean = cf.oubangui.smartpro.core.parseInstant(r.date) != null
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/io/Importer.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/io"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/io/PdfExporter.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.io

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Typeface
import android.graphics.pdf.PdfDocument
import cf.oubangui.smartpro.core.fix
import cf.oubangui.smartpro.core.fmt
import cf.oubangui.smartpro.core.fmtDate
import cf.oubangui.smartpro.core.fmtDateMillis
import cf.oubangui.smartpro.core.isNum
import cf.oubangui.smartpro.core.todayKey
import cf.oubangui.smartpro.data.PhotoStore
import cf.oubangui.smartpro.data.Profile
import cf.oubangui.smartpro.data.Report
import cf.oubangui.smartpro.data.measure
import cf.oubangui.smartpro.data.taxonName
import cf.oubangui.smartpro.data.title
import cf.oubangui.smartpro.domain.LICENSES
import cf.oubangui.smartpro.domain.MEASURES
import cf.oubangui.smartpro.domain.qcFlag
import java.io.ByteArrayOutputStream
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sin

private sealed class PdfItem {
    object Rule : PdfItem()
    class Brand(val title: String, val sub: String) : PdfItem()
    class Heading(val text: String) : PdfItem()
    class Para(val text: String, val size: Float = 10f, val gray: Float = 0.1f) : PdfItem()
    class Record(val heading: String, val lines: List<String>, val image: String?) : PdfItem()
}

/** Mise en page A4 en deux passes : la première compte les pages, la seconde dessine (pied de page « Page i / N »). */
private class PdfPager(private val doc: PdfDocument?, private val photos: PhotoStore, private val total: Int, private val footerText: String) {
    val w = 595f
    val h = 842f
    val ml = 48f
    val mt = 62f
    val mb = 58f
    val cw = w - 2 * ml
    var pageNo = 0
        private set
    private var page: PdfDocument.Page? = null
    private var y = 0f

    private val normal = Paint(Paint.ANTI_ALIAS_FLAG).apply { typeface = Typeface.SANS_SERIF }
    private val bold = Paint(Paint.ANTI_ALIAS_FLAG).apply { typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD) }
    private val fill = Paint()

    private fun gray(g: Float): Int = Color.rgb((g * 255).roundToInt(), (g * 255).roundToInt(), (g * 255).roundToInt())

    private fun canvas() = page?.canvas

    private fun newPage() {
        closePage()
        pageNo++
        if (doc != null) page = doc.startPage(PdfDocument.PageInfo.Builder(w.toInt(), h.toInt(), pageNo).create())
        y = mt
    }

    private fun closePage() {
        val pg = page ?: return
        val c = pg.canvas
        fill.color = gray(0.85f)
        c.drawRect(ml, h - 44f, ml + cw, h - 43.5f, fill)
        normal.textSize = 8f
        normal.color = gray(0.4f)
        c.drawText(footerText, ml, h - 30f, normal)
        val label = "Page $pageNo / $total"
        c.drawText(label, w - ml - normal.measureText(label), h - 30f, normal)
        doc?.finishPage(pg)
        page = null
    }

    fun start() = newPage()

    fun finish() = closePage()

    private fun need(height: Float) {
        if (y + height > h - mb) newPage()
    }

    private fun text(str: String, x: Float, baseline: Float, size: Float, isBold: Boolean, g: Float) {
        val c = canvas() ?: return
        val p = if (isBold) bold else normal
        p.textSize = size
        p.color = gray(g)
        c.drawText(str, x, baseline, p)
    }

    private fun wrap(textIn: String, size: Float, isBold: Boolean, width: Float): List<String> {
        val p = if (isBold) bold else normal
        p.textSize = size
        val lines = mutableListOf<String>()
        textIn.replace(Regex("[\\u00A0\\u202F\\u2009]"), " ").split("\n").forEach { para ->
            var line = ""
            para.split(" ").filter { it.isNotEmpty() }.forEach { word ->
                var token = word
                while (p.measureText(token) > width) {
                    var cut = token.length - 1
                    while (cut > 1 && p.measureText(token.substring(0, cut)) > width) cut--
                    if (line.isNotEmpty()) { lines += line; line = "" }
                    lines += token.substring(0, cut)
                    token = token.substring(cut)
                }
                val candidate = if (line.isEmpty()) token else "$line $token"
                if (p.measureText(candidate) > width && line.isNotEmpty()) {
                    lines += line
                    line = token
                } else line = candidate
            }
            lines += line
        }
        return lines
    }

    private fun drawFlag(x: Float, top: Float, fw: Float, fh: Float) {
        val c = canvas() ?: return
        val s = fh / 4
        fun band(offset: Float, color: Int) { fill.color = color; c.drawRect(x, top + offset, x + fw, top + offset + s, fill) }
        band(0f, Color.rgb(0, 48, 130)); band(s, Color.WHITE); band(2 * s, Color.rgb(40, 151, 40)); band(3 * s, Color.rgb(255, 206, 0))
        fill.color = Color.rgb(210, 16, 52)
        c.drawRect(x + fw * 0.4167f, top, x + fw * 0.4167f + fw * 0.1667f, top + fh, fill)
        val outline = Paint().apply { style = Paint.Style.STROKE; strokeWidth = 0.6f; color = gray(0.6f) }
        c.drawRect(x, top, x + fw, top + fh, outline)
        val cx = x + fw * 0.2f
        val cy = top + s / 2
        val outer = s * 0.42f
        val inner = outer * 0.4f
        val star = Path()
        for (i in 0 until 10) {
            val a = -Math.PI / 2 + i * Math.PI / 5
            val rad = if (i % 2 == 1) inner else outer
            val px = cx + (rad * cos(a)).toFloat()
            val py = cy + (rad * sin(a)).toFloat()
            if (i == 0) star.moveTo(px, py) else star.lineTo(px, py)
        }
        star.close()
        fill.color = Color.rgb(255, 206, 0)
        c.drawPath(star, fill)
    }

    private fun imageSize(name: String): Pair<Int, Int>? {
        val f = photos.file(name)
        if (!f.exists()) return null
        val o = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(f.absolutePath, o)
        return if (o.outWidth > 0 && o.outHeight > 0) o.outWidth to o.outHeight else null
    }

    fun draw(item: PdfItem) {
        when (item) {
            is PdfItem.Brand -> {
                drawFlag(ml, y, 54f, 36f)
                text(item.title, ml + 68, y + 20, 20f, true, 0f)
                text(item.sub, ml + 68, y + 34, 10f, false, 0.3f)
                y += 52
            }
            is PdfItem.Rule -> {
                need(14f)
                fill.color = gray(0.75f)
                canvas()?.drawRect(ml, y + 4, ml + cw, y + 4.7f, fill)
                y += 14
            }
            is PdfItem.Heading -> {
                need(34f)
                y += 8
                text(item.text, ml, y + 12, 13f, true, 0f)
                y += 20
            }
            is PdfItem.Para -> wrap(item.text, item.size, false, cw).forEach { l ->
                need(item.size * 1.4f)
                text(l, ml, y + item.size, item.size, false, item.gray)
                y += item.size * 1.4f
            }
            is PdfItem.Record -> drawRecord(item)
        }
    }

    private fun drawRecord(item: PdfItem.Record) {
        val size = item.image?.let { imageSize(it) }
        val imgW = if (size != null) 96f else 0f
        val tw = cw - (if (imgW > 0) imgW + 14 else 0f)
        need(72f)
        val startPage = pageNo
        val top = y
        var imgH = 0f
        if (item.image != null && size != null) {
            imgH = min(imgW * size.second / size.first, 112f)
            val bmp: Bitmap? = if (doc != null) photos.decode(item.image, 400) else null
            if (bmp != null) {
                canvas()?.drawBitmap(bmp, null, RectF(w - ml - imgW, top, w - ml, top + imgH), Paint(Paint.FILTER_BITMAP_FLAG))
                bmp.recycle()
            }
        }
        wrap(item.heading, 12f, true, tw).forEach { l -> need(17f); text(l, ml, y + 12, 12f, true, 0f); y += 17 }
        item.lines.forEach { line ->
            wrap(line, 9.5f, false, tw).forEach { l -> need(13f); text(l, ml, y + 9.5f, 9.5f, false, 0.15f); y += 13 }
        }
        if (pageNo == startPage) y = kotlin.math.max(y, top + imgH)
        y += 6
        need(10f)
        fill.color = gray(0.88f)
        canvas()?.drawRect(ml, y, ml + cw, y + 0.5f, fill)
        y += 10
    }
}

object PdfExporter {
    private const val VERSION = "7.1"

    private fun items(records: List<Report>, p: Profile, email: String): List<PdfItem> {
        val days = records.map { it.date.take(10) }.filter { it.isNotEmpty() }.sorted()
        val licence = (LICENSES[p.license] ?: LICENSES.getValue("CC-BY")).first
        val out = mutableListOf<PdfItem>(
            PdfItem.Brand("Rapport de terrain", "Oubangui-SmartPro · République centrafricaine"),
            PdfItem.Para("Édité le " + fmtDateMillis(System.currentTimeMillis())),
            PdfItem.Para(listOf(p.name, p.institution, if (p.orcid.isNotEmpty()) "ORCID " + p.orcid else "").filter { it.isNotEmpty() }.joinToString(" · ").ifEmpty { email }),
            PdfItem.Para(
                records.size.toString() + " relevé(s)" +
                    (if (days.isNotEmpty()) " du " + fmtDate(days.first(), false) + " au " + fmtDate(days.last(), false) else "") +
                    " · licence " + licence + "."
            ),
            PdfItem.Rule
        )
        var imageBudget = 40
        records.forEachIndexed { i, r ->
            val lines = mutableListOf("Date : " + fmtDate(r.date))
            val name = r.taxonName()
            if (name.isNotEmpty()) {
                lines += "Nom scientifique : " + name + (if (r.authorship.isNotEmpty()) " " + r.authorship else "") +
                    " (" + (if (r.identificationStatus == "verified") "vérifié" else "à vérifier") + ")"
            }
            if (r.locality.isNotEmpty() || r.habitat.isNotEmpty()) lines += "Station : " + listOf(r.locality, r.habitat).filter { it.isNotEmpty() }.joinToString(", ")
            if (r.lat != null && r.lon != null) {
                lines += "Coordonnées (WGS84) : " + fix(r.lat, 5) + ", " + fix(r.lon, 5) +
                    (if (isNum(r.gpsAccuracy) && r.gpsAccuracy!! >= 1) " (± " + r.gpsAccuracy.roundToInt() + " m)" else "")
            }
            if (isNum(r.altitude)) lines += "Altitude : " + fmt(r.altitude, 0) + " m"
            if (r.individualCount != null && r.individualCount > 0) lines += "Individus : " + r.individualCount
            MEASURES.forEach { m ->
                val v = r.measure(m.key)
                if (isNum(v)) lines += m.label + " : " + fmt(v, 2) + (if (m.unit.isNotEmpty()) " " + m.unit else "") + " [QC " + qcFlag(m, v) + "]"
            }
            if (isNum(r.oxygenSat)) lines += "Saturation en oxygène : " + fmt(r.oxygenSat) + " %"
            if (r.env != null && isNum(r.env.discharge)) lines += "Débit modélisé : " + fmt(r.env.discharge, 0) + " m³/s"
            val body = listOf(r.scientificReport.ifEmpty { r.reportText }, r.notes).filter { it.isNotEmpty() }.joinToString("\n")
            if (body.isNotEmpty()) lines += "Notes : $body"
            var image: String? = null
            if (imageBudget > 0 && r.photos.isNotEmpty()) { image = r.photos.first(); imageBudget-- }
            out += PdfItem.Record((i + 1).toString() + ". " + r.title(), lines, image)
        }
        out += PdfItem.Heading("Notes méthodologiques")
        out += PdfItem.Para(
            "Indicateurs de contrôle qualité (QC), inspirés de QARTOD : 1 acceptable, 3 suspect, 4 rejeté, 9 manquant. Les seuils sont des garde-fous de saisie. " +
                "La saturation en oxygène est calculée selon Benson et Krause. Les identifications « à vérifier » proviennent d’une saisie ou d’une analyse automatisée non validée par un spécialiste." +
                (if (imageBudget == 0) " Seules les 40 premières photographies sont reproduites." else ""),
            9f
        )
        return out
    }

    fun build(records: List<Report>, p: Profile, email: String, photos: PhotoStore): ExportResult {
        if (records.isEmpty()) return ExportResult(null, "Aucune donnée à exporter.")
        val list = items(records, p, email)
        val footer = "Oubangui-SmartPro $VERSION · Rapport du " + fmtDateMillis(System.currentTimeMillis(), false)
        // Passe 1 : comptage des pages.
        val counter = PdfPager(null, photos, 0, footer)
        counter.start()
        list.forEach { counter.draw(it) }
        val total = counter.pageNo
        // Passe 2 : dessin.
        val doc = PdfDocument()
        val bytes = try {
            val pager = PdfPager(doc, photos, total, footer)
            pager.start()
            list.forEach { pager.draw(it) }
            pager.finish()
            val out = ByteArrayOutputStream()
            doc.writeTo(out)
            out.toByteArray()
        } finally {
            doc.close()
        }
        val file = ExportFile("oubangui_smartpro_rapport_" + todayKey() + ".pdf", "application/pdf", bytes)
        return ExportResult(file, "Rapport PDF de ${records.size} relevé(s), $total page(s).")
    }
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/io/PdfExporter.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/io"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/io/QrShare.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.io

import android.graphics.Bitmap
import android.graphics.Color
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageProxy
import cf.oubangui.smartpro.core.isNum
import cf.oubangui.smartpro.data.Report
import cf.oubangui.smartpro.data.measure
import cf.oubangui.smartpro.data.reportFromJson
import cf.oubangui.smartpro.data.taxonName
import cf.oubangui.smartpro.domain.MEASURES
import com.google.zxing.BarcodeFormat
import com.google.zxing.BinaryBitmap
import com.google.zxing.DecodeHintType
import com.google.zxing.EncodeHintType
import com.google.zxing.MultiFormatReader
import com.google.zxing.PlanarYUVLuminanceSource
import com.google.zxing.common.HybridBinarizer
import com.google.zxing.qrcode.QRCodeWriter
import com.google.zxing.qrcode.decoder.ErrorCorrectionLevel
import org.json.JSONObject

/** Partage d'un relevé entre appareils : QR Code « oubangui-report-v1 » (mêmes clés que la version HTML). */
object QrShare {
    const val TYPE = "oubangui-report-v1"

    private fun payload(r: Report, notesLength: Int): String {
        val o = JSONObject()
        o.put("_type", TYPE)
        o.put("occurrenceID", r.occurrenceID)
        o.put("date", r.date)
        o.put("type", r.type)
        o.put("commonName", r.commonName)
        o.put("scientificName", r.taxonName())
        val t = r.taxonomy
        o.put("taxonomy", if (t != null) JSONObject().put("family", t.family ?: "").put("genus", t.genus ?: "").put("species", t.species ?: "") else JSONObject.NULL)
        o.put("lat", r.lat ?: JSONObject.NULL)
        o.put("lon", r.lon ?: JSONObject.NULL)
        o.put("gpsAccuracy", r.gpsAccuracy ?: JSONObject.NULL)
        o.put("locality", r.locality.take(80))
        o.put("individualCount", r.individualCount ?: JSONObject.NULL)
        o.put("aphiaID", r.aphiaID ?: JSONObject.NULL)
        MEASURES.forEach { m -> val v = r.measure(m.key); if (isNum(v)) o.put(m.key, v) }
        o.put("notes", r.notes.ifEmpty { r.reportText }.take(notesLength))
        return o.toString()
    }

    /** Essaie des notes de 220, 80 puis 0 caractères pour que le relevé tienne dans un QR Code de correction L. */
    fun bitmap(r: Report, size: Int = 640): Bitmap? {
        for (length in intArrayOf(220, 80, 0)) {
            try {
                val hints = mapOf(
                    EncodeHintType.ERROR_CORRECTION to ErrorCorrectionLevel.L,
                    EncodeHintType.CHARACTER_SET to "UTF-8",
                    EncodeHintType.MARGIN to 2
                )
                val matrix = QRCodeWriter().encode(payload(r, length), BarcodeFormat.QR_CODE, size, size, hints)
                val pixels = IntArray(size * size)
                for (y in 0 until size) for (x in 0 until size) pixels[y * size + x] = if (matrix[x, y]) Color.BLACK else Color.WHITE
                return Bitmap.createBitmap(pixels, size, size, Bitmap.Config.ARGB_8888)
            } catch (e: Exception) {
                // Contenu trop volumineux : on réessaie avec moins de notes.
            }
        }
        return null
    }

    /** Relevé reçu par QR Code, ou null si ce n'est pas un QR Oubangui-SmartPro. */
    fun parse(text: String, owner: String): Report? {
        val o = try { JSONObject(text) } catch (e: Exception) { return null }
        if (o.optString("_type") != TYPE) return null
        val r = reportFromJson(o, emptyList(), owner)
        return r.copy(
            temperatureSource = "reçu par QR Code",
            species = r.commonName.ifBlank { r.scientificName },
            priority = r.type == "urgence",
            synced = false
        )
    }
}

/** Analyseur CameraX : décode un QR Code à partir du plan de luminance de chaque image. */
class QrAnalyzer(private val onText: (String) -> Unit) : ImageAnalysis.Analyzer {
    private val reader = MultiFormatReader().apply {
        setHints(mapOf(DecodeHintType.POSSIBLE_FORMATS to listOf(BarcodeFormat.QR_CODE), DecodeHintType.TRY_HARDER to true))
    }

    override fun analyze(image: ImageProxy) {
        try {
            val plane = image.planes[0]
            val buffer = plane.buffer
            val data = ByteArray(buffer.remaining())
            buffer.get(data)
            val source = PlanarYUVLuminanceSource(data, plane.rowStride, image.height, 0, 0, image.width, image.height, false)
            val result = reader.decodeWithState(BinaryBitmap(HybridBinarizer(source)))
            onText(result.text)
        } catch (e: Exception) {
            // Aucun QR Code dans cette image.
        } finally {
            reader.reset()
            image.close()
        }
    }
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/io/QrShare.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/net"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/net/Http.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.net

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONArray
import org.json.JSONObject
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL

/** Erreur HTTP : status 0 = réseau injoignable ou délai dépassé. */
class HttpException(val status: Int, message: String) : Exception(message)

/** Aucun serveur d'institution n'est configuré (mode autonome). */
class ServiceUnavailable : Exception("SERVICE_UNAVAILABLE")

object Http {
    /** Requête JSON : renvoie un JSONObject, un JSONArray ou null (204 ou corps vide). */
    suspend fun request(
        url: String,
        method: String = "GET",
        body: String? = null,
        headers: Map<String, String> = emptyMap(),
        timeoutMs: Int = 15000
    ): Any? = withContext(Dispatchers.IO) {
        try {
            val conn = URL(url).openConnection() as HttpURLConnection
            try {
                conn.requestMethod = method
                conn.connectTimeout = timeoutMs
                conn.readTimeout = timeoutMs
                conn.setRequestProperty("Accept", "application/json")
                for ((k, v) in headers) conn.setRequestProperty(k, v)
                if (body != null) {
                    conn.doOutput = true
                    conn.setRequestProperty("Content-Type", "application/json; charset=utf-8")
                    conn.outputStream.use { it.write(body.toByteArray(Charsets.UTF_8)) }
                }
                val code = conn.responseCode
                if (code == 204) return@withContext null
                val stream = if (code in 200..299) conn.inputStream else conn.errorStream
                val text = stream?.bufferedReader(Charsets.UTF_8)?.use { it.readText() } ?: ""
                val parsed = parse(text)
                if (code !in 200..299) {
                    val msg = (parsed as? JSONObject)?.optString("error").orEmpty()
                    throw HttpException(code, msg.ifBlank { "Erreur $code" })
                }
                parsed
            } finally {
                conn.disconnect()
            }
        } catch (e: HttpException) {
            throw e
        } catch (e: IOException) {
            throw HttpException(0, e.message ?: "IO")
        }
    }

    private fun parse(text: String): Any? {
        val t = text.trim()
        return try {
            when {
                t.startsWith("{") -> JSONObject(t)
                t.startsWith("[") -> JSONArray(t)
                else -> null
            }
        } catch (e: Exception) {
            null
        }
    }

    suspend fun getJson(url: String, timeoutMs: Int = 15000): Any? = request(url, "GET", null, emptyMap(), timeoutMs)
}

fun serviceErrorMessage(e: Throwable): String = when {
    e is ServiceUnavailable -> "Aucun serveur n’est connecté."
    e is HttpException && e.status == 401 -> "Session serveur expirée : fermez la session puis reconnectez-vous."
    e is HttpException && e.status > 0 -> e.message ?: "Erreur du serveur."
    else -> "Serveur injoignable. Vérifiez la connexion, puis réessayez."
}

val Throwable.httpStatus: Int get() = (this as? HttpException)?.status ?: 0
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/net/Http.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/net"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/net/Services.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.net

import cf.oubangui.smartpro.core.fix
import cf.oubangui.smartpro.core.isNum
import cf.oubangui.smartpro.core.stripTags
import cf.oubangui.smartpro.data.AppPrefs
import cf.oubangui.smartpro.data.EnvData
import cf.oubangui.smartpro.domain.IUCN_LABELS
import cf.oubangui.smartpro.domain.RANKS_FR
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import org.json.JSONArray
import org.json.JSONObject
import java.net.URLEncoder
import java.time.Instant

object Endpoints {
    const val WEATHER = "https://api.open-meteo.com/v1/forecast"
    const val FLOOD = "https://flood-api.open-meteo.com/v1/flood"
    const val MARINE = "https://marine-api.open-meteo.com/v1/marine"
    const val WORMS = "https://www.marinespecies.org/rest"
    const val GBIF = "https://api.gbif.org/v1"
    const val CROSSREF = "https://api.crossref.org/works"
    const val BANGUI_LAT = 4.36
    const val BANGUI_LON = 18.56
    const val BANGUI_LABEL = "Oubangui à Bangui"
    const val RADAR_RADIUS_KM = 5
}

private fun enc(s: String): String = URLEncoder.encode(s, "UTF-8")

private fun JSONObject.numOrNull(key: String): Double? =
    if (has(key) && !isNull(key)) optDouble(key).takeIf { isNum(it) } else null

private fun JSONObject.textOrEmpty(key: String): String = if (has(key) && !isNull(key)) optString(key, "") else ""

// ------------------------------------------------------------------ Conditions du site

object EnvironmentService {
    class Unavailable : Exception("ENV_UNAVAILABLE")

    private fun localDateKey(offsetSeconds: Long): String = Instant.now().plusSeconds(offsetSeconds).toString().substring(0, 10)

    /** Météo, débit modélisé (GloFAS) et température de mer, via Open-Meteo (CC BY 4.0). */
    suspend fun fetch(lat: Double, lon: Double, label: String): EnvData = coroutineScope {
        val at = "latitude=" + fix(lat, 4) + "&longitude=" + fix(lon, 4)
        val weather = async {
            runCatching {
                Http.getJson(Endpoints.WEATHER + "?" + at + "&current=temperature_2m,relative_humidity_2m,precipitation,surface_pressure,wind_speed_10m&timezone=auto") as? JSONObject
            }
        }
        val flood = async {
            runCatching { Http.getJson(Endpoints.FLOOD + "?" + at + "&daily=river_discharge&past_days=30&forecast_days=14") as? JSONObject }
        }
        val marine = async {
            runCatching { Http.getJson(Endpoints.MARINE + "?" + at + "&current=sea_surface_temperature&timezone=auto") as? JSONObject }
        }
        val w = weather.await()
        val f = flood.await()
        val m = marine.await()
        if (w.isFailure && f.isFailure) throw Unavailable()
        val wj = w.getOrNull()
        val today = localDateKey(wj?.optLong("utc_offset_seconds", 0L) ?: 0L)
        var env = EnvData(lat = lat, lon = lon, label = label, fetched = System.currentTimeMillis(), today = today)
        val cur = wj?.optJSONObject("current")
        if (cur != null) {
            env = env.copy(
                airTemp = cur.numOrNull("temperature_2m"),
                humidity = cur.numOrNull("relative_humidity_2m"),
                precipitation = cur.numOrNull("precipitation"),
                pressure = cur.numOrNull("surface_pressure"),
                wind = cur.numOrNull("wind_speed_10m"),
                elevation = wj?.numOrNull("elevation")
            )
        }
        val daily = f.getOrNull()?.optJSONObject("daily")
        if (daily != null) {
            val times = daily.optJSONArray("time") ?: JSONArray()
            val values = daily.optJSONArray("river_discharge") ?: JSONArray()
            val series = mutableListOf<Pair<String, Double>>()
            for (i in 0 until times.length()) {
                if (i < values.length() && !values.isNull(i)) {
                    val v = values.optDouble(i)
                    if (isNum(v)) series += times.optString(i) to v
                }
            }
            env = env.copy(series = series)
            val past = series.filter { it.first <= today }
            if (past.isNotEmpty()) env = env.copy(discharge = past.last().second)
        }
        val sea = m.getOrNull()?.optJSONObject("current")?.numOrNull("sea_surface_temperature")
        if (sea != null) env = env.copy(seaTemp = sea)
        env
    }
}

// ------------------------------------------------------------------ Registres scientifiques

data class TaxonInfo(
    val found: Boolean,
    val query: String,
    val name: String = "",
    val authorship: String = "",
    val rank: String = "",
    val synonym: Boolean = false,
    val fuzzy: Boolean = false,
    val aphiaID: Long? = null,
    val gbifKey: Long? = null,
    val classification: Map<String, String> = emptyMap(),
    val habitats: List<String> = emptyList(),
    val iucn: String? = null,
    val countCF: Long? = null,
    val countAll: Long? = null
)

data class Publication(val title: String, val doi: String, val authors: String, val year: Int?, val journal: String)

class RegistriesUnavailable : Exception("REGISTRIES_UNAVAILABLE")

class RegistryService(private val prefs: AppPrefs) {

    private fun firstNonBlank(vararg v: String?): String = v.firstOrNull { !it.isNullOrBlank() }.orEmpty()

    /** WoRMS (marine_only=false : indispensable pour les espèces d'eau douce) puis GBIF, UICN et occurrences. */
    suspend fun lookupTaxon(name: String): TaxonInfo = coroutineScope {
        val clean = name.trim().replace(Regex("\\s+"), " ")
        val wormsJob = async {
            runCatching { Http.getJson(Endpoints.WORMS + "/AphiaRecordsByName/" + enc(clean) + "?like=false&marine_only=false") }
        }
        val gbifJob = async { runCatching { Http.getJson(Endpoints.GBIF + "/species/match?name=" + enc(clean)) as? JSONObject } }
        val worms = wormsJob.await()
        val gbif = gbifJob.await()
        if (worms.isFailure && gbif.isFailure) throw RegistriesUnavailable()

        val arr = worms.getOrNull() as? JSONArray
        val w: JSONObject? = if (arr != null && arr.length() > 0) {
            val list = (0 until arr.length()).mapNotNull { arr.optJSONObject(it) }
            list.firstOrNull { rec -> rec.optString("status") == "accepted" } ?: list.firstOrNull()
        } else null
        val g0 = gbif.getOrNull()
        val g: JSONObject? = when {
            g0 == null -> null
            g0.optString("matchType") == "NONE" -> null
            g0.optString("matchType") == "HIGHERRANK" && clean.contains(' ') -> null
            else -> g0
        }
        if (w == null && g == null) return@coroutineScope TaxonInfo(found = false, query = clean)

        val canonical = g?.textOrEmpty("canonicalName").orEmpty()
        val gSci = g?.textOrEmpty("scientificName").orEmpty()
        val resName = firstNonBlank(w?.textOrEmpty("valid_name"), w?.textOrEmpty("scientificname"), g?.textOrEmpty("species"), canonical)
        val authorship = firstNonBlank(
            w?.textOrEmpty("valid_authority"), w?.textOrEmpty("authority"),
            if (gSci.isNotEmpty() && canonical.isNotEmpty()) gSci.replace(canonical, "").trim() else ""
        )
        val rank = firstNonBlank(w?.textOrEmpty("rank"), g?.textOrEmpty("rank")).lowercase()
        val wValid = w?.textOrEmpty("valid_name").orEmpty()
        val synonym = (wValid.isNotEmpty() && wValid != w?.textOrEmpty("scientificname")) || g?.textOrEmpty("status") == "SYNONYM"
        val fuzzy = g != null && g.optString("matchType") == "FUZZY" && w == null
        val aphia: Long? = if (w != null) {
            val v = w.optLong("valid_AphiaID", 0L).takeIf { it > 0 } ?: w.optLong("AphiaID", 0L)
            v.takeIf { it > 0 }
        } else null
        val gbifKey: Long? = if (g != null) {
            val v = g.optLong("speciesKey", 0L).takeIf { it > 0 } ?: g.optLong("usageKey", 0L)
            v.takeIf { it > 0 }
        } else null
        val classification = LinkedHashMap<String, String>()
        RANKS_FR.forEach { (k, _) -> classification[k] = firstNonBlank(w?.textOrEmpty(k), g?.textOrEmpty(k)) }
        val habitats = mutableListOf<String>()
        if (w != null) {
            listOf("isFreshwater" to "Eau douce", "isBrackish" to "Eau saumâtre", "isMarine" to "Marin", "isTerrestrial" to "Terrestre").forEach { (k, label) ->
                if (w.optInt(k, 0) == 1) habitats += label
            }
        }
        var iucn: String? = null
        var countCF: Long? = null
        var countAll: Long? = null
        if (gbifKey != null) {
            val occ = Endpoints.GBIF + "/occurrence/search?limit=0&taxonKey=" + gbifKey
            val iucnJob = async { runCatching { Http.getJson(Endpoints.GBIF + "/species/" + gbifKey + "/iucnRedListCategory") as? JSONObject } }
            val cfJob = async { runCatching { Http.getJson("$occ&country=CF") as? JSONObject } }
            val allJob = async { runCatching { Http.getJson(occ) as? JSONObject } }
            val code = iucnJob.await().getOrNull()?.optString("code").orEmpty()
            if (IUCN_LABELS.containsKey(code)) iucn = code
            cfJob.await().getOrNull()?.let { if (it.has("count")) countCF = it.optLong("count") }
            allJob.await().getOrNull()?.let { if (it.has("count")) countAll = it.optLong("count") }
        }
        TaxonInfo(true, clean, resName, authorship, rank, synonym, fuzzy, aphia, gbifKey, classification, habitats, iucn, countCF, countAll)
    }

    /** Littérature scientifique référencée par Crossref (six résultats classés par pertinence). */
    suspend fun searchLiterature(query: String): List<Publication> {
        val mail = prefs.config.crossrefMailto
        val url = Endpoints.CROSSREF + "?rows=6&select=title,DOI,author,issued,container-title" +
            (if (mail.isNotEmpty()) "&mailto=" + enc(mail) else "") + "&query.bibliographic=" + enc(query)
        val data = Http.getJson(url, 25000) as? JSONObject ?: return emptyList()
        val items = data.optJSONObject("message")?.optJSONArray("items") ?: return emptyList()
        val out = mutableListOf<Publication>()
        for (i in 0 until items.length()) {
            val item = items.optJSONObject(i) ?: continue
            val title = item.optJSONArray("title")?.optString(0).orEmpty()
            val doi = item.optString("DOI")
            if (title.isBlank() || doi.isBlank()) continue
            val au = item.optJSONArray("author")
            val names = mutableListOf<String>()
            if (au != null) for (j in 0 until au.length()) {
                val a = au.optJSONObject(j) ?: continue
                val n = firstNonBlank(a.optString("family"), a.optString("name"))
                if (n.isNotEmpty()) names += n
            }
            val authors = names.take(3).joinToString(", ") + if (names.size > 3) " et al." else ""
            val year = item.optJSONObject("issued")?.optJSONArray("date-parts")?.optJSONArray(0)?.optInt(0, 0)?.takeIf { y -> y > 0 }
            val journal = item.optJSONArray("container-title")?.optString(0).orEmpty()
            out += Publication(stripTags(title), doi, authors, year, journal)
        }
        return out
    }
}

// ------------------------------------------------------------------ Serveur de l'institution (facultatif)

class InstitutionApi(private val prefs: AppPrefs) {
    val enabled: Boolean get() = prefs.config.serviceEnabled

    private suspend fun call(path: String, body: JSONObject?, timeoutMs: Int = 60000): Any? {
        if (!enabled) throw ServiceUnavailable()
        val headers = HashMap<String, String>()
        val token = prefs.token
        if (token.isNotEmpty()) headers["Authorization"] = "Bearer $token"
        val url = prefs.config.serviceUrl.trimEnd('/') + path
        return if (body != null) Http.request(url, "POST", body.toString(), headers, timeoutMs)
        else Http.request(url, "GET", null, headers, timeoutMs)
    }

    suspend fun health(): JSONObject = (call("/v1/health", null, 8000) as? JSONObject) ?: JSONObject()

    suspend fun login(email: String, password: String): String? =
        (call("/v1/auth/login", JSONObject().put("email", email).put("password", password), 20000) as? JSONObject)?.optString("token")

    suspend fun register(email: String, password: String): String? =
        (call("/v1/auth/register", JSONObject().put("email", email).put("password", password), 20000) as? JSONObject)?.optString("token")

    /** Révoque la session côté serveur avec le jeton qui vient d'être retiré de la mémoire. */
    suspend fun logoutWith(token: String) {
        if (!enabled || token.isEmpty()) return
        Http.request(prefs.config.serviceUrl.trimEnd('/') + "/v1/auth/logout", "POST", "{}", mapOf("Authorization" to "Bearer $token"), 8000)
    }

    suspend fun identify(photos: List<String>, field: JSONObject): JSONObject =
        (call("/v1/identify", JSONObject().put("photos", JSONArray(photos)).put("field", field), 90000) as? JSONObject) ?: JSONObject()

    suspend fun ask(question: String, history: JSONArray, context: JSONArray?): JSONObject {
        val body = JSONObject().put("question", question).put("history", history)
        if (context != null) body.put("context", context)
        return (call("/v1/ask", body, 90000) as? JSONObject) ?: JSONObject()
    }

    suspend fun transcribe(mime: String, dataBase64: String): String =
        ((call("/v1/transcribe", JSONObject().put("mime", mime).put("data", dataBase64), 60000) as? JSONObject)?.optString("text")).orEmpty()

    suspend fun compare(a: JSONObject, b: JSONObject): JSONObject =
        (call("/v1/compare", JSONObject().put("a", a).put("b", b), 90000) as? JSONObject) ?: JSONObject()

    suspend fun nearby(lat: Double, lon: Double, km: Int): JSONArray {
        val o = call("/v1/nearby?lat=" + fix(lat, 4) + "&lon=" + fix(lon, 4) + "&km=" + km, null, 60000) as? JSONObject
        return o?.optJSONArray("items") ?: JSONArray()
    }

    suspend fun observations(records: JSONArray): JSONObject =
        (call("/v1/observations", JSONObject().put("records", records), 90000) as? JSONObject) ?: JSONObject()

    suspend fun feedback(messages: JSONArray) { call("/v1/feedback", JSONObject().put("messages", messages), 60000) }
}

/** Relais d'assistance : transmet les messages à une boîte de réception sans jamais exposer l'adresse de réception. */
object FeedbackRelay {
    suspend fun send(url: String, messages: org.json.JSONArray) {
        val body = org.json.JSONObject()
            .put("application", "Oubangui-SmartPro")
            .put("version", cf.oubangui.smartpro.BuildConfig.VERSION_NAME)
            .put("messages", messages)
        Http.request(url, "POST", body.toString(), emptyMap(), 30000)
    }
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/net/Services.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/ui"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/ui/Components.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.ui

import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.selection.selectable
import androidx.compose.ui.geometry.RoundRect
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.MutableTransitionState
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.animateIntAsState
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.snap
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.slideInVertically
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.FlowRowScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Checkbox
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.IconButton
import androidx.compose.material3.LocalContentColor
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.clipPath
import androidx.compose.ui.graphics.drawscope.clipRect
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.graphics.vector.PathParser
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.input.VisualTransformation
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LifecycleEventEffect
import cf.oubangui.smartpro.OubanguiApp
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlin.math.PI
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/** Faux à la première composition, vrai juste après : permet d'animer l'arrivée des valeurs (jauges, barres, compteurs). */
@Composable
fun rememberArmed(): Boolean {
    var armed by remember { mutableStateOf(false) }
    LaunchedEffect(Unit) { armed = true }
    return armed
}

// ------------------------------------------------------------------ Pictogrammes

@Composable
fun Ico(name: String, modifier: Modifier = Modifier, tint: Color = LocalContentColor.current, size: Dp = 22.dp) {
    val paths = remember(name) { (ICON_PATHS[name] ?: emptyList()).map { PathParser().parsePathString(it).toPath() } }
    val strokeWidth = if (name == "more") 3.4f else 1.8f
    Canvas(modifier.size(size)) {
        val s = this.size.minDimension / 24f
        scale(s, s, pivot = Offset.Zero) {
            paths.forEach { drawPath(it, tint, style = Stroke(width = strokeWidth, cap = StrokeCap.Round, join = StrokeJoin.Round)) }
        }
    }
}

private const val DROP_PATH = "M256 104c-52 70-92 118-92 170a92 92 0 0 0 184 0c0-52-40-100-92-170z"
private const val WAVE_ONE = "M96 332c40-30 80-30 120 0s80 30 120 0 60-22 80-10v60c-20-12-40-12-80 10s-80 22-120 0-80-22-120 0z"
private const val WAVE_TWO = "M96 380c40-30 80-30 120 0s80 30 120 0 60-22 80-10v62H96z"

private const val DROP_SMALL = "M256 98c-18.72 25.2-33.12 42.48-33.12 61.2a33.12 33.12 0 0 0 66.24 0c0-18.72-14.4-36-33.12-61.2z"

private fun starPath(cx: Float, cy: Float, outer: Float): Path {
    val p = Path()
    for (i in 0 until 10) {
        val a = -PI / 2 + i * PI / 5
        val r = if (i % 2 == 1) outer * 0.4f else outer
        val px = cx + (r * kotlin.math.cos(a)).toFloat()
        val py = cy + (r * sin(a)).toFloat()
        if (i == 0) p.moveTo(px, py) else p.lineTo(px, py)
    }
    p.close()
    return p
}

/** Emblème : goutte d'eau au-dessus du drapeau de la République centrafricaine (repère 512 × 512). */
private fun DrawScope.drawEmblem(drop: Path) {
    val fx = 139f
    val fy = 206f
    val fw = 234f
    val fh = 156f
    val band = fh / 4
    val shape = Path().apply { addRoundRect(RoundRect(fx, fy, fx + fw, fy + fh, CornerRadius(14f))) }
    clipPath(shape) {
        drawRect(Color(0xFF003082), Offset(fx, fy), Size(fw, band))
        drawRect(Color.White, Offset(fx, fy + band), Size(fw, band))
        drawRect(Color(0xFF289728), Offset(fx, fy + 2 * band), Size(fw, band))
        drawRect(Color(0xFFFFCE00), Offset(fx, fy + 3 * band), Size(fw, band))
        drawRect(Color(0xFFD21034), Offset(fx + fw * 0.4167f, fy), Size(fw * 0.1667f, fh))
        drawPath(starPath(fx + fw * 0.2f, fy + band / 2, band * 0.42f), Color(0xFFFFCE00))
    }
    drawPath(shape, Color.White.copy(alpha = 0.9f), style = Stroke(3f))
    drawPath(drop, Color.White)
}

/** Logo : goutte d'eau et drapeau de la République centrafricaine (décoratif, le nom de l'application est lu à côté). */
@Composable
fun BrandMark(size: Dp = 56.dp, modifier: Modifier = Modifier, framed: Boolean = true) {
    val drop = remember { PathParser().parsePathString(DROP_SMALL).toPath() }
    Canvas(modifier.size(size).clip(RoundedCornerShape(size * 0.24f)).clearAndSetSemantics { }) {
        val s = this.size.minDimension / 512f
        scale(s, s, pivot = Offset.Zero) {
            if (framed) drawRect(Brush.verticalGradient(listOf(Color(0xFF0D5C8C), Color(0xFF083A63)), 0f, 512f), size = Size(512f, 512f))
            scale(1.5f, pivot = Offset(256f, 230f)) { drawEmblem(drop) }
        }
    }
}

/** Drapeau centrafricain (bandes, bande rouge verticale, étoile). */
@Composable
fun FlagMark(modifier: Modifier = Modifier, width: Dp = 36.dp) {
    Canvas(modifier.size(width, width * 2 / 3).semantics { contentDescription = "Drapeau de la République centrafricaine" }) {
        val w = size.width
        val h = size.height
        val band = h / 4
        drawRect(Color(0xFF003082), Offset(0f, 0f), Size(w, band))
        drawRect(Color.White, Offset(0f, band), Size(w, band))
        drawRect(Color(0xFF289728), Offset(0f, 2 * band), Size(w, band))
        drawRect(Color(0xFFFFCE00), Offset(0f, 3 * band), Size(w, band))
        drawRect(Color(0xFFD21034), Offset(w * 0.4167f, 0f), Size(w * 0.1667f, h))
        val star = Path()
        val cx = w * 0.2f
        val cy = band / 2
        val outer = band * 0.42f
        for (i in 0 until 10) {
            val a = -PI / 2 + i * PI / 5
            val r = if (i % 2 == 1) outer * 0.4f else outer
            val px = cx + (r * kotlin.math.cos(a)).toFloat()
            val py = cy + (r * sin(a)).toFloat()
            if (i == 0) star.moveTo(px, py) else star.lineTo(px, py)
        }
        star.close()
        drawPath(star, Color(0xFFFFCE00))
    }
}

// ------------------------------------------------------------------ Fond « océan »

/** Fond uni et sobre, avec un filet aux couleurs du drapeau centrafricain en haut de l'écran. */
@Composable
fun OceanBackground(modifier: Modifier = Modifier) {
    val bg = MaterialTheme.colorScheme.background
    Canvas(modifier.fillMaxSize()) {
        drawRect(bg)
        val h = 3.dp.toPx()
        val w = size.width / 4
        listOf(Color(0xFF003082), Color.White, Color(0xFF289728), Color(0xFFFFCE00)).forEachIndexed { i, col ->
            drawRect(col, Offset(w * i, 0f), Size(w + 1f, h))
        }
    }
}

// ------------------------------------------------------------------ Matières : verre et glace

@Composable
fun Glass(
    modifier: Modifier = Modifier,
    strong: Boolean = false,
    shape: Shape = RoundedCornerShape(14.dp),
    tint: Color? = null,
    padding: Dp = 16.dp,
    onClick: (() -> Unit)? = null,
    content: @Composable ColumnScope.() -> Unit
) {
    val c = LocalAppColors.current
    val fill = if (strong) c.glassFillStrong else c.glassFill
    var m = modifier
        .clip(shape)
        .background(fill)
    if (tint != null) m = m.background(tint.copy(alpha = 0.08f))
    m = m.border(1.dp, c.glassEdge, shape)
    if (onClick != null) m = m.clickable(role = Role.Button, onClick = onClick)
    Column(m.padding(padding), content = content)
}

@Composable
fun SectionTitle(text: String, icon: String? = null, modifier: Modifier = Modifier) {
    Row(modifier.semantics(mergeDescendants = true) { heading() }, verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        if (icon != null) Ico(icon, tint = MaterialTheme.colorScheme.primary, size = 20.dp)
        Text(text, style = MaterialTheme.typography.titleMedium, color = MaterialTheme.colorScheme.onSurface)
    }
}

@Composable
fun Pill(text: String, level: String = "", icon: String? = null, modifier: Modifier = Modifier) {
    val fg = levelColor(level)
    Row(
        modifier.clip(RoundedCornerShape(50)).background(levelSoft(level)).padding(horizontal = 10.dp, vertical = 5.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(5.dp)
    ) {
        if (icon != null) Ico(icon, tint = fg, size = 14.dp)
        Text(text, color = fg, style = MaterialTheme.typography.labelMedium)
    }
}

@Composable
fun Callout(text: String, level: String = "", icon: String = "info", modifier: Modifier = Modifier.fillMaxWidth()) {
    val fg = levelColor(level)
    Row(
        modifier.clip(RoundedCornerShape(14.dp)).background(levelSoft(level)).padding(12.dp),
        horizontalArrangement = Arrangement.spacedBy(10.dp)
    ) {
        Ico(icon, tint = fg, size = 20.dp, modifier = Modifier.padding(top = 1.dp))
        Text(text, color = if (level.isEmpty()) MaterialTheme.colorScheme.onSurface else fg, style = MaterialTheme.typography.bodyMedium)
    }
}

@Composable
fun Muted(text: String, modifier: Modifier = Modifier, style: androidx.compose.ui.text.TextStyle = MaterialTheme.typography.bodySmall) {
    Text(text, modifier, color = LocalAppColors.current.muted, style = style)
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun Wrap(modifier: Modifier = Modifier, spacing: Dp = 8.dp, content: @Composable FlowRowScope.() -> Unit) {
    FlowRow(modifier, Arrangement.spacedBy(spacing), Arrangement.spacedBy(spacing), content = content)
}

// ------------------------------------------------------------------ Boutons

enum class Kind { Primary, Tonal, Quiet, Danger, DangerQuiet }

@Composable
fun AppButton(
    text: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier.fillMaxWidth(),
    kind: Kind = Kind.Primary,
    icon: String? = null,
    busy: Boolean = false,
    enabled: Boolean = true
) {
    val content: @Composable RowScope.() -> Unit = {
        if (busy) CircularProgressIndicator(Modifier.size(18.dp).semantics { contentDescription = "Chargement en cours" }, strokeWidth = 2.dp, color = LocalContentColor.current)
        else if (icon != null) Ico(icon, size = 18.dp)
        Spacer(Modifier.width(8.dp))
        Text(text, maxLines = 2, textAlign = TextAlign.Center, style = MaterialTheme.typography.labelLarge)
    }
    val shape = RoundedCornerShape(12.dp)
    val m = modifier.heightIn(min = 48.dp)
    val on = enabled && !busy
    when (kind) {
        Kind.Primary -> Button(onClick, m, enabled = on, shape = shape, content = content)
        Kind.Tonal -> FilledTonalButton(onClick, m, enabled = on, shape = shape, content = content)
        Kind.Quiet -> OutlinedButton(onClick, m, enabled = on, shape = shape, border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline), content = content)
        Kind.Danger -> Button(
            onClick, m, enabled = on, shape = shape,
            colors = ButtonDefaults.buttonColors(containerColor = MaterialTheme.colorScheme.error, contentColor = MaterialTheme.colorScheme.onError),
            content = content
        )
        Kind.DangerQuiet -> OutlinedButton(
            onClick, m, enabled = on, shape = shape,
            colors = ButtonDefaults.outlinedButtonColors(contentColor = MaterialTheme.colorScheme.error),
            border = BorderStroke(1.dp, MaterialTheme.colorScheme.error), content = content
        )
    }
}

@Composable
fun IconAction(icon: String, description: String, onClick: () -> Unit, modifier: Modifier = Modifier, tint: Color = LocalContentColor.current) {
    IconButton(onClick, modifier.semantics { contentDescription = description }) { Ico(icon, tint = tint, size = 22.dp) }
}

// ------------------------------------------------------------------ Champs

@Composable
fun Field(
    value: String,
    onChange: (String) -> Unit,
    label: String,
    modifier: Modifier = Modifier.fillMaxWidth(),
    keyboard: KeyboardType = KeyboardType.Text,
    minLines: Int = 1,
    maxLength: Int = Int.MAX_VALUE,
    suffix: String? = null,
    supporting: String? = null,
    isError: Boolean = false,
    password: Boolean = false,
    placeholder: String? = null,
    capitalization: KeyboardCapitalization = KeyboardCapitalization.None,
    imeAction: ImeAction = ImeAction.Next,
    onDone: (() -> Unit)? = null,
    enabled: Boolean = true,
    leading: String? = null
) {
    val c = LocalAppColors.current
    var reveal by rememberSaveable { mutableStateOf(false) }
    // Les mots de passe se masquent dès que l'application quitte le premier plan.
    LifecycleEventEffect(Lifecycle.Event.ON_STOP) { reveal = false }
    OutlinedTextField(
        value = value,
        onValueChange = { if (it.length <= maxLength) onChange(it) },
        modifier = modifier,
        enabled = enabled,
        label = { Text(label) },
        placeholder = if (placeholder != null) ({ Text(placeholder) }) else null,
        suffix = if (suffix != null) ({ Text(suffix) }) else null,
        supportingText = if (supporting != null) ({ Text(supporting) }) else null,
        trailingIcon = if (password) ({
            IconButton({ reveal = !reveal }, Modifier.semantics { contentDescription = if (reveal) "Masquer le mot de passe" else "Afficher le mot de passe" }) {
                Ico(if (reveal) "eye-off" else "eye", size = 20.dp)
            }
        }) else null,
        leadingIcon = if (leading != null) ({ Ico(leading, tint = c.muted, size = 20.dp) }) else null,
        isError = isError,
        visualTransformation = if (password && !reveal) PasswordVisualTransformation() else VisualTransformation.None,
        keyboardOptions = KeyboardOptions(
            keyboardType = if (password) KeyboardType.Password else keyboard,
            capitalization = capitalization,
            imeAction = if (minLines > 1) ImeAction.Default else imeAction
        ),
        keyboardActions = KeyboardActions(onDone = { onDone?.invoke() }, onNext = { }),
        singleLine = minLines == 1,
        minLines = minLines,
        shape = RoundedCornerShape(12.dp),
        colors = OutlinedTextFieldDefaults.colors(unfocusedContainerColor = c.glassFill, focusedContainerColor = c.glassFillStrong)
    )
}

@Composable
fun CheckRow(checked: Boolean, onChange: (Boolean) -> Unit, label: String, modifier: Modifier = Modifier.fillMaxWidth()) {
    Row(
        modifier.clip(RoundedCornerShape(12.dp)).heightIn(min = 48.dp).toggleable(value = checked, role = Role.Checkbox, onValueChange = onChange).padding(vertical = 4.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Checkbox(checked, onCheckedChange = null, modifier = Modifier.padding(end = 10.dp))
        Text(label, style = MaterialTheme.typography.bodyMedium, modifier = Modifier.weight(1f))
    }
}

@Composable
fun SwitchRow(title: String, subtitle: String?, checked: Boolean, modifier: Modifier = Modifier.fillMaxWidth(), onChange: (Boolean) -> Unit) {
    Row(
        modifier.clip(RoundedCornerShape(14.dp)).heightIn(min = 48.dp).toggleable(value = checked, role = Role.Switch, onValueChange = onChange).padding(vertical = 6.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        Column(Modifier.weight(1f)) {
            Text(title, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.Medium)
            if (subtitle != null) Muted(subtitle)
        }
        Switch(checked, onCheckedChange = null)
    }
}

// ------------------------------------------------------------------ États vides, chargement, apparition

@Composable
fun EmptyState(icon: String, title: String, text: String, modifier: Modifier = Modifier) {
    Column(modifier.fillMaxWidth().padding(vertical = 24.dp, horizontal = 12.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Box(Modifier.size(64.dp).clip(CircleShape).background(LocalAppColors.current.infoSoft), contentAlignment = Alignment.Center) {
            Ico(icon, tint = MaterialTheme.colorScheme.primary, size = 30.dp)
        }
        Text(title, style = MaterialTheme.typography.titleMedium, textAlign = TextAlign.Center)
        Muted(text, style = MaterialTheme.typography.bodyMedium, modifier = Modifier.fillMaxWidth().padding(horizontal = 8.dp))
    }
}

@Composable
fun Skeleton(lines: Int = 3, modifier: Modifier = Modifier) {
    val reduced = LocalReducedMotion.current
    val c = LocalAppColors.current
    val shift: Float = if (reduced) 0.5f else {
        val t = rememberInfiniteTransition(label = "shimmer")
        t.animateFloat(0f, 1f, infiniteRepeatable(tween(1300, easing = LinearEasing), RepeatMode.Restart), label = "s").value
    }
    Column(modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        repeat(lines) { i ->
            Box(
                Modifier.fillMaxWidth(if (i == lines - 1) 0.6f else 1f).height(14.dp).clip(RoundedCornerShape(7.dp)).background(
                    Brush.horizontalGradient(
                        listOf(c.glassFill, c.glassEdge.copy(alpha = 0.45f), c.glassFill),
                        startX = -300f + shift * 1200f, endX = 100f + shift * 1200f
                    )
                )
            )
        }
    }
}

/** Apparition échelonnée : fondu et glissement léger, désactivés si les animations sont réduites. */
@Composable
fun Appear(index: Int = 0, modifier: Modifier = Modifier, content: @Composable () -> Unit) {
    if (LocalReducedMotion.current) {
        Box(modifier) { content() }
        return
    }
    val state = remember { MutableTransitionState(false).apply { targetState = true } }
    val delay = min(index, 8) * 55
    AnimatedVisibility(
        visibleState = state, modifier = modifier,
        enter = fadeIn(tween(260, delayMillis = delay)) + slideInVertically(tween(280, delayMillis = delay)) { it / 20 }
    ) { content() }
}

@Composable
fun CountText(value: Int, modifier: Modifier = Modifier, style: androidx.compose.ui.text.TextStyle = MaterialTheme.typography.headlineMedium, color: Color = Color.Unspecified) {
    val reduced = LocalReducedMotion.current
    val armed = rememberArmed()
    val shown by animateIntAsState(if (armed) value else 0, if (reduced) snap() else tween(800), label = "count")
    Text(shown.toString(), modifier, style = style, color = color, fontWeight = FontWeight.Bold)
}

// ------------------------------------------------------------------ Jauge « liquide »

/** Jauge annulaire sobre : arc de progression, valeur au centre. */
@Composable
fun LiquidGauge(fraction: Float, label: String, caption: String, modifier: Modifier = Modifier, size: Dp = 96.dp, level: String = "") {
    val reduced = LocalReducedMotion.current
    val c = LocalAppColors.current
    val armed = rememberArmed()
    val target = if (armed) fraction.coerceIn(0f, 1f) else 0f
    val shown by animateFloatAsState(target, if (reduced) snap() else tween(900), label = "level")
    val arc = if (level == "danger") c.danger else if (level == "warn") c.warn else MaterialTheme.colorScheme.primary
    val textColor = MaterialTheme.colorScheme.onSurface
    Box(modifier.size(size).semantics { contentDescription = "$label $caption" }, contentAlignment = Alignment.Center) {
        Canvas(Modifier.fillMaxSize()) {
            val stroke = 8.dp.toPx()
            val inset = stroke / 2
            val diameter = this.size.minDimension - stroke
            drawArc(c.line, 0f, 360f, false, Offset(inset, inset), Size(diameter, diameter), style = Stroke(stroke))
            drawArc(arc, -90f, 360f * shown, false, Offset(inset, inset), Size(diameter, diameter), style = Stroke(stroke, cap = StrokeCap.Round))
        }
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Text(label, color = textColor, fontWeight = FontWeight.Bold, fontSize = 20.sp)
            Text(caption, color = c.muted, fontSize = 11.sp)
        }
    }
}

@Composable
fun BarRow(label: String, value: Int, max: Int, modifier: Modifier = Modifier) {
    val reduced = LocalReducedMotion.current
    val c = LocalAppColors.current
    val armed = rememberArmed()
    val frac by animateFloatAsState(if (armed && max > 0) value.toFloat() / max else 0f, if (reduced) snap() else tween(800), label = "bar")
    Column(modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(4.dp)) {
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
            Text(label, style = MaterialTheme.typography.bodyMedium, modifier = Modifier.weight(1f), maxLines = 1)
            Text(value.toString(), style = MaterialTheme.typography.labelLarge)
        }
        Box(Modifier.fillMaxWidth().height(8.dp).clip(RoundedCornerShape(4.dp)).background(c.line)) {
            Box(Modifier.fillMaxWidth(frac.coerceIn(0.02f, 1f)).height(8.dp).clip(RoundedCornerShape(4.dp)).background(MaterialTheme.colorScheme.primary))
        }
    }
}

@Composable
fun ConfidenceBar(percent: Double, modifier: Modifier = Modifier) {
    val reduced = LocalReducedMotion.current
    val c = LocalAppColors.current
    val armed = rememberArmed()
    val frac by animateFloatAsState(if (armed) (percent / 100.0).toFloat().coerceIn(0f, 1f) else 0f, if (reduced) snap() else tween(900), label = "conf")
    Box(modifier.fillMaxWidth().height(10.dp).clip(RoundedCornerShape(5.dp)).background(c.line)) {
        Box(Modifier.fillMaxWidth(max(0.02f, frac)).height(10.dp).clip(RoundedCornerShape(5.dp)).background(MaterialTheme.colorScheme.primary))
    }
}

// ------------------------------------------------------------------ Hydrogramme

/** Débit modélisé : trait plein jusqu'à aujourd'hui, pointillé pour les prévisions, tracé progressif. */
@Composable
fun DischargeChart(series: List<Pair<String, Double>>, today: String, modifier: Modifier = Modifier) {
    val reduced = LocalReducedMotion.current
    val c = LocalAppColors.current
    val armed = rememberArmed()
    val progress by animateFloatAsState(if (armed) 1f else 0f, if (reduced) snap() else tween(1200), label = "draw")
    val primary = MaterialTheme.colorScheme.primary
    Canvas(modifier.fillMaxWidth().height(120.dp)) {
        if (series.size < 2) return@Canvas
        val values = series.map { it.second }
        val lo = values.min()
        val hi = values.max()
        val span = max(1e-6, hi - lo)
        val w = size.width
        val h = size.height
        val pad = 8f
        fun px(i: Int) = pad + (w - 2 * pad) * i / (series.size - 1)
        fun py(v: Double) = (h - pad - (h - 2 * pad) * ((v - lo) / span)).toFloat()
        val split = max(0, series.indexOfLast { it.first <= today })
        val past = Path()
        val future = Path()
        series.forEachIndexed { i, p ->
            if (i <= split) { if (i == 0) past.moveTo(px(i), py(p.second)) else past.lineTo(px(i), py(p.second)) }
            if (i >= split) { if (i == split) future.moveTo(px(i), py(p.second)) else future.lineTo(px(i), py(p.second)) }
        }
        clipRect(right = w * progress) {
            val fill = Path().apply {
                addPath(past)
                lineTo(px(split), h)
                lineTo(px(0), h)
                close()
            }
            drawPath(fill, Brush.verticalGradient(listOf(primary.copy(alpha = 0.35f), Color.Transparent)))
            drawPath(past, primary, style = Stroke(3f, cap = StrokeCap.Round, join = StrokeJoin.Round))
            drawPath(future, c.mint, style = Stroke(3f, cap = StrokeCap.Round, join = StrokeJoin.Round, pathEffect = PathEffect.dashPathEffect(floatArrayOf(10f, 8f))))
        }
        drawLine(c.glassEdge, Offset(px(split), 0f), Offset(px(split), h), 2f)
        drawCircle(primary, 6f, Offset(px(split), py(series[split].second)))
    }
}

// ------------------------------------------------------------------ Images

@Composable
fun PhotoImage(name: String, modifier: Modifier = Modifier, maxSide: Int = 720, contentScale: ContentScale = ContentScale.Crop, description: String = "Photographie du relevé") {
    val photos = (LocalContext.current.applicationContext as OubanguiApp).photos
    val bitmap by produceState<ImageBitmap?>(null, name) {
        value = withContext(Dispatchers.IO) { photos.decode(name, maxSide)?.asImageBitmap() }
    }
    val b = bitmap
    if (b != null) Image(b, description, modifier, contentScale = contentScale)
    else Box(modifier.background(LocalAppColors.current.glassFill))
}

@Composable
fun LabeledRow(label: String, value: String, modifier: Modifier = Modifier) {
    Row(modifier.fillMaxWidth().padding(vertical = 4.dp), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
        Text(label, color = LocalAppColors.current.muted, style = MaterialTheme.typography.bodyMedium, modifier = Modifier.weight(0.45f))
        Text(value, style = MaterialTheme.typography.bodyMedium, fontWeight = FontWeight.Medium, modifier = Modifier.weight(0.55f))
    }
}

// ------------------------------------------------------------------ Menu d'actions (regroupe les boutons secondaires)

class MenuAction(val label: String, val icon: String, val danger: Boolean = false, val onClick: () -> Unit)

@Composable
fun ActionMenu(label: String, icon: String, actions: List<MenuAction>, modifier: Modifier = Modifier.fillMaxWidth(), kind: Kind = Kind.Quiet) {
    var open by remember { mutableStateOf(false) }
    Box(modifier) {
        AppButton(
            label, { open = true },
            Modifier.fillMaxWidth().semantics { stateDescription = if (open) "Menu ouvert" else "Menu fermé" },
            kind, icon
        )
        DropdownMenu(open, { open = false }) {
            actions.forEach { a ->
                val tint = if (a.danger) MaterialTheme.colorScheme.error else LocalContentColor.current
                DropdownMenuItem(
                    text = { Text(a.label, color = tint) },
                    leadingIcon = { Ico(a.icon, tint = tint, size = 20.dp) },
                    onClick = { open = false; a.onClick() }
                )
            }
        }
    }
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/ui/Components.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/ui"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/ui/Dashboard.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.ui

import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.selection.selectable

import android.Manifest
import android.content.Intent
import android.net.Uri
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInHorizontally
import androidx.compose.animation.slideOutHorizontally
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import cf.oubangui.smartpro.core.fix
import cf.oubangui.smartpro.core.fmt
import cf.oubangui.smartpro.core.fold
import cf.oubangui.smartpro.core.greeting
import cf.oubangui.smartpro.core.heroDate
import cf.oubangui.smartpro.core.isNum
import cf.oubangui.smartpro.core.fmtDate
import cf.oubangui.smartpro.data.Report
import cf.oubangui.smartpro.data.isUrgence
import cf.oubangui.smartpro.data.measure
import cf.oubangui.smartpro.data.taxonName
import cf.oubangui.smartpro.data.title
import cf.oubangui.smartpro.domain.IUCN_LABELS
import cf.oubangui.smartpro.domain.MEASURES
import cf.oubangui.smartpro.domain.OXYGEN_SAT_SPEC
import cf.oubangui.smartpro.domain.RANKS_FR
import cf.oubangui.smartpro.domain.diversity
import cf.oubangui.smartpro.domain.median
import cf.oubangui.smartpro.domain.qcFlag
import cf.oubangui.smartpro.vm.AppState
import cf.oubangui.smartpro.vm.Sheet
import cf.oubangui.smartpro.vm.fmtTemperature
import cf.oubangui.smartpro.vm.logout
import cf.oubangui.smartpro.vm.searchLiterature
import cf.oubangui.smartpro.vm.searchSpecies
import cf.oubangui.smartpro.vm.setFilter
import cf.oubangui.smartpro.vm.setQuery
import cf.oubangui.smartpro.vm.setVerifiedOnly

private val LOCATION_PERMS = listOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION)

// ------------------------------------------------------------------ Éléments communs

@Composable
fun StatusPill(r: Report) {
    if (r.isUrgence) {
        Pill("Urgence", "danger", "alert")
        return
    }
    when (r.identificationStatus) {
        "verified" -> Pill("Vérifié", "ok", "check")
        "proposed" -> Pill("À vérifier", "warn", "info")
        else -> Pill("À identifier", "", "clock")
    }
}

@Composable
fun IucnPill(code: String) {
    val label = IUCN_LABELS[code] ?: return
    val level = when (code) { "CR", "EN", "EX", "EW" -> "danger"; "VU", "NT" -> "warn"; "LC" -> "ok"; else -> "" }
    Pill("UICN $code · $label", level)
}

@Composable
fun RecordItem(r: Report, index: Int = 0) {
    val vm = LocalVm.current
    val sci = r.taxonName()
    Appear(index) {
        Glass(Modifier.fillMaxWidth(), padding = 12.dp, onClick = { vm.openSheet(Sheet.Detail(r.id)) }) {
            Row(horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.Top) {
                val first = r.photos.firstOrNull()
                if (first != null) {
                    PhotoImage(first, Modifier.size(64.dp).clip(RoundedCornerShape(14.dp)), maxSide = 200)
                } else {
                    Box(Modifier.size(64.dp).clip(RoundedCornerShape(14.dp)).background(if (r.isUrgence) LocalAppColors.current.dangerSoft else LocalAppColors.current.infoSoft), contentAlignment = Alignment.Center) {
                        Ico(if (r.isUrgence) "alert" else "drop", tint = if (r.isUrgence) LocalAppColors.current.danger else MaterialTheme.colorScheme.primary, size = 28.dp)
                    }
                }
                Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                    Text(r.title(), style = MaterialTheme.typography.titleMedium, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    if (sci.isNotEmpty() && sci != r.title()) Text(sci, fontStyle = FontStyle.Italic, style = MaterialTheme.typography.bodyMedium, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    Muted(listOf(fmtDate(r.date), r.locality).filter { it.isNotEmpty() }.joinToString(" · "))
                    Wrap(spacing = 6.dp) {
                        StatusPill(r)
                        if (r.iucn.isNotEmpty()) IucnPill(r.iucn)
                        if (isNum(r.oxygenSat)) Pill("O₂ " + fmt(r.oxygenSat) + " %", "")
                    }
                }
            }
        }
    }
}

// ------------------------------------------------------------------ Coque du tableau de bord

@Composable
private fun MenuEntry(label: String, icon: String, close: () -> Unit, action: () -> Unit) {
    DropdownMenuItem(text = { Text(label) }, leadingIcon = { Ico(icon, size = 20.dp) }, onClick = { close(); action() })
}

private val TAB_LABELS = listOf("Terrain", "Relevés", "Synthèse", "Sciences")
private val TAB_ICONS = listOf("home", "list", "chart", "flask")

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun DashboardScreen() {
    val vm = LocalVm.current
    val state by vm.state.collectAsState()
    val reduced = LocalReducedMotion.current
    var menu by remember { mutableStateOf(false) }
    Scaffold(
        containerColor = Color.Transparent,
        topBar = {
            TopAppBar(
                title = {
                    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        BrandMark(34.dp)
                        Column {
                            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                Text("Oubangui-SmartPro", style = MaterialTheme.typography.titleMedium, maxLines = 1)
                                FlagMark(width = 21.dp)
                            }
                            Text(TAB_LABELS[state.tab], style = MaterialTheme.typography.labelMedium, color = LocalAppColors.current.muted)
                        }
                    }
                },
                actions = {
                    IconButton({ vm.openSheet(Sheet.Settings) }, Modifier.semantics { contentDescription = "Paramètres" }) { Ico("settings") }
                    Box {
                        IconButton({ menu = true }, Modifier.semantics { contentDescription = "Plus d’options" }) { Ico("more") }
                        DropdownMenu(menu, { menu = false }) {
                            MenuEntry("Exporter et importer", "download", { menu = false }) { vm.openSheet(Sheet.Export) }
                            MenuEntry("Scanner un QR Code", "qr", { menu = false }) { vm.openSheet(Sheet.QrScan) }
                            MenuEntry("Radar 5 km", "radar", { menu = false }) { vm.openSheet(Sheet.Radar) }
                            MenuEntry("Comparateur", "compare", { menu = false }) { vm.openSheet(Sheet.Comparator) }
                            MenuEntry("Encyclopédie", "book", { menu = false }) { vm.openSheet(Sheet.Glossary) }
                            MenuEntry("Diagnostic de l’appareil", "info", { menu = false }) { vm.openSheet(Sheet.Diagnostic) }
                            MenuEntry("Méthodes et sources", "flask", { menu = false }) { vm.openSheet(Sheet.Methods) }
                            MenuEntry("Informations légales et guide", "shield", { menu = false }) { vm.openSheet(Sheet.Legal) }
                            MenuEntry("Signaler un problème", "mail", { menu = false }) { vm.openSheet(Sheet.Feedback) }
                            MenuEntry("À propos", "drop", { menu = false }) { vm.openSheet(Sheet.About) }
                            if (state.serviceEnabled) MenuEntry("Synchroniser maintenant", "sync", { menu = false }) { vm.syncAll(false) }
                            MenuEntry("Fermer la session", "logout", { menu = false }) { vm.logout() }
                        }
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = Color.Transparent)
            )
        },
        bottomBar = {
            NavigationBar(containerColor = MaterialTheme.colorScheme.surface, tonalElevation = 0.dp) {
                TAB_LABELS.forEachIndexed { i, label ->
                    NavigationBarItem(
                        selected = state.tab == i,
                        onClick = { vm.selectTab(i) },
                        icon = { Ico(TAB_ICONS[i]) },
                        label = { Text(label) }
                    )
                }
            }
        }
    ) { padding ->
        Column(Modifier.padding(padding).fillMaxSize()) {
            AnimatedVisibility(!state.online) {
                Callout("Hors ligne : vos observations restent enregistrées sur l'appareil.", "warn", "wifi-off", Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 6.dp))
            }
            AnimatedContent(
                targetState = state.tab,
                transitionSpec = {
                    if (reduced) fadeIn(tween(0)) togetherWith fadeOut(tween(0))
                    else {
                        val dir = if (targetState > initialState) 1 else -1
                        (fadeIn(tween(260)) + slideInHorizontally(tween(320)) { it / 7 * dir }) togetherWith
                            (fadeOut(tween(160)) + slideOutHorizontally(tween(260)) { -it / 9 * dir })
                    }
                },
                label = "tabs"
            ) { tab ->
                when (tab) {
                    0 -> TerrainTab(state)
                    1 -> ReportsTab(state)
                    2 -> SynthesisTab(state)
                    else -> SciencesTab()
                }
            }
        }
    }
}

// ------------------------------------------------------------------ Terrain

@Composable
private fun ActionTile(title: String, subtitle: String, icon: String, modifier: Modifier, tint: Color? = null, onClick: () -> Unit) {
    val accent = tint ?: MaterialTheme.colorScheme.primary
    Glass(modifier, padding = 14.dp, onClick = onClick) {
        Box(Modifier.size(40.dp).clip(RoundedCornerShape(10.dp)).background(accent.copy(alpha = 0.12f)), contentAlignment = Alignment.Center) {
            Ico(icon, tint = accent, size = 22.dp)
        }
        Spacer(Modifier.height(10.dp))
        Text(title, style = MaterialTheme.typography.titleMedium)
        Muted(subtitle)
    }
}

@Composable
private fun TerrainTab(state: AppState) {
    val vm = LocalVm.current
    val bridge = LocalPermissions.current
    val c = LocalAppColors.current
    val all = remember(state.reports) { state.reports.filter { !it.isUrgence } }
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(horizontal = 16.dp, vertical = 8.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Appear(0) {
            Glass(Modifier.fillMaxWidth(), padding = 18.dp) {
                Row(verticalAlignment = Alignment.Top, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                    Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                        Muted(heroDate().replaceFirstChar { it.uppercase() })
                        Text(
                            greeting() + if (state.profile.name.isNotBlank()) ", " + state.profile.name.substringBefore(' ') else "",
                            style = MaterialTheme.typography.titleLarge
                        )
                        Muted("Biodiversité aquatique, qualité de l'eau et hydrologie du bassin de l'Oubangui.", style = MaterialTheme.typography.bodyMedium)
                    }
                    FlagMark(width = 44.dp)
                }
            }
        }
        Appear(1) {
            Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Row(Modifier.height(IntrinsicSize.Min), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                    ActionTile("Nouvelle observation", "Mesures, photographies, position", "plus", Modifier.weight(1f).fillMaxHeight(), MaterialTheme.colorScheme.primary) { vm.openSheet(Sheet.Observation) }
                    ActionTile("Identifier par photo", "Analyse assistée par IA", "camera", Modifier.weight(1f).fillMaxHeight()) { vm.openSheet(Sheet.PhotoAi) }
                }
                Row(Modifier.height(IntrinsicSize.Min), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                    ActionTile("Poser une question", "Assistant scientifique", "chat", Modifier.weight(1f).fillMaxHeight()) { vm.openSheet(Sheet.Assistant) }
                    ActionTile("Alerte écologique", "Signalement prioritaire", "alert", Modifier.weight(1f).fillMaxHeight(), c.danger) { vm.openSheet(Sheet.Emergency) }
                }
            }
        }
        Appear(2) { AiStatusCard(state) }
        Appear(3) {
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                StatTile(all.size, "observations", Modifier.weight(1f))
                StatTile(all.map { it.taxonName() }.filter { it.isNotEmpty() }.toSet().size, "taxons distincts", Modifier.weight(1f))
                StatTile(all.count { it.identificationStatus == "pending" }, "à identifier", Modifier.weight(1f))
            }
        }
        Appear(4) { EnvironmentCard(state) }
        Appear(5) {
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                    SectionTitle("Dernières observations", "clock", Modifier.weight(1f))
                    TextButton({ vm.selectTab(1) }) { Text("Tout voir") }
                }
                if (all.isEmpty()) EmptyState("waves", "Aucune observation", "Vos observations récentes apparaîtront ici.")
                else all.take(3).forEachIndexed { i, r -> RecordItem(r, i) }
            }
        }
        Spacer(Modifier.height(8.dp))
    }
}

@Composable
private fun StatTile(value: Int, label: String, modifier: Modifier) {
    Glass(modifier, padding = 12.dp) {
        CountText(value, style = MaterialTheme.typography.headlineMedium, color = MaterialTheme.colorScheme.primary)
        Muted(label)
    }
}

@Composable
private fun AiStatusCard(state: AppState) {
    val vm = LocalVm.current
    val limit = state.config.dailyQuota
    val left = state.quotaLeft
    val level = if (left == 0) "danger" else if (left <= 3) "warn" else ""
    Glass(Modifier.fillMaxWidth(), padding = 16.dp) {
        Row(horizontalArrangement = Arrangement.spacedBy(16.dp), verticalAlignment = Alignment.CenterVertically) {
            LiquidGauge(left.toFloat() / limit, left.toString(), "sur $limit", size = 92.dp, level = level)
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                SectionTitle("Analyses assistées", "sparkle")
                Muted(
                    when {
                        !state.serviceEnabled -> "Aucun serveur n’est connecté : mode autonome, sans analyse assistée."
                        state.serviceReachable == false -> "Serveur injoignable : vos observations restent sur l’appareil."
                        state.serviceReachable == true && state.serviceAi == false -> "Serveur connecté, mais l’IA n’y est pas configurée."
                        state.serviceReachable == true -> "Serveur de l’institution connecté. $left analyse(s) restante(s) aujourd’hui."
                        else -> "Vérification du serveur en cours…"
                    },
                    style = MaterialTheme.typography.bodyMedium
                )
                Wrap(spacing = 6.dp) {
                    if (state.serviceEnabled) Pill(if (state.serviceReachable == true) "Connecté" else if (state.serviceReachable == false) "Hors ligne" else "…", if (state.serviceReachable == true) "ok" else "warn", "cloud")
                    if (state.queued > 0) Pill(state.queued.toString() + " photo(s) en attente d’analyse", "warn", "clock")
                    if (state.serviceEnabled && state.syncing) Pill("Synchronisation…", "", "sync")
                }
            }
        }
        if (state.serviceEnabled && state.serviceReachable == false) {
            Spacer(Modifier.height(8.dp))
            AppButton("Réessayer", { vm.checkService() }, Modifier.fillMaxWidth(), Kind.Quiet, "sync")
        }
    }
}

@Composable
private fun EnvironmentCard(state: AppState) {
    val vm = LocalVm.current
    val bridge = LocalPermissions.current
    val env = state.env
    val units = state.profile.units
    Glass(Modifier.fillMaxWidth(), padding = 16.dp) {
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                SectionTitle("Conditions du site", "cloud")
                Muted("Météo et débit du cours d'eau")
            }
            Pill(if (env != null) "Chargé" else "Non chargé", if (env != null) "ok" else "")
        }
        Spacer(Modifier.height(12.dp))
        when {
            state.envLoading -> Skeleton(4)
            env == null -> Muted(state.envMessage ?: "Chargez les conditions de votre position, ou celles de l'Oubangui à Bangui.", style = MaterialTheme.typography.bodyMedium)
            else -> {
                Muted(env.label, style = MaterialTheme.typography.bodyMedium)
                Spacer(Modifier.height(8.dp))
                val cells = listOf(
                    "Température de l’air" to fmtTemperature(env.airTemp, units),
                    "Humidité" to (if (isNum(env.humidity)) fmt(env.humidity, 0) + " %" else "—"),
                    "Pression" to (if (isNum(env.pressure)) fmt(env.pressure, 0) + " hPa" else "—"),
                    "Précipitations" to (if (isNum(env.precipitation)) fmt(env.precipitation, 1) + " mm" else "—"),
                    "Vent" to (if (isNum(env.wind)) fmt(env.wind, 0) + " km/h" else "—"),
                    "Altitude" to (if (isNum(env.elevation)) fmt(env.elevation, 0) + " m" else "—"),
                    "Débit modélisé" to (if (isNum(env.discharge)) fmt(env.discharge, 0) + " m³/s" else "—"),
                    "Température de la mer" to fmtTemperature(env.seaTemp, units)
                ).filter { it.second != "—" }
                cells.chunked(2).forEach { pair ->
                    Row(Modifier.fillMaxWidth().padding(vertical = 3.dp), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                        pair.forEach { (label, value) ->
                            Column(Modifier.weight(1f)) {
                                Muted(label)
                                Text(value, style = MaterialTheme.typography.titleMedium)
                            }
                        }
                        if (pair.size == 1) Spacer(Modifier.weight(1f))
                    }
                }
                if (env.series.size > 1) {
                    val past = env.series.filter { it.first <= env.today }.map { it.second }
                    Spacer(Modifier.height(10.dp))
                    Text("Débit du cours d’eau (modèle GloFAS, 30 jours passés et 14 jours de prévision)", style = MaterialTheme.typography.labelMedium)
                    DischargeChart(env.series, env.today, Modifier.padding(top = 6.dp))
                    if (past.isNotEmpty()) {
                        Muted("Sur la période passée : minimum " + fmt(past.min(), 0) + " m³/s · maximum " + fmt(past.max(), 0) + " m³/s. Valeurs modélisées, à confirmer par une mesure sur site.")
                    }
                }
            }
        }
        Spacer(Modifier.height(12.dp))
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            AppButton("Ma position", {
                bridge.ensure(LOCATION_PERMS, any = true, onDenied = { vm.toast("Accès à la position refusé. Autorisez la localisation dans les paramètres du téléphone.", true) }) { vm.loadEnvironment(true) }
            }, Modifier.weight(1f), Kind.Tonal, "pin", busy = state.envLoading)
            AppButton("Bangui", { vm.loadEnvironment(false) }, Modifier.weight(1f), Kind.Quiet, "waves", enabled = !state.envLoading)
        }
    }
}

// ------------------------------------------------------------------ Relevés

@Composable
private fun ReportsTab(state: AppState) {
    val vm = LocalVm.current
    val filters = listOf("all" to "Tous", "pending" to "À identifier", "proposed" to "À vérifier", "verified" to "Vérifiés", "priority" to "Urgences")
    val words = remember(state.query) { fold(state.query).split(Regex("\\s+")).filter { it.isNotEmpty() } }
    val list = remember(state.reports, state.filter, words) {
        state.reports.filter { r ->
            if (state.filter == "priority" && !r.priority) return@filter false
            if (state.filter in listOf("pending", "proposed", "verified") && (r.isUrgence || r.identificationStatus != state.filter)) return@filter false
            val hay = fold(listOf(r.title(), r.taxonName(), r.species, r.taxonomy?.family ?: "", r.locality, r.habitat, r.notes, r.reportText).joinToString(" "))
            words.all { hay.contains(it) }
        }
    }
    LazyColumn(Modifier.fillMaxSize(), contentPadding = PaddingValues(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        item {
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Field(state.query, { vm.setQuery(it) }, "Rechercher un taxon ou un lieu", imeAction = androidx.compose.ui.text.input.ImeAction.Search)
                Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    filters.forEach { (key, label) ->
                        FilterChip(selected = state.filter == key, onClick = { vm.setFilter(key) }, label = { Text(label) })
                    }
                }
                if (state.reports.isNotEmpty()) Muted(list.size.toString() + " relevé(s) affiché(s) sur " + state.reports.size)
            }
        }
        if (list.isEmpty()) {
            item { EmptyState("folder", if (state.reports.isNotEmpty()) "Aucun relevé ne correspond." else "Aucun relevé pour le moment.", "Créez une observation depuis l’onglet Terrain.") }
        } else {
            items(list.take(200), key = { it.id }) { r -> RecordItem(r) }
        }
    }
}

// ------------------------------------------------------------------ Synthèse

@Composable
private fun SynthesisTab(state: AppState) {
    val vm = LocalVm.current
    val all = remember(state.reports) { state.reports.filter { !it.isUrgence } }
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(16.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
        if (all.isEmpty()) {
            EmptyState("waves", "Pas encore de synthèse", "Les indices et statistiques apparaîtront après vos premières observations.")
            return@Column
        }
        val data = if (state.verifiedOnly) all.filter { it.identificationStatus == "verified" } else all
        val counts = LinkedHashMap<String, Int>()
        data.forEach { r ->
            val n = r.taxonName()
            if (n.isNotEmpty()) counts[n] = (counts[n] ?: 0) + (if ((r.individualCount ?: 0) > 0) r.individualCount!! else 1)
        }
        val d = diversity(counts.values.toList())
        Appear(0) { CheckRow(state.verifiedOnly, { vm.setVerifiedOnly(it) }, "Identifications vérifiées uniquement") }
        Appear(1) {
            val tiles = listOf(
                d.s.toString() to "taxons (richesse S)", d.n.toString() to "individus (N)", fmt(d.h, 2) to "Shannon H’ (bits)",
                fmt(d.j, 2) to "équitabilité de Piélou J", fmt(d.d, 2) to "Simpson 1 − D (sans biais)", fmt(d.chao, 1) to "richesse estimée (Chao1)",
                data.count { it.lat != null }.toString() to "relevés géolocalisés"
            )
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                tiles.chunked(2).forEach { row ->
                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        row.forEach { (v, l) ->
                            Glass(Modifier.weight(1f), padding = 12.dp) {
                                Text(v, style = MaterialTheme.typography.headlineMedium, color = MaterialTheme.colorScheme.primary, fontWeight = FontWeight.Bold)
                                Muted(l)
                            }
                        }
                        if (row.size == 1) Spacer(Modifier.weight(1f))
                    }
                }
            }
        }
        if (d.n in 1..29) Callout("Effectif faible (" + d.n + " individus) : interprétez ces indices avec prudence.", "warn", "info")
        if (counts.isNotEmpty()) {
            val top = counts.entries.sortedByDescending { it.value }.take(8)
            Appear(2) {
                Glass(Modifier.fillMaxWidth()) {
                    Text("Abondance par taxon", style = MaterialTheme.typography.titleMedium)
                    Spacer(Modifier.height(10.dp))
                    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) { top.forEach { BarRow(it.key, it.value, top[0].value) } }
                }
            }
        }
        val rows = (MEASURES + OXYGEN_SAT_SPEC).mapNotNull { m ->
            val v = data.mapNotNull { it.measure(m.key) }.filter { isNum(it) && qcFlag(m, it) != 4 }.sorted()
            if (v.isEmpty()) null else listOf(m.label + (if (m.unit.isNotEmpty()) " (" + m.unit + ")" else ""), v.size.toString(), fmt(v.first(), 2), fmt(median(v), 2), fmt(v.last(), 2))
        }
        if (rows.isNotEmpty()) {
            Appear(3) {
                Glass(Modifier.fillMaxWidth()) {
                    Text("Qualité de l’eau", style = MaterialTheme.typography.titleMedium)
                    Spacer(Modifier.height(8.dp))
                    Column(Modifier.horizontalScroll(rememberScrollState())) {
                        listOf(listOf("Paramètre", "n", "Min.", "Méd.", "Max.")).plus(rows).forEachIndexed { i, r ->
                            Row(Modifier.padding(vertical = 5.dp)) {
                                r.forEachIndexed { k, cell ->
                                    Text(cell, Modifier.width(if (k == 0) 190.dp else 64.dp), fontWeight = if (i == 0) FontWeight.Bold else FontWeight.Normal, style = MaterialTheme.typography.bodyMedium, textAlign = if (k == 0) TextAlign.Start else TextAlign.End)
                                }
                            }
                        }
                    }
                }
            }
        }
        Muted("Les indices décrivent vos observations, pas le milieu entier : comparez uniquement des campagnes menées avec le même effort et la même méthode.")
    }
}

// ------------------------------------------------------------------ Sciences

@Composable
private fun SciencesTab() {
    val vm = LocalVm.current
    val species by vm.species.collectAsState()
    val biblio by vm.biblio.collectAsState()
    val ctx = LocalContext.current
    var speciesQuery by rememberSaveable { mutableStateOf("") }
    var biblioQuery by rememberSaveable { mutableStateOf("") }
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(16.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Appear(0) {
            Glass(Modifier.fillMaxWidth()) {
                SectionTitle("Registre des espèces", "book")
                Muted("WoRMS, GBIF et statut de conservation UICN")
                Spacer(Modifier.height(10.dp))
                Field(speciesQuery, { speciesQuery = it }, "Nom scientifique", placeholder = "ex. Hydrocynus vittatus", maxLength = 120, imeAction = androidx.compose.ui.text.input.ImeAction.Search, onDone = { vm.searchSpecies(speciesQuery) })
                Spacer(Modifier.height(10.dp))
                AppButton("Consulter les registres", { vm.searchSpecies(speciesQuery) }, Modifier.fillMaxWidth(), Kind.Primary, "search", busy = species.phase == 1)
                Spacer(Modifier.height(10.dp))
                when (species.phase) {
                    1 -> Skeleton(3)
                    3 -> Callout(species.message, "warn", "info")
                    2 -> species.result?.let { t ->
                        if (!t.found) Callout("Aucun taxon trouvé pour « " + t.query + " ». Vérifiez l’orthographe.", "warn", "info")
                        else Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            Text(t.name, fontStyle = FontStyle.Italic, style = MaterialTheme.typography.titleLarge)
                            if (t.authorship.isNotEmpty()) Muted(t.authorship, style = MaterialTheme.typography.bodyMedium)
                            Wrap(spacing = 6.dp) {
                                if (t.rank.isNotEmpty()) Pill(t.rank, "")
                                if (t.synonym) Pill("Synonyme : nom accepté affiché", "warn")
                                if (t.fuzzy) Pill("Correspondance approchée", "warn")
                                t.iucn?.let { IucnPill(it) }
                                t.habitats.forEach { Pill(it, "ok") }
                                if (t.aphiaID != null) Pill("WoRMS " + t.aphiaID, "")
                                if (t.gbifKey != null) Pill("GBIF " + t.gbifKey, "")
                            }
                            RANKS_FR.forEach { (k, label) -> t.classification[k]?.takeIf { it.isNotEmpty() }?.let { LabeledRow(label, it) } }
                            if (t.countAll != null) {
                                LabeledRow("Occurrences GBIF", fmt((t.countAll).toDouble(), 0) + " dans le monde" + (if (t.countCF != null) ", dont " + fmt(t.countCF.toDouble(), 0) + " en République centrafricaine" else ""))
                            }
                        }
                    }
                }
            }
        }
        Appear(1) {
            Glass(Modifier.fillMaxWidth()) {
                SectionTitle("Littérature scientifique", "book")
                Muted("Publications référencées par Crossref, avec DOI")
                Spacer(Modifier.height(10.dp))
                Field(biblioQuery, { biblioQuery = it }, "Sujet", placeholder = "ex. Oubangui river fish diversity", maxLength = 160, imeAction = androidx.compose.ui.text.input.ImeAction.Search, onDone = { vm.searchLiterature(biblioQuery) })
                Spacer(Modifier.height(10.dp))
                AppButton("Rechercher des publications", { vm.searchLiterature(biblioQuery) }, Modifier.fillMaxWidth(), Kind.Primary, "search", busy = biblio.phase == 1)
                Spacer(Modifier.height(10.dp))
                when (biblio.phase) {
                    1 -> Skeleton(4)
                    3 -> Callout(biblio.message, "warn", "info")
                    2 -> Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        biblio.items.forEach { p ->
                            Column(
                                Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).clickable {
                                    try { ctx.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("https://doi.org/" + Uri.encode(p.doi, "/")))) } catch (e: Exception) { vm.toast("Impossible d’ouvrir le lien.", true) }
                                }.padding(vertical = 4.dp),
                                verticalArrangement = Arrangement.spacedBy(2.dp)
                            ) {
                                Text(p.title, style = MaterialTheme.typography.titleMedium)
                                Muted(listOf(p.authors, p.year?.toString() ?: "", p.journal).filter { it.isNotEmpty() }.joinToString(" · "), style = MaterialTheme.typography.bodyMedium)
                                Text("DOI " + p.doi, color = MaterialTheme.colorScheme.primary, style = MaterialTheme.typography.labelMedium)
                            }
                        }
                    }
                }
            }
        }
        Appear(2) {
            Glass(Modifier.fillMaxWidth()) {
                SectionTitle("Intelligence artificielle et outils", "sparkle")
                Spacer(Modifier.height(10.dp))
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    AppButton("Identifier par photo", { vm.openSheet(Sheet.PhotoAi) }, Modifier.fillMaxWidth(), Kind.Tonal, "camera")
                    AppButton("Assistant", { vm.openSheet(Sheet.Assistant) }, Modifier.fillMaxWidth(), Kind.Tonal, "chat")
                    ActionMenu("Autres outils", "more", listOf(
                        MenuAction("Encyclopédie", "book") { vm.openSheet(Sheet.Glossary) },
                        MenuAction("Radar 5 km", "radar") { vm.openSheet(Sheet.Radar) },
                        MenuAction("Comparateur", "compare") { vm.openSheet(Sheet.Comparator) },
                        MenuAction("Exporter", "download") { vm.openSheet(Sheet.Export) }
                    ))
                }
            }
        }
    }
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/ui/Dashboard.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/ui"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/ui/Entry.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.ui

import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.material3.TextButton

import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.foundation.clickable
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import cf.oubangui.smartpro.device.PermState
import cf.oubangui.smartpro.device.Perms
import cf.oubangui.smartpro.domain.checkPassword
import cf.oubangui.smartpro.domain.normalizeEmail
import cf.oubangui.smartpro.vm.AuthMode
import cf.oubangui.smartpro.vm.LegalDoc
import cf.oubangui.smartpro.vm.Sheet
import cf.oubangui.smartpro.vm.lockRemaining
import cf.oubangui.smartpro.vm.login
import cf.oubangui.smartpro.vm.setAuthMode
import cf.oubangui.smartpro.vm.signup

private val WELCOME_MD = """
**Votre compagnon scientifique de terrain pour l'hydrobiologie, la biodiversité aquatique et le suivi environnemental.**

Oubangui-SmartPro vous permet de :

* **Collecter et qualifier vos relevés sur le terrain** (paramètres physico-chimiques de l'eau, météo, débit hydrologique et contrôle qualité QARTOD) même sans connexion Internet ;
* **Identifier et documenter les espèces** grâce aux référentiels scientifiques internationaux (WoRMS, GBIF, UICN, Crossref) et aux indices écologiques ;
* **Exporter vos données aux standards internationaux** (Darwin Core Archive, GeoJSON, JSON, PDF) en gardant le contrôle total sur vos données et vos licences de partage.

> **Vos données restent sous votre contrôle :** Vos relevés sont enregistrés localement et de manière sécurisée sur votre appareil. Aucune donnée personnelle n'est vendue ou partagée sans votre action explicite.
""".trimIndent()

// ------------------------------------------------------------------ Contact (aucune adresse n'est affichée)

/** Adresse d'assistance : conservée dans le code seulement, jamais affichée ni copiée à l'écran. */
private val SUPPORT_TO: String = listOf("litokoemmanuel", "gmail.com").joinToString("@")

/** Ouvre la messagerie de l'appareil avec le message prêt à envoyer ; renvoie faux si aucune messagerie n'est installée. */
fun composeSupportMail(ctx: Context, message: String): Boolean {
    val body = message.trim() + "\n\n—\nOubangui-SmartPro " + cf.oubangui.smartpro.BuildConfig.VERSION_NAME +
        " (" + cf.oubangui.smartpro.BuildConfig.VERSION_CODE + ")\nAndroid " + android.os.Build.VERSION.RELEASE + " · " + android.os.Build.MODEL
    val intent = Intent(Intent.ACTION_SENDTO).apply {
        data = Uri.parse("mailto:")
        putExtra(Intent.EXTRA_EMAIL, arrayOf(SUPPORT_TO))
        putExtra(Intent.EXTRA_SUBJECT, "Oubangui-SmartPro : commentaires")
        putExtra(Intent.EXTRA_TEXT, body)
    }
    return try {
        ctx.startActivity(intent)
        true
    } catch (e: ActivityNotFoundException) {
        false
    }
}

/** Accès au formulaire de commentaires (Paramètres seulement). */
@Composable
fun ContactRow(modifier: Modifier = Modifier.fillMaxWidth()) {
    val vm = LocalVm.current
    Glass(modifier, padding = 14.dp, onClick = { vm.openSheet(Sheet.Feedback) }) {
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            Ico("chat", tint = MaterialTheme.colorScheme.primary, size = 24.dp)
            Column(Modifier.weight(1f)) {
                Text("Envoyer des commentaires", style = MaterialTheme.typography.titleMedium)
                Muted("Contacter l’équipe : écrivez votre message, sans saisir d’adresse.")
            }
            Ico("chevron", size = 18.dp)
        }
    }
}

@Composable
fun DocumentLinks(modifier: Modifier = Modifier, withContact: Boolean = false) {
    val vm = LocalVm.current
    Column(modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        listOf(LegalDoc.PRIVACY, LegalDoc.TERMS, LegalDoc.SAFETY).forEachIndexed { i, doc ->
            Appear(i) {
                Glass(Modifier.fillMaxWidth(), padding = 14.dp, onClick = { vm.openSheet(Sheet.Document(doc)) }) {
                    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                        Ico(if (doc == LegalDoc.SAFETY) "shield" else if (doc == LegalDoc.TERMS) "book" else "lock", tint = MaterialTheme.colorScheme.primary, size = 24.dp)
                        Column(Modifier.weight(1f)) {
                            Text(doc.title, style = MaterialTheme.typography.titleMedium)
                            Muted(doc.subtitle)
                        }
                        Ico("chevron", size = 18.dp)
                    }
                }
            }
        }
        if (withContact) Appear(3) { ContactRow() }
    }
}

// ------------------------------------------------------------------ Accueil

@Composable
fun OnboardingScreen(onStart: () -> Unit) {
    val vm = LocalVm.current
    var confirmed by rememberSaveable { mutableStateOf(false) }
    Column(
        Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding().verticalScroll(rememberScrollState()).padding(horizontal = 20.dp, vertical = 16.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp)
    ) {
        Appear(0) {
            Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                    BrandMark(76.dp)
                    FlagMark(width = 54.dp)
                }
                Text("Oubangui-SmartPro", style = MaterialTheme.typography.labelLarge, color = LocalAppColors.current.mint)
                Text("Bonjour et bienvenue sur Oubangui-SmartPro", style = MaterialTheme.typography.headlineMedium, textAlign = TextAlign.Center)
            }
        }
        Appear(1) { Glass(Modifier.fillMaxWidth(), strong = true) { MarkdownView(WELCOME_MD) } }
        SectionTitle("Documents d’information", "book")
        DocumentLinks()
        Appear(5) {
            Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
                CheckRow(confirmed, { confirmed = it }, "J'ai pris connaissance des informations d'utilisation et de confidentialité.")
                AppButton("Commencer sur le terrain", {
                    vm.completeOnboarding()
                    onStart()
                }, Modifier.fillMaxWidth(), Kind.Primary, "waves", enabled = confirmed)
                Muted("Ces trois documents restent consultables à tout moment dans Paramètres, Informations légales et scientifiques.", Modifier.fillMaxWidth())
            }
        }
    }
}

// ------------------------------------------------------------------ Autorisations

@Composable
fun PermissionList(showActions: Boolean = true) {
    val bridge = LocalPermissions.current
    val rev = bridge.revision
    val states = remember(rev) { Perms.GROUPS.map { it to bridge.state(it) } }
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        states.forEachIndexed { i, (group, st) ->
            Appear(i) {
                Glass(Modifier.fillMaxWidth(), padding = 14.dp) {
                    Row(verticalAlignment = Alignment.Top, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                        Ico(group.icon, tint = MaterialTheme.colorScheme.primary, size = 26.dp)
                        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                            Text(group.title, style = MaterialTheme.typography.titleMedium)
                            Muted(group.why)
                        }
                        val (label, level) = when (st) {
                            PermState.GRANTED -> "Autorisé" to "ok"
                            PermState.PARTIAL -> "Approximative" to "warn"
                            PermState.DENIED -> "Refusé" to "danger"
                            PermState.BLOCKED -> "Bloqué" to "danger"
                            PermState.UNASKED -> "À autoriser" to ""
                        }
                        Pill(label, level)
                    }
                }
            }
        }
        if (showActions) {
            val blocked = states.any { it.second == PermState.BLOCKED }
            if (states.any { it.second == PermState.DENIED || it.second == PermState.UNASKED || it.second == PermState.PARTIAL }) {
                AppButton("Autoriser", { bridge.request(Perms.allPermissions().filter { !bridge.granted(it) }) }, Modifier.fillMaxWidth(), Kind.Primary, "shield")
            }
            if (blocked) {
                Callout(
                    "Certaines autorisations ont été refusées définitivement. Ouvrez les paramètres de l’application, rubrique Autorisations, pour les accorder.",
                    "warn", "alert"
                )
                AppButton("Ouvrir les paramètres du téléphone", { bridge.openSettings() }, Modifier.fillMaxWidth(), Kind.Quiet, "gear")
            }
        }
    }
}

@Composable
fun PermissionsScreen(onDone: () -> Unit) {
    Column(
        Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding().verticalScroll(rememberScrollState()).padding(horizontal = 20.dp, vertical = 16.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        Appear(0) {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.fillMaxWidth()) {
                Text("Autorisations de terrain", style = MaterialTheme.typography.headlineMedium)
                Text(
                    "Pour géolocaliser vos relevés, photographier les spécimens, dicter vos notes et connecter une sonde, Android demande votre accord. " +
                        "Vous gardez le choix : l’application reste utilisable hors ligne si vous en refusez.",
                    style = MaterialTheme.typography.bodyLarge
                )
            }
        }
        PermissionList()
        AppButton("Continuer", onDone, Modifier.fillMaxWidth(), Kind.Tonal, "chevron")
        Muted("Vous pourrez modifier ces choix à tout moment dans Paramètres, Autorisations.", Modifier.fillMaxWidth())
    }
}

// ------------------------------------------------------------------ Connexion et création de compte

@Composable
private fun AuthTabs(signup: Boolean, onSelect: (Boolean) -> Unit) {
    val c = LocalAppColors.current
    Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(14.dp)).background(c.infoSoft).padding(4.dp), horizontalArrangement = Arrangement.spacedBy(4.dp)) {
        listOf("Connexion" to false, "Créer un compte" to true).forEach { (label, isSignup) ->
            val selected = signup == isSignup
            Box(
                Modifier.weight(1f).heightIn(min = 48.dp).clip(RoundedCornerShape(11.dp))
                    .background(if (selected) MaterialTheme.colorScheme.primary else Color.Transparent)
                    .selectable(selected = selected, role = Role.Tab, onClick = { onSelect(isSignup) }),
                contentAlignment = Alignment.Center
            ) {
                Text(label, style = MaterialTheme.typography.labelLarge, color = if (selected) MaterialTheme.colorScheme.onPrimary else MaterialTheme.colorScheme.onSurface)
            }
        }
    }
}

@Composable
fun AuthScreen() {
    val vm = LocalVm.current
    val state by vm.state.collectAsState()
    var email by rememberSaveable { mutableStateOf("") }
    var password by rememberSaveable { mutableStateOf("") }
    var confirm by rememberSaveable { mutableStateOf("") }
    var terms by rememberSaveable { mutableStateOf(false) }
    val signup = state.authMode == AuthMode.SIGNUP
    val lock = if (state.loginError.startsWith("Trop")) vm.lockRemaining() else 0
    Column(
        Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding().imePadding().verticalScroll(rememberScrollState()).padding(horizontal = 24.dp, vertical = 24.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(22.dp)
    ) {
        Spacer(Modifier.height(8.dp))
        Appear(0) {
            Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(10.dp)) {
                BrandMark(96.dp)
                Text("Oubangui-SmartPro", style = MaterialTheme.typography.headlineMedium, fontWeight = FontWeight.Bold, modifier = Modifier.semantics { heading() })
                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    FlagMark(width = 24.dp)
                    Muted("Station scientifique de terrain", style = MaterialTheme.typography.bodyMedium)
                }
            }
        }
        Appear(1) {
            Glass(Modifier.fillMaxWidth().widthIn(max = 520.dp), strong = true, padding = 20.dp) {
                AuthTabs(signup) { vm.setAuthMode(if (it) AuthMode.SIGNUP else AuthMode.LOGIN) }
                Spacer(Modifier.height(16.dp))
                Text(if (signup) "Créer votre compte" else "Content de vous revoir", style = MaterialTheme.typography.titleLarge, modifier = Modifier.semantics { heading() })
                Muted(if (signup) "Quelques secondes suffisent pour commencer vos relevés." else "Connectez-vous pour retrouver vos relevés.", style = MaterialTheme.typography.bodyMedium)
                Spacer(Modifier.height(14.dp))
                Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
                    if (state.loginNotice.isNotEmpty()) Callout(state.loginNotice, "warn", "clock")
                    Field(email, { email = it }, "Adresse e-mail", keyboard = KeyboardType.Email, leading = "mail")
                    val check = if (signup && password.isNotEmpty()) checkPassword(password, normalizeEmail(email)) else null
                    Field(
                        password, { password = it }, "Mot de passe", password = true, maxLength = 200, leading = "lock",
                        supporting = check?.message, isError = check != null && !check.ok,
                        imeAction = if (signup) androidx.compose.ui.text.input.ImeAction.Next else androidx.compose.ui.text.input.ImeAction.Done,
                        onDone = { if (!signup) vm.login(email, password) }
                    )
                    if (signup) {
                        Field(confirm, { confirm = it }, "Confirmer le mot de passe", password = true, maxLength = 200, leading = "key")
                        CheckRow(terms, { terms = it }, "J’accepte les conditions d’utilisation et la politique de confidentialité.")
                        TextButton({ vm.openSheet(Sheet.Document(LegalDoc.TERMS)) }) { Text("Lire les conditions d’utilisation") }
                    }
                    val error = if (signup) state.signupError else state.loginError
                    if (error.isNotEmpty()) {
                        Callout(
                            if (lock > 0) "Trop de tentatives. Réessayez dans quelques instants." else error, "danger", "alert",
                            Modifier.fillMaxWidth().semantics { liveRegion = LiveRegionMode.Polite }
                        )
                    }
                    AppButton(
                        if (signup) "Créer mon compte" else "Se connecter",
                        { if (signup) vm.signup(email, password, confirm, terms) else vm.login(email, password) },
                        Modifier.fillMaxWidth().heightIn(min = 52.dp), Kind.Primary, if (signup) "key" else "lock", busy = state.authBusy
                    )
                    Muted(
                        "Vous restez connecté sur cet appareil : le mot de passe ne sera plus demandé à chaque ouverture. " +
                            "La connexion prend fin si vous vous déconnectez ou si vous effacez les données de l’application.",
                        Modifier.fillMaxWidth()
                    )
                }
            }
        }
        Appear(2) {
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.Center, verticalAlignment = Alignment.CenterVertically) {
                TextButton({ vm.openSheet(Sheet.Document(LegalDoc.PRIVACY)) }) { Text("Confidentialité") }
                TextButton({ vm.openSheet(Sheet.Document(LegalDoc.TERMS)) }) { Text("Conditions") }
                TextButton({ vm.openSheet(Sheet.Document(LegalDoc.SAFETY)) }) { Text("Sécurité") }
            }
        }
    }
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/ui/Entry.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/ui"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/ui/IconPaths.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.ui

/** Pictogrammes de l'application (grille 24 × 24, tracé de 2 unités, extrémités arrondies). */
val ICON_PATHS: Map<String, List<String>> = mapOf(
    "wifi-off" to listOf("M2 2l20 20M8.5 16.4a5 5 0 0 1 7 0M5 12.9a10 10 0 0 1 5.2-2.7M19 12.9a10 10 0 0 0-2-1.5M2 8.8a15 15 0 0 1 4.2-2.6M22 8.8a15 15 0 0 0-11.3-3.8M12 20h.01"),
    "eye" to listOf("M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12Z", "M9 12a3 3 0 1 0 6 0a3 3 0 1 0 -6 0z"),
    "eye-off" to listOf("M3 3l18 18M10.6 5.1A10 10 0 0 1 12 5c6.500 0 10 7 10 7a17 17 0 0 1-3 3.8M6.6 6.6A17 17 0 0 0 2 12s3.500 7 10 7a10 10 0 0 0 5.400-1.6M9.9 9.9a3 3 0 0 0 4.200 4.200"),
    "lock" to listOf("M6 11h12a2 2 0 0 1 2 2v6a2 2 0 0 1 -2 2h-12a2 2 0 0 1 -2 -2v-6a2 2 0 0 1 2 -2z", "M8 11V7a4 4 0 0 1 8 0v4"),
    "settings" to listOf("M4 6h10M18 6h2M4 12h2M10 12h10M4 18h10M18 18h2", "M14 6a2 2 0 1 0 4 0a2 2 0 1 0 -4 0z", "M6 12a2 2 0 1 0 4 0a2 2 0 1 0 -4 0z", "M14 18a2 2 0 1 0 4 0a2 2 0 1 0 -4 0z"),
    "camera" to listOf("M3 8a2 2 0 0 1 2-2h2.500L9 4h6l1.500 2H19a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2Z", "M8.5 13a3.5 3.5 0 1 0 7 0a3.5 3.5 0 1 0 -7 0z"),
    "mic" to listOf("M12 3h0a3 3 0 0 1 3 3v5a3 3 0 0 1 -3 3h-0a3 3 0 0 1 -3 -3v-5a3 3 0 0 1 3 -3z", "M5 11a7 7 0 0 0 14 0M12 18v3M9 21h6"),
    "folder" to listOf("M3 6a2 2 0 0 1 2-2h4l2 3h8a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2Z"),
    "compare" to listOf("M12 4v16M7 20h10M5 7h14M5 7l-3 7h6ZM19 7l-3 7h6Z"),
    "upload" to listOf("M12 15V3M7 8l5-5 5 5M4 15v4a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-4"),
    "download" to listOf("M12 3v12M7 10l5 5 5-5M4 15v4a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-4"),
    "book" to listOf("M12 6C10 4 6 4 3 5v14c3-1 7-1 9 1 2-2 6-2 9-1V5c-3-1-7-1-9 1ZM12 6v14"),
    "radar" to listOf("M3 12a9 9 0 1 0 18 0a9 9 0 1 0 -18 0z", "M7.5 12a4.5 4.5 0 1 0 9 0a4.5 4.5 0 1 0 -9 0z", "M12 12l6.400-6.400"),
    "alert" to listOf("M12 3 2 20h20ZM12 9v5M12 17h.01"),
    "close" to listOf("M6 6l12 12M18 6 6 18"),
    "save" to listOf("M5 3h11l5 5v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2ZM7 3v6h8V3M7 21v-7h10v7"),
    "key" to listOf("M3 15a5 5 0 1 0 10 0a5 5 0 1 0 -10 0z", "M11.500 11.500 21 2M16 7l3 3"),
    "sync" to listOf("M20 11a8 8 0 0 0-14-4L4 9M4 4v5h5M4 13a8 8 0 0 0 14 4l2-2M20 20v-5h-5"),
    "mail" to listOf("M5 5h14a2 2 0 0 1 2 2v10a2 2 0 0 1 -2 2h-14a2 2 0 0 1 -2 -2v-10a2 2 0 0 1 2 -2z", "m3 7 9 6 9-6"),
    "pin" to listOf("M12 22s7-6.200 7-12a7 7 0 0 0-14 0c0 5.800 7 12 7 12Z", "M9.5 10a2.5 2.5 0 1 0 5 0a2.5 2.5 0 1 0 -5 0z"),
    "plug" to listOf("M9 2v5M15 2v5M6 7h12v4a6 6 0 0 1-12 0ZM12 17v5"),
    "check" to listOf("m4 12 5 5L20 6"),
    "circle" to listOf("M5 12a7 7 0 1 0 14 0a7 7 0 1 0 -14 0z"),
    "info" to listOf("M3 12a9 9 0 1 0 18 0a9 9 0 1 0 -18 0z", "M12 11v6M12 7h.01"),
    "waves" to listOf("M2 7c2.500-3 5-3 7.500 0s5 3 7.500 0 3.500-2 5-1M2 13c2.500-3 5-3 7.500 0s5 3 7.500 0 3.500-2 5-1M2 19c2.500-3 5-3 7.500 0s5 3 7.500 0 3.500-2 5-1"),
    "cloud" to listOf("M7 19a5 5 0 0 1-.5-10A6 6 0 0 1 18 10a4.500 4.500 0 0 1-.5 9Z"),
    "speaker" to listOf("M4 9h4l5-4v14l-5-4H4ZM17 9a4 4 0 0 1 0 6M19.500 6.500a8 8 0 0 1 0 11"),
    "stop" to listOf("M7.5 6h9a1.5 1.5 0 0 1 1.5 1.5v9a1.5 1.5 0 0 1 -1.5 1.5h-9a1.5 1.5 0 0 1 -1.5 -1.5v-9a1.5 1.5 0 0 1 1.5 -1.5z"),
    "chevron" to listOf("m9 5 7 7-7 7"),
    "map" to listOf("M9 4 3 6v14l6-2 6 2 6-2V4l-6 2ZM9 4v14M15 6v14"),
    "qr" to listOf("M3 3h7v7H3ZM14 3h7v7h-7ZM3 14h7v7H3ZM14 14h3v3h-3ZM21 14v.01M21 18v3h-3M14 21v.01"),
    "trash" to listOf("M4 7h16M10 11v6M14 11v6M6 7l1 13a1 1 0 0 0 1 1h8a1 1 0 0 0 1-1l1-13M9 7V4h6v3"),
    "sun" to listOf("M8 12a4 4 0 1 0 8 0a4 4 0 1 0 -8 0z", "M12 2v2M12 20v2M2 12h2M20 12h2M5 5l1.500 1.500M17.500 17.500 19 19M5 19l1.500-1.500M17.500 6.500 19 5"),
    "moon" to listOf("M20 14.500A8.500 8.500 0 0 1 9.500 4a8.500 8.500 0 1 0 10.500 10.500Z"),
    "gear" to listOf("M8.8 12a3.2 3.2 0 1 0 6.4 0a3.2 3.2 0 1 0 -6.4 0z", "M10.3 2.8h3.4l.5 2.5 1.7.7 2.2-1.4 2.4 2.4-1.4 2.2.7 1.7 2.500.5v3.4l-2.500.5-.7 1.7 1.400 2.2-2.400 2.400-2.200-1.400-1.7.7-.5 2.500h-3.4l-.5-2.500-1.700-.7-2.200 1.400-2.400-2.400 1.400-2.200-.7-1.700-2.500-.5v-3.4l2.500-.5.7-1.700-1.400-2.200 2.400-2.400 2.200 1.400 1.700-.7Z"),
    "more" to listOf("M12 5h.01M12 12h.01M12 19h.01"),
    "search" to listOf("M4 10.5a6.5 6.5 0 1 0 13 0a6.5 6.5 0 1 0 -13 0z", "m15.5 15.5 5 5"),
    "plus" to listOf("M12 5v14M5 12h14"),
    "drop" to listOf("M12 3s6.500 7 6.500 11.500a6.500 6.500 0 0 1-13 0C5.500 10 12 3 12 3Z"),
    "logout" to listOf("M9 4H5a2 2 0 0 0-2 2v12a2 2 0 0 0 2 2h4M15 8l4 4-4 4M19 12H9"),
    "external" to listOf("M14 4h6v6M20 4l-9 9M18 14v5a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1h5"),
    "home" to listOf("M3 11 12 3l9 8M5 9.500V20a1 1 0 0 0 1 1h4v-6h4v6h4a1 1 0 0 0 1-1V9.500"),
    "list" to listOf("M8 6h13M8 12h13M8 18h13", "M2.8 6a1 1 0 1 0 2 0a1 1 0 1 0 -2 0z", "M2.8 12a1 1 0 1 0 2 0a1 1 0 1 0 -2 0z", "M2.8 18a1 1 0 1 0 2 0a1 1 0 1 0 -2 0z"),
    "chart" to listOf("M5 20v-8M12 20V5M19 20v-12M3 20h18"),
    "flask" to listOf("M9 3h6M10 3v6L4.500 19a1.500 1.500 0 0 0 1.300 2.200h12.400a1.500 1.500 0 0 0 1.300-2.200L14 9V3M7.500 15h9"),
    "sparkle" to listOf("m11 3 1.900 5.100L18 10l-5.100 1.900L11 17l-1.900-5.100L4 10l5.100-1.900ZM19 15l.7 1.800 1.800.7-1.800.7L19 20l-.7-1.800-1.800-.7 1.800-.7Z"),
    "chat" to listOf("M5 4h14a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H9l-5 4V5a1 1 0 0 1 1-1ZM8 9h8M8 12h5"),
    "send" to listOf("M21 3 10 14M21 3l-7 18-4-7-7-4Z"),
    "image" to listOf("M5 4h14a2 2 0 0 1 2 2v12a2 2 0 0 1 -2 2h-14a2 2 0 0 1 -2 -2v-12a2 2 0 0 1 2 -2z", "M7.2 10a1.8 1.8 0 1 0 3.6 0a1.8 1.8 0 1 0 -3.6 0z", "m21 16-5-5-9 9"),
    "clock" to listOf("M3 12a9 9 0 1 0 18 0a9 9 0 1 0 -18 0z", "M12 7v5l3 2"),
    "shield" to listOf("M12 3 4 6v6c0 4.500 3.200 8 8 9 4.800-1 8-4.500 8-9V6ZM9 12l2 2 4-4"),
    "database" to listOf("M4 5a8 3 0 1 0 16 0a8 3 0 1 0 -16 0z", "M4 5v6c0 1.700 3.600 3 8 3s8-1.300 8-3V5M4 11v6c0 1.700 3.600 3 8 3s8-1.300 8-3v-6")
)
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/ui/IconPaths.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/ui"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/ui/Markdown.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

sealed class MdBlock {
    class Heading(val level: Int, val text: String) : MdBlock()
    class Para(val text: String) : MdBlock()
    class Bullet(val text: String, val indent: Int) : MdBlock()
    class Numbered(val number: String, val text: String) : MdBlock()
    class Quote(val blocks: List<MdBlock>) : MdBlock()
    object Rule : MdBlock()
}

private val HEADING_RE = Regex("^(#{1,6})\\s+(.*)$")
private val RULE_RE = Regex("^\\s*(-{3,}|\\*{3,}|_{3,})\\s*$")
private val BULLET_RE = Regex("^(\\s*)[*+-]\\s+(.*)$")
private val NUMBER_RE = Regex("^\\s*(\\d+)[.)]\\s+(.*)$")
private val MATH_RE = Regex("""\$([^$]+)\$""")
private val TEXT_CMD_RE = Regex("""\\text\{([^}]*)\}""")

/** Formules LaTeX simples des documents (ex. « $2\text{ mg/L}$ ») : on garde le contenu lisible. */
private fun cleanMath(s: String): String = MATH_RE.replace(s) { m ->
    TEXT_CMD_RE.replace(m.groupValues[1]) { it.groupValues[1] }.replace("\\,", " ").replace("\\ ", " ").replace("\\", "")
}

private fun isBlockStart(line: String): Boolean =
    line.startsWith(">") || HEADING_RE.matches(line) || RULE_RE.matches(line) || BULLET_RE.matches(line) || NUMBER_RE.matches(line)

fun parseMarkdown(source: String): List<MdBlock> {
    val lines = source.replace("\r\n", "\n").replace('\r', '\n').split("\n")
    val out = mutableListOf<MdBlock>()
    var i = 0
    while (i < lines.size) {
        val line = lines[i]
        if (line.isBlank()) { i++; continue }
        if (line.startsWith(">")) {
            val inner = mutableListOf<String>()
            while (i < lines.size && lines[i].startsWith(">")) {
                inner += lines[i].removePrefix(">").removePrefix(" ")
                i++
            }
            out += MdBlock.Quote(parseMarkdown(inner.joinToString("\n")))
            continue
        }
        val heading = HEADING_RE.find(line)
        if (heading != null) {
            out += MdBlock.Heading(heading.groupValues[1].length, heading.groupValues[2].trim())
            i++
            continue
        }
        if (RULE_RE.matches(line)) { out += MdBlock.Rule; i++; continue }
        val bullet = BULLET_RE.find(line)
        if (bullet != null) {
            out += MdBlock.Bullet(bullet.groupValues[2].trim(), bullet.groupValues[1].length / 2)
            i++
            continue
        }
        val number = NUMBER_RE.find(line)
        if (number != null) {
            out += MdBlock.Numbered(number.groupValues[1], number.groupValues[2].trim())
            i++
            continue
        }
        val paragraph = StringBuilder()
        while (i < lines.size && lines[i].isNotBlank() && (paragraph.isEmpty() || !isBlockStart(lines[i]))) {
            val l = lines[i]
            paragraph.append(l.trimEnd())
            paragraph.append(if (l.endsWith("  ")) "\n" else " ")
            i++
        }
        out += MdBlock.Para(paragraph.toString().trim())
    }
    return out
}

private fun AnnotatedString.Builder.appendInline(s: String, codeBg: Color) {
    var i = 0
    while (i < s.length) {
        val c = s[i]
        if (s.startsWith("**", i)) {
            val end = s.indexOf("**", i + 2)
            if (end > i + 2) {
                withStyle(SpanStyle(fontWeight = FontWeight.Bold)) { appendInline(s.substring(i + 2, end), codeBg) }
                i = end + 2
            } else {
                append("**")
                i += 2
            }
        } else if (c == '*' && i + 1 < s.length && !s[i + 1].isWhitespace()) {
            val end = s.indexOf('*', i + 1)
            if (end > i + 1 && !s[end - 1].isWhitespace()) {
                withStyle(SpanStyle(fontStyle = FontStyle.Italic)) { appendInline(s.substring(i + 1, end), codeBg) }
                i = end + 1
            } else {
                append(c)
                i++
            }
        } else if (c == '`') {
            val end = s.indexOf('`', i + 1)
            if (end > i + 1) {
                withStyle(SpanStyle(fontFamily = FontFamily.Monospace, background = codeBg, fontSize = 13.sp)) { append(s.substring(i + 1, end)) }
                i = end + 1
            } else {
                append(c)
                i++
            }
        } else {
            append(c)
            i++
        }
    }
}

private fun inline(s: String, codeBg: Color): AnnotatedString = buildAnnotatedString { appendInline(cleanMath(s), codeBg) }

@Composable
private fun RenderBlock(b: MdBlock, codeBg: Color) {
    val c = LocalAppColors.current
    when (b) {
        is MdBlock.Heading -> {
            val style = when (b.level) {
                1 -> MaterialTheme.typography.headlineMedium
                2 -> MaterialTheme.typography.titleLarge
                else -> MaterialTheme.typography.titleMedium
            }
            Column(Modifier.padding(top = if (b.level <= 2) 10.dp else 4.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                Text(inline(b.text, codeBg), style = style, color = if (b.level == 1) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.onSurface)
                if (b.level <= 2) Box(Modifier.fillMaxWidth().height(1.dp).background(c.line))
            }
        }
        is MdBlock.Para -> Text(inline(b.text, codeBg), style = MaterialTheme.typography.bodyLarge, color = MaterialTheme.colorScheme.onSurface)
        is MdBlock.Bullet -> Row(Modifier.padding(start = (b.indent * 16).dp), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            Text("•", color = MaterialTheme.colorScheme.primary, style = MaterialTheme.typography.bodyLarge)
            Text(inline(b.text, codeBg), style = MaterialTheme.typography.bodyLarge, modifier = Modifier.weight(1f))
        }
        is MdBlock.Numbered -> Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            Text(b.number + ".", color = MaterialTheme.colorScheme.primary, fontWeight = FontWeight.Bold, style = MaterialTheme.typography.bodyLarge)
            Text(inline(b.text, codeBg), style = MaterialTheme.typography.bodyLarge, modifier = Modifier.weight(1f))
        }
        is MdBlock.Quote -> Row(
            Modifier.fillMaxWidth().height(IntrinsicSize.Min).clip(RoundedCornerShape(14.dp)).background(c.infoSoft)
        ) {
            Box(Modifier.width(4.dp).fillMaxHeight().background(MaterialTheme.colorScheme.primary))
            Column(Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                b.blocks.forEach { RenderBlock(it, codeBg) }
            }
        }
        is MdBlock.Rule -> Box(Modifier.fillMaxWidth().height(1.dp).background(c.line))
    }
}

/** Lecture d'un document Markdown : titres, listes, citations, gras, italique, code, défilement assuré par le parent. */
@Composable
fun MarkdownView(text: String, modifier: Modifier = Modifier) {
    val blocks = remember(text) { parseMarkdown(text) }
    val codeBg = LocalAppColors.current.glassFillStrong
    Column(modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        blocks.forEachIndexed { index, block ->
            if (index < 10) Appear(index) { RenderBlock(block, codeBg) } else RenderBlock(block, codeBg)
        }
    }
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/ui/Markdown.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/ui"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/ui/Root.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.ui

import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.selection.selectable

import androidx.activity.ComponentActivity
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Text
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.IntState
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import cf.oubangui.smartpro.OubanguiApp
import cf.oubangui.smartpro.device.PermGroup
import cf.oubangui.smartpro.device.PermState
import cf.oubangui.smartpro.device.Perms
import cf.oubangui.smartpro.vm.AppViewModel
import cf.oubangui.smartpro.vm.Sheet
import cf.oubangui.smartpro.vm.ToastMsg
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

val LocalVm = staticCompositionLocalOf<AppViewModel> { error("AppViewModel non fourni") }
val LocalPermissions = staticCompositionLocalOf<PermissionBridge> { error("PermissionBridge non fourni") }

/** Pont entre Compose et le système d'autorisations (le lanceur vit dans l'activité). */
class PermissionBridge(
    val activity: ComponentActivity,
    private val version: IntState,
    private val requester: (List<String>, (Map<String, Boolean>) -> Unit) -> Unit
) {
    /** Lire cette valeur dans une composition la fait se recalculer après chaque réponse du système. */
    val revision: Int get() = version.intValue

    private val prefs get() = (activity.application as OubanguiApp).prefs

    fun granted(permission: String): Boolean = Perms.granted(activity, permission)

    fun request(permissions: List<String>, onDone: (Map<String, Boolean>) -> Unit = {}) = requester(permissions, onDone)

    fun state(group: PermGroup): PermState = Perms.state(activity, group, prefs.permissionsAsked)

    fun requestable(): List<String> = Perms.requestable(activity, prefs.permissionsAsked)

    /** Exécute l'action si l'autorisation est accordée (en la demandant au besoin) ; sinon appelle onDenied. */
    fun ensure(permissions: List<String>, any: Boolean = false, onDenied: () -> Unit = {}, onGranted: () -> Unit) {
        val ok = { if (any) permissions.any { granted(it) } else permissions.all { granted(it) } }
        if (ok()) onGranted() else request(permissions) { if (ok()) onGranted() else onDenied() }
    }

    fun openSettings() = Perms.openAppSettings(activity)
}

@Composable
fun AppRoot(vm: AppViewModel, bridge: PermissionBridge) {
    val state by vm.state.collectAsState()
    OubanguiTheme(state.theme, state.fontScale) {
        CompositionLocalProvider(LocalVm provides vm, LocalPermissions provides bridge) {
            var splash by remember { mutableStateOf(true) }
            LaunchedEffect(Unit) {
                delay(1100)
                splash = false
            }
            // Première ouverture : l'écran d'autorisations suit l'accueil. Ouvertures suivantes : demande directe.
            var permissionStep by remember { mutableStateOf(false) }
            val startedOnboarded = remember { state.onboardingDone }
            LaunchedEffect(Unit) {
                if (startedOnboarded) {
                    val missing = bridge.requestable()
                    if (missing.isNotEmpty()) bridge.request(missing)
                }
            }
            Box(Modifier.fillMaxSize()) {
                OceanBackground()
                AnimatedContent(
                    targetState = when {
                        !state.onboardingDone -> 0
                        permissionStep -> 3
                        state.userEmail == null -> 1
                        else -> 2
                    },
                    transitionSpec = { fadeIn(tween(420)) togetherWith fadeOut(tween(260)) },
                    label = "stage"
                ) { stage ->
                    when (stage) {
                        0 -> OnboardingScreen(onStart = { permissionStep = true })
                        3 -> PermissionsScreen(onDone = { permissionStep = false })
                        1 -> AuthScreen()
                        else -> DashboardScreen()
                    }
                }
                SheetHost()
                ToastHost(Modifier.align(Alignment.BottomCenter))
                AnimatedVisibility(splash, enter = fadeIn(), exit = fadeOut(tween(450))) { SplashOverlay() }
            }
        }
    }
}

@Composable
private fun SplashOverlay() {
    val c = LocalAppColors.current
    val armed = rememberArmed()
    Box(Modifier.fillMaxSize().background(Color(0xFF083A63)), contentAlignment = Alignment.Center) {
        Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(14.dp)) {
            BrandMark(96.dp)
            Text("Oubangui-SmartPro", color = Color.White, style = MaterialTheme.typography.headlineMedium)
            Text("Station scientifique de terrain", color = Color(0xFFBFE3D2))
            Text("Version 7.1", color = Color(0xFFBFD7EA), style = MaterialTheme.typography.labelLarge)
        }
    }
}

// ------------------------------------------------------------------ Messages

@Composable
private fun ToastHost(modifier: Modifier = Modifier) {
    val vm = LocalVm.current
    var current by remember { mutableStateOf<ToastMsg?>(null) }
    LaunchedEffect(Unit) {
        vm.toasts.collect { t ->
            current = t
            delay(t.durationMs)
            if (current?.id == t.id) current = null
        }
    }
    val t = current
    Box(modifier.fillMaxWidth().navigationBarsPadding().padding(start = 16.dp, end = 16.dp, bottom = 92.dp), contentAlignment = Alignment.BottomCenter) {
        AnimatedVisibility(
            visible = t != null,
            enter = fadeIn(tween(220)) + slideInVertically(tween(260)) { it / 2 },
            exit = fadeOut(tween(200)) + slideOutVertically(tween(220)) { it / 2 }
        ) {
            val shown = t
            if (shown != null) {
                Glass(
                    Modifier.semantics { liveRegion = if (shown.assertive) LiveRegionMode.Assertive else LiveRegionMode.Polite },
                    strong = true, padding = 14.dp, tint = if (shown.assertive) LocalAppColors.current.warn else null,
                    onClick = { current = null }
                ) {
                    Text(shown.message, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurface)
                }
            }
        }
    }
}

// ------------------------------------------------------------------ Feuilles

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SheetFrame(title: String, onClose: () -> Unit, content: @Composable ColumnScope.(close: () -> Unit) -> Unit) {
    val state = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    val scope = rememberCoroutineScope()
    val close: () -> Unit = { scope.launch { state.hide() }.invokeOnCompletion { onClose() } }
    ModalBottomSheet(
        onDismissRequest = onClose,
        sheetState = state,
        containerColor = MaterialTheme.colorScheme.surface,
        contentColor = MaterialTheme.colorScheme.onSurface
    ) {
        Row(Modifier.fillMaxWidth().padding(start = 20.dp, end = 8.dp), verticalAlignment = Alignment.CenterVertically) {
            Text(title, style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.Bold, modifier = Modifier.weight(1f))
            IconButton(close, Modifier.semantics { contentDescription = "Fermer" }) { Ico("close", size = 22.dp) }
        }
        androidx.compose.material3.HorizontalDivider(Modifier.padding(top = 4.dp), color = LocalAppColors.current.line)
        Column(
            Modifier.weight(1f, fill = false).fillMaxWidth().verticalScroll(rememberScrollState())
                .padding(horizontal = 20.dp).padding(top = 6.dp, bottom = 24.dp).imePadding().navigationBarsPadding(),
            verticalArrangement = Arrangement.spacedBy(14.dp)
        ) { content(close) }
    }
}

@Composable
private fun SheetHost() {
    val vm = LocalVm.current
    val state by vm.state.collectAsState()
    val sheet = state.sheet ?: return
    val onClose = { vm.closeSheet() }
    key(sheet) {
        when (sheet) {
            is Sheet.Observation -> SheetFrame("Nouvelle observation", onClose) { ObservationSheet(it) }
            is Sheet.Detail -> SheetFrame("Fiche du relevé", onClose) { DetailSheet(sheet.id, it) }
            is Sheet.Settings -> SheetFrame("Paramètres", onClose) { SettingsSheet(it) }
            is Sheet.Assistant -> SheetFrame("Assistant scientifique", onClose) { AssistantSheet() }
            is Sheet.PhotoAi -> SheetFrame("Identification par photo", onClose) { PhotoAiSheet(it) }
            is Sheet.Diagnostic -> SheetFrame("Diagnostic de l’appareil", onClose) { DiagnosticSheet() }
            is Sheet.Export -> SheetFrame("Exports et importations", onClose) { ExportSheet() }
            is Sheet.Glossary -> SheetFrame("Encyclopédie aquatique", onClose) { GlossarySheet() }
            is Sheet.Radar -> SheetFrame("Radar local", onClose) { RadarSheet() }
            is Sheet.Comparator -> SheetFrame("Comparateur de relevés", onClose) { ComparatorSheet() }
            is Sheet.Emergency -> SheetFrame("Alerte écologique", onClose) { EmergencySheet() }
            is Sheet.Feedback -> SheetFrame("S’il y a un problème", onClose) { FeedbackSheet() }
            is Sheet.QrScan -> SheetFrame("Recevoir un relevé par QR Code", onClose) { QrScanSheet() }
            is Sheet.Qr -> SheetFrame("QR Code du relevé", onClose) { QrShowSheet(sheet.id) }
            is Sheet.Methods -> SheetFrame("Méthodes et sources", onClose) { MethodsSheet() }
            is Sheet.Terms -> SheetFrame("Conditions d’utilisation", onClose) { TermsSheet() }
            is Sheet.About -> SheetFrame("À propos de l’application", onClose) { AboutSheet() }
            is Sheet.Legal -> SheetFrame("Informations légales, sécurité et guide", onClose) { LegalHubSheet() }
            is Sheet.Document -> SheetFrame(sheet.doc.title, onClose) { DocumentSheet(sheet.doc) }
        }
    }
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/ui/Root.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/ui"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/ui/SheetsDetail.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.ui

import android.Manifest
import android.content.Intent
import android.net.Uri
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.Preview
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.view.PreviewView
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.core.content.ContextCompat
import androidx.lifecycle.compose.LocalLifecycleOwner
import cf.oubangui.smartpro.core.fix
import cf.oubangui.smartpro.core.fmt
import cf.oubangui.smartpro.core.fmtDate
import cf.oubangui.smartpro.core.isNum
import cf.oubangui.smartpro.data.isUrgence
import cf.oubangui.smartpro.data.measure
import cf.oubangui.smartpro.data.taxonName
import cf.oubangui.smartpro.data.title
import cf.oubangui.smartpro.domain.MEASURES
import cf.oubangui.smartpro.domain.qcFlag
import cf.oubangui.smartpro.io.QrAnalyzer
import cf.oubangui.smartpro.io.QrShare
import cf.oubangui.smartpro.vm.Sheet
import cf.oubangui.smartpro.vm.deleteReport
import cf.oubangui.smartpro.vm.fmtTemperature
import cf.oubangui.smartpro.vm.identifyDetail
import cf.oubangui.smartpro.vm.onQrScanned
import cf.oubangui.smartpro.vm.saveReportName
import cf.oubangui.smartpro.vm.setQrStatus
import cf.oubangui.smartpro.vm.verifyReport
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.util.concurrent.Executors

// ------------------------------------------------------------------ Fiche d'un relevé

@Composable
fun DetailSheet(id: String, close: () -> Unit) {
    val vm = LocalVm.current
    val app by vm.state.collectAsState()
    val ctx = LocalContext.current
    val r = app.reports.firstOrNull { it.id == id }
    if (r == null) {
        Callout("Relevé introuvable.", "warn", "info")
        return
    }
    val units = app.profile.units
    val sci = r.taxonName()
    var name by rememberSaveable(r.id, sci) { mutableStateOf(sci) }
    var busyName by remember { mutableStateOf(false) }
    var busyIdentify by remember { mutableStateOf(false) }
    var confirmDelete by remember { mutableStateOf(false) }

    if (r.photos.isNotEmpty()) {
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            r.photos.forEachIndexed { i, p ->
                PhotoImage(p, Modifier.weight(1f).aspectRatio(if (r.photos.size == 1) 1.4f else 1f).clip(RoundedCornerShape(18.dp)), maxSide = 900, description = "Photo ${i + 1} sur ${r.photos.size}")
            }
        }
    }
    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
        Text(r.title(), style = MaterialTheme.typography.headlineMedium)
        if (sci.isNotEmpty()) {
            Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                Text(sci, fontStyle = FontStyle.Italic, style = MaterialTheme.typography.titleMedium)
                if (r.authorship.isNotEmpty()) Muted(r.authorship, style = MaterialTheme.typography.bodyMedium)
            }
        }
        Wrap(spacing = 6.dp) {
            StatusPill(r)
            if (r.iucn.isNotEmpty()) IucnPill(r.iucn)
            if (r.aphiaID != null) Pill("WoRMS " + r.aphiaID, "info")
        }
    }
    val conf = r.confidence
    if (conf != null && isNum(conf)) {
        val pct = conf.coerceIn(0.0, 100.0)
        Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
            ConfidenceBar(pct)
            Muted("Confiance déclarée par l’analyse : " + fmt(pct, 0) + " %")
        }
    }

    Glass(Modifier.fillMaxWidth(), padding = 14.dp) {
        @Composable fun row(label: String, value: String?) { if (!value.isNullOrEmpty()) LabeledRow(label, value) }
        row("Date", fmtDate(r.date))
        row("Lieu", r.locality)
        row("Habitat", r.habitat)
        row("Altitude", if (isNum(r.altitude)) fmt(r.altitude, 0) + " m" else null)
        if (r.lat != null && r.lon != null) {
            row("Coordonnées", fix(r.lat, 5) + ", " + fix(r.lon, 5) + (if (isNum(r.gpsAccuracy) && r.gpsAccuracy!! >= 1) " (± " + Math.round(r.gpsAccuracy) + " m)" else ""))
        }
        row("Famille", r.taxonomy?.family)
        row("Individus", r.individualCount?.toString())
        MEASURES.forEach { m ->
            val v = r.measure(m.key)
            if (isNum(v)) {
                val shown = if (m.key == "temperature") fmtTemperature(v, units) + (if (!r.temperatureSource.isNullOrEmpty()) " (" + r.temperatureSource + ")" else "")
                else fmt(v, 2) + (if (m.unit.isNotEmpty()) " " + m.unit else "")
                row(m.label, shown + " · QC " + qcFlag(m, v))
            }
        }
        if (isNum(r.oxygenSat)) row("Saturation en oxygène", fmt(r.oxygenSat) + " %")
        val env = r.env
        if (env != null && isNum(env.discharge)) row("Débit modélisé", fmt(env.discharge, 0) + " m³/s")
        if (env != null && isNum(env.airTemp)) row("Température de l’air", fmtTemperature(env.airTemp, units))
        row("Identifié par", r.identifiedBy)
        row("Méthode", r.identificationMethod)
        if (app.serviceEnabled) row("Synchronisé", if (r.synced) "Oui" else "En attente")
    }

    val text = r.scientificReport.ifEmpty { r.reportText.ifEmpty { r.summary } }
    if (text.isNotEmpty()) Text(text, style = MaterialTheme.typography.bodyLarge)
    if (r.notes.isNotEmpty()) {
        Text("Notes de terrain", style = MaterialTheme.typography.titleMedium)
        Text(r.notes, style = MaterialTheme.typography.bodyLarge)
    }
    if (r.suggestion.isNotEmpty()) Callout("Proposition de l’analyse assistée : " + r.suggestion, "", "sparkle")
    if (r.audioSummary.isNotEmpty() || text.isNotEmpty()) {
        AppButton("Écouter le résumé", { vm.speakOnDemand(r.audioSummary.ifEmpty { text.take(400) }) }, Modifier.fillMaxWidth(), Kind.Quiet, "speaker")
    }

    if (!r.isUrgence) {
        Glass(Modifier.fillMaxWidth(), padding = 14.dp) {
            SectionTitle("Identification", "flask")
            Spacer(Modifier.height(10.dp))
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Field(name, { name = it }, "Nom scientifique", maxLength = 120)
                AppButton("Contrôler et enregistrer le nom", { busyName = true; vm.saveReportName(r.id, name) { busyName = false } }, Modifier.fillMaxWidth(), Kind.Tonal, "save", busy = busyName)
                if (sci.isNotEmpty() && r.identificationStatus != "verified") {
                    AppButton("Valider l’identification", { vm.verifyReport(r.id) }, Modifier.fillMaxWidth(), Kind.Primary, "check")
                }
            }
        }
        if (r.photos.isNotEmpty()) {
            AppButton("Identifier par l’image", { busyIdentify = true; vm.identifyDetail(r.id) { busyIdentify = false } }, Modifier.fillMaxWidth(), Kind.Tonal, "camera", busy = busyIdentify, enabled = app.serviceEnabled && app.online)
            if (!app.serviceEnabled) Muted("Aucun serveur n’est connecté : cette fonction est indisponible.")
            else if (!app.online) Muted("Hors ligne : cette fonction nécessite une connexion.")
        }
    }
    ActionMenu("Plus d’actions", "more", buildList {
        if (r.lat != null && r.lon != null) add(MenuAction("Voir sur la carte", "map") {
            val url = "https://www.openstreetmap.org/?mlat=" + r.lat + "&mlon=" + r.lon + "#map=14/" + r.lat + "/" + r.lon
            try { ctx.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url))) } catch (e: Exception) { vm.toast("Aucune application pour ouvrir la carte.", true) }
        })
        add(MenuAction("Partager par QR Code", "qr") { vm.openSheet(Sheet.Qr(r.id)) })
        add(MenuAction("Supprimer ce relevé", "trash", danger = true) { confirmDelete = true })
    })

    if (confirmDelete) {
        AlertDialog(
            onDismissRequest = { confirmDelete = false },
            title = { Text("Supprimer ce relevé ?") },
            text = { Text("Le relevé et ses photographies seront effacés de cet appareil. Cette action est définitive.") },
            confirmButton = { TextButton({ confirmDelete = false; vm.deleteReport(r.id) }) { Text("Supprimer", color = MaterialTheme.colorScheme.error) } },
            dismissButton = { TextButton({ confirmDelete = false }) { Text("Annuler") } }
        )
    }
}

// ------------------------------------------------------------------ QR Code d'un relevé

@Composable
fun QrShowSheet(id: String) {
    val vm = LocalVm.current
    val app by vm.state.collectAsState()
    val r = app.reports.firstOrNull { it.id == id }
    if (r == null) {
        Callout("Relevé introuvable.", "warn", "info")
        return
    }
    val bitmap by produceState<ImageBitmap?>(null, r.id) {
        value = withContext(Dispatchers.Default) { QrShare.bitmap(r)?.asImageBitmap() }
    }
    Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text(r.title(), style = MaterialTheme.typography.titleLarge)
        val b = bitmap
        if (b != null) {
            Image(b, "QR Code du relevé " + r.title(), Modifier.size(288.dp).clip(RoundedCornerShape(18.dp)).background(Color.White).padding(10.dp))
        } else Skeleton(5)
        Muted("Sur l’autre appareil : menu, « Scanner un QR Code ». Le code contient le relevé sans photographie.", Modifier.fillMaxWidth())
        AppButton("Retour au relevé", { vm.openSheet(Sheet.Detail(r.id)) }, Modifier.fillMaxWidth(), Kind.Quiet, "chevron")
    }
}

// ------------------------------------------------------------------ Scanner de QR Code

@Composable
private fun QrCamera(onText: (String) -> Unit, onReady: () -> Unit) {
    val lifecycleOwner = LocalLifecycleOwner.current
    val executor = remember { Executors.newSingleThreadExecutor() }
    DisposableEffect(Unit) { onDispose { executor.shutdown() } }
    AndroidView(
        factory = { c ->
            val view = PreviewView(c).apply { scaleType = PreviewView.ScaleType.FILL_CENTER }
            val future = ProcessCameraProvider.getInstance(c)
            future.addListener({
                try {
                    val provider = future.get()
                    val preview = Preview.Builder().build()
                    preview.setSurfaceProvider(view.surfaceProvider)
                    val analysis = ImageAnalysis.Builder().setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST).build()
                    analysis.setAnalyzer(executor, QrAnalyzer(onText))
                    provider.unbindAll()
                    provider.bindToLifecycle(lifecycleOwner, CameraSelector.DEFAULT_BACK_CAMERA, preview, analysis)
                    onReady()
                } catch (e: Exception) {
                    // Caméra indisponible : le message d'état l'indique.
                }
            }, ContextCompat.getMainExecutor(c))
            view
        },
        modifier = Modifier.fillMaxWidth().aspectRatio(1f).clip(RoundedCornerShape(22.dp))
    )
}

@Composable
fun QrScanSheet() {
    val vm = LocalVm.current
    val bridge = LocalPermissions.current
    val scan by vm.qrScan.collectAsState()
    var granted by remember { mutableStateOf(bridge.granted(Manifest.permission.CAMERA)) }
    var denied by remember { mutableStateOf(false) }
    LaunchedEffect(Unit) {
        if (!granted) bridge.ensure(listOf(Manifest.permission.CAMERA), onDenied = { denied = true }) { granted = true }
    }
    Muted("Placez le QR Code d’un relevé Oubangui-SmartPro dans le cadre. L’import est automatique.", style = MaterialTheme.typography.bodyMedium)
    if (granted) {
        QrCamera(onText = { vm.onQrScanned(it) }, onReady = { vm.setQrStatus("Orientez la caméra vers le QR Code.") })
        Callout(scan.status, "", "qr")
    } else {
        Callout(if (denied) "Accès à la caméra refusé. Autorisez-la dans les paramètres du téléphone pour scanner un QR Code." else "Autorisation de la caméra en attente…", if (denied) "warn" else "", "camera")
        if (denied) AppButton("Ouvrir les paramètres du téléphone", { bridge.openSettings() }, Modifier.fillMaxWidth(), Kind.Quiet, "gear")
    }
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/ui/SheetsDetail.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/ui"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/ui/SheetsObservation.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.ui

import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.selection.selectable

import android.Manifest
import android.annotation.SuppressLint
import android.bluetooth.BluetoothDevice
import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.snap
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.core.content.FileProvider
import cf.oubangui.smartpro.core.fmt
import cf.oubangui.smartpro.core.isNum
import cf.oubangui.smartpro.core.parseInput
import cf.oubangui.smartpro.data.PhotoLimits
import cf.oubangui.smartpro.domain.HABITATS
import cf.oubangui.smartpro.domain.MEASURES
import cf.oubangui.smartpro.domain.QcLevel
import cf.oubangui.smartpro.domain.assessWater
import cf.oubangui.smartpro.domain.qcFlag
import cf.oubangui.smartpro.domain.sitePressure
import cf.oubangui.smartpro.vm.Sheet
import cf.oubangui.smartpro.vm.bleConnect
import cf.oubangui.smartpro.vm.bleDismiss
import cf.oubangui.smartpro.vm.bleScan
import cf.oubangui.smartpro.vm.fmtTemperature
import cf.oubangui.smartpro.vm.obsCheckName
import cf.oubangui.smartpro.vm.obsLocate
import cf.oubangui.smartpro.vm.obsMeasureValues
import cf.oubangui.smartpro.vm.paiReset
import cf.oubangui.smartpro.vm.paiRun
import cf.oubangui.smartpro.vm.paiUpdate
import cf.oubangui.smartpro.vm.removePhoto
import cf.oubangui.smartpro.vm.resetObservation
import cf.oubangui.smartpro.vm.saveObservation
import cf.oubangui.smartpro.vm.seaEstimate
import cf.oubangui.smartpro.vm.setObsValue
import cf.oubangui.smartpro.vm.updateObs
import cf.oubangui.smartpro.vm.addPhotos
import java.io.File

private val LOCATION_PERMS = listOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION)

// ------------------------------------------------------------------ Éléments partagés

@Composable
fun SuccessMark(modifier: Modifier = Modifier) {
    val reduced = LocalReducedMotion.current
    val armed = rememberArmed()
    val s by animateFloatAsState(if (armed) 1f else 0.2f, if (reduced) snap() else spring(Spring.DampingRatioMediumBouncy, Spring.StiffnessLow), label = "success")
    Box(modifier.size(72.dp).scale(s).clip(CircleShape).background(LocalAppColors.current.okSoft), contentAlignment = Alignment.Center) {
        Ico("check", tint = LocalAppColors.current.ok, size = 38.dp)
    }
}

@Composable
fun LoadingBlock(label: String) {
    Column(Modifier.fillMaxWidth().padding(vertical = 28.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(14.dp)) {
        LiquidGauge(0.62f, "…", "analyse", size = 110.dp)
        Text(label, style = MaterialTheme.typography.titleMedium)
        Muted("Vos données restent enregistrées sur l’appareil, même si l’analyse échoue.")
    }
}

@Composable
fun Dropdown(label: String, value: String, options: List<String>, onSelect: (String) -> Unit, modifier: Modifier = Modifier.fillMaxWidth()) {
    var open by remember { mutableStateOf(false) }
    Box(modifier) {
        Field(value.ifEmpty { "Non précisé" }, {}, label, Modifier.fillMaxWidth(), enabled = false, supporting = null)
        Box(Modifier.matchParentSize().clip(RoundedCornerShape(16.dp)).clickable { open = true })
        DropdownMenu(open, { open = false }) {
            DropdownMenuItem(text = { Text("Non précisé") }, onClick = { onSelect(""); open = false })
            options.forEach { o -> DropdownMenuItem(text = { Text(o) }, onClick = { onSelect(o); open = false }) }
        }
    }
}

class PhotoActions(val camera: () -> Unit, val gallery: () -> Unit)

/** Prise de vue (fichier temporaire partagé par FileProvider) et choix dans la galerie (sélecteur de photos du système). */
@Composable
fun rememberPhotoActions(target: Int): PhotoActions {
    val ctx = LocalContext.current
    val vm = LocalVm.current
    val bridge = LocalPermissions.current
    var pending by remember { mutableStateOf<Uri?>(null) }
    val camera = rememberLauncherForActivityResult(ActivityResultContracts.TakePicture()) { ok ->
        val u = pending
        pending = null
        if (ok && u != null) vm.addPhotos(target, listOf(u), true)
    }
    val gallery = rememberLauncherForActivityResult(ActivityResultContracts.PickMultipleVisualMedia(PhotoLimits.MAX_PHOTOS)) { uris ->
        if (uris.isNotEmpty()) vm.addPhotos(target, uris.take(PhotoLimits.MAX_PHOTOS), false)
    }
    return PhotoActions(
        camera = {
            bridge.ensure(listOf(Manifest.permission.CAMERA), onDenied = { vm.toast("Accès à l’appareil photo refusé. Autorisez-le dans les paramètres du téléphone, ou choisissez une image dans la galerie.", true) }) {
                try {
                    val dir = File(ctx.cacheDir, "camera").apply { mkdirs() }
                    dir.listFiles()?.forEach { it.delete() }
                    val file = File(dir, "capture_" + System.currentTimeMillis() + ".jpg")
                    val uri = FileProvider.getUriForFile(ctx, ctx.packageName + ".fileprovider", file)
                    pending = uri
                    camera.launch(uri)
                } catch (e: Exception) {
                    vm.toast("Impossible d’ouvrir l’appareil photo.", true)
                }
            }
        },
        gallery = { gallery.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly)) }
    )
}

@Composable
fun PhotoStrip(photos: List<String>, target: Int, hint: String) {
    val vm = LocalVm.current
    val actions = rememberPhotoActions(target)
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        if (photos.isNotEmpty()) {
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                photos.forEachIndexed { i, name ->
                    Box(Modifier.weight(1f).aspectRatio(1f).clip(RoundedCornerShape(16.dp))) {
                        PhotoImage(name, Modifier.fillMaxSize(), maxSide = 360, description = "Photo ${i + 1} sur ${photos.size}")
                        IconButton({ vm.removePhoto(target, i) }, Modifier.align(Alignment.TopEnd).semantics { contentDescription = "Supprimer la photo ${i + 1}" }) {
                            Box(Modifier.size(28.dp).clip(CircleShape).background(LocalAppColors.current.abyss.copy(alpha = 0.7f)), contentAlignment = Alignment.Center) {
                                Ico("close", tint = androidx.compose.ui.graphics.Color.White, size = 16.dp)
                            }
                        }
                    }
                }
                repeat(PhotoLimits.MAX_PHOTOS - photos.size) { Spacer(Modifier.weight(1f)) }
            }
        }
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            AppButton("Prendre une photo", actions.camera, Modifier.weight(1f), Kind.Tonal, "camera", enabled = photos.size < PhotoLimits.MAX_PHOTOS)
            AppButton("Galerie", actions.gallery, Modifier.weight(1f), Kind.Quiet, "image", enabled = photos.size < PhotoLimits.MAX_PHOTOS)
        }
        Muted(hint)
    }
}

@Composable
private fun FieldGroup(title: String, icon: String, content: @Composable ColumnScope.() -> Unit) {
    Glass(Modifier.fillMaxWidth(), padding = 14.dp) {
        SectionTitle(title, icon)
        Spacer(Modifier.height(10.dp))
        Column(verticalArrangement = Arrangement.spacedBy(10.dp), content = content)
    }
}

@SuppressLint("MissingPermission")
@Composable
private fun BleDialog() {
    val vm = LocalVm.current
    val ble by vm.bleState.collectAsState()
    if (!ble.visible) return
    AlertDialog(
        onDismissRequest = { vm.bleDismiss() },
        title = { Text("Sondes Bluetooth") },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                if (ble.scanning) {
                    Skeleton(3)
                    Muted("Recherche en cours… Allumez la sonde et approchez-la du téléphone.")
                }
                if (ble.message.isNotEmpty()) Callout(ble.message, "warn", "info")
                ble.devices.forEach { d: BluetoothDevice ->
                    val name = try { d.name } catch (e: SecurityException) { null }
                    AppButton(name ?: d.address, { vm.bleConnect(d) }, Modifier.fillMaxWidth(), Kind.Tonal, "plug")
                }
            }
        },
        confirmButton = { TextButton({ vm.bleScan() }) { Text("Relancer") } },
        dismissButton = { TextButton({ vm.bleDismiss() }) { Text("Annuler") } }
    )
}

// ------------------------------------------------------------------ Nouvelle observation

@Composable
fun ObservationSheet(close: () -> Unit) {
    val vm = LocalVm.current
    val bridge = LocalPermissions.current
    val app by vm.state.collectAsState()
    val o by vm.obs.collectAsState()
    val units = app.profile.units

    when (o.phase) {
        1 -> {
            LoadingBlock("Enregistrement et identification en cours…")
            return
        }
        2 -> {
            Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(12.dp)) {
                SuccessMark()
                Text("Observation enregistrée", style = MaterialTheme.typography.titleLarge)
                Text(o.outcome, style = MaterialTheme.typography.bodyLarge)
                Spacer(Modifier.height(4.dp))
                val id = o.resultId
                if (id != null) AppButton("Voir le relevé", { vm.openSheet(Sheet.Detail(id)) }, Modifier.fillMaxWidth(), Kind.Primary, "list")
                AppButton("Nouvelle observation", { vm.resetObservation() }, Modifier.fillMaxWidth(), Kind.Tonal, "plus")
                AppButton("Fermer", close, Modifier.fillMaxWidth(), Kind.Quiet)
            }
            return
        }
    }

    val values = obsMeasureValues(o)
    val altitude = parseInput(o.altitude)
    val assessment = remember(o.values, o.env, o.altitude, o.coords) {
        assessWater(values, sitePressure(o.env?.snapshot(), altitude, o.coords?.altitude))
    }
    val estimate = seaEstimate(o)

    FieldGroup("Position et conditions", "pin") {
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            Pill(o.gpsText, o.gpsLevel, "pin", Modifier.weight(1f, fill = false))
        }
        AppButton("Utiliser ma position", {
            bridge.ensure(LOCATION_PERMS, any = true, onDenied = { vm.toast("Accès à la position refusé. Autorisez la localisation dans les paramètres du téléphone.", true) }) { vm.obsLocate() }
        }, Modifier.fillMaxWidth(), Kind.Tonal, "pin", busy = o.gpsBusy)
        val env = o.env
        if (env != null) Muted("Conditions du site : air " + fmtTemperature(env.airTemp, units) + (if (isNum(env.discharge)) " · débit modélisé " + fmt(env.discharge, 0) + " m³/s" else "") + ".")
    }

    FieldGroup("Station", "waves") {
        Field(o.locality, { vm.updateObs { s -> s.copy(locality = it) } }, "Lieu ou station", maxLength = 120, capitalization = androidx.compose.ui.text.input.KeyboardCapitalization.Sentences)
        Dropdown("Habitat", o.habitat, HABITATS, { h -> vm.updateObs { it.copy(habitat = h) } })
        Field(o.altitude, { vm.updateObs { s -> s.copy(altitude = it) } }, "Altitude du site (facultatif)", keyboard = KeyboardType.Decimal, suffix = "m")
    }

    FieldGroup("Photographies", "camera") {
        PhotoStrip(o.photos, 0, "3 photographies au maximum, 5 Mo chacune. Elles restent sur l’appareil.")
    }

    FieldGroup("Organisme observé", "drop") {
        Field(o.name, { vm.updateObs { s -> s.copy(name = it, taxon = null, taxonNotFound = null, taxonUnreachable = false) } }, "Nom scientifique (facultatif)", maxLength = 120, placeholder = "ex. Hydrocynus vittatus")
        AppButton("Vérifier dans les registres", { vm.obsCheckName() }, Modifier.fillMaxWidth(), Kind.Quiet, "search", busy = o.taxonLoading, enabled = o.name.trim().length >= 3)
        val t = o.taxon
        if (t != null) {
            Callout(
                t.name + (if (t.authorship.isNotEmpty()) " " + t.authorship else "") + (if (t.rank.isNotEmpty()) " · " + t.rank else "") +
                    (if (t.synonym) " · synonyme : nom accepté affiché" else "") + (if (t.fuzzy) " · correspondance approchée" else ""),
                "ok", "check"
            )
        }
        if (o.taxonNotFound != null) Callout("Aucun taxon trouvé pour « " + o.taxonNotFound + " ». Le nom sera conservé tel que saisi, à vérifier.", "warn", "info")
        if (o.taxonUnreachable) Callout("Registres injoignables : le nom sera conservé tel que saisi, à vérifier.", "warn", "wifi-off")
        Field(o.vernacular, { vm.updateObs { s -> s.copy(vernacular = it) } }, "Nom vernaculaire (facultatif)", maxLength = 120)
        Field(o.count, { vm.updateObs { s -> s.copy(count = it.filter { c -> c.isDigit() }) } }, "Nombre d’individus (facultatif)", keyboard = KeyboardType.Number, maxLength = 6)
    }

    FieldGroup("Qualité de l’eau", "flask") {
        AppButton("Connecter une sonde Bluetooth", {
            bridge.ensure(listOf(Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.BLUETOOTH_CONNECT), onDenied = { vm.toast("Autorisation Bluetooth refusée. La saisie manuelle reste possible.", true) }) { vm.bleScan() }
        }, Modifier.fillMaxWidth(), Kind.Quiet, "plug")
        if (o.bleText.isNotEmpty()) Muted(o.bleText)
        MEASURES.forEach { m ->
            val v = values[m.key]
            val flag = qcFlag(m, v)
            val placeholder = if (m.key == "temperature" && estimate != null) "Mer : " + fmt(estimate) + " (estimation)" else null
            Field(
                o.values[m.key] ?: "", { vm.setObsValue(m.key, it) },
                m.label, keyboard = KeyboardType.Decimal, suffix = m.unit.ifEmpty { null }, placeholder = placeholder,
                isError = flag == 4,
                supporting = if (flag == 4) "Valeur impossible" else if (flag == 3) "Valeur inhabituelle : à vérifier" else null
            )
        }
        assessment.messages.forEach { msg ->
            Callout(msg.text, when (msg.level) { QcLevel.FAIL -> "danger"; QcLevel.SUSPECT -> "warn"; QcLevel.INFO -> "" }, if (msg.level == QcLevel.INFO) "info" else "alert")
        }
        Muted("Indicateurs QC inspirés de QARTOD : 1 acceptable, 3 suspect, 4 rejeté, 9 manquant. La saturation en oxygène suit Benson et Krause.")
    }

    FieldGroup("Notes de terrain", "list") {
        Field(o.notes, { vm.updateObs { s -> s.copy(notes = it) } }, "Notes", minLines = 3, maxLength = 2000)
    }

    if (o.error.isNotEmpty()) Callout(o.error, "danger", "alert")
    AppButton("Enregistrer l’observation", { vm.saveObservation(false) }, Modifier.fillMaxWidth(), Kind.Primary, "save", busy = o.saving)
    if (app.serviceEnabled) {
        AppButton("Enregistrer et identifier par l’image", { vm.saveObservation(true) }, Modifier.fillMaxWidth(), Kind.Tonal, "sparkle", enabled = !o.saving)
        if (!app.online) Muted("Hors ligne : l’identification par l’image nécessite une connexion.")
    }
    BleDialog()
}

// ------------------------------------------------------------------ Identification par photo

@Composable
fun PhotoAiSheet(close: () -> Unit) {
    val vm = LocalVm.current
    val bridge = LocalPermissions.current
    val app by vm.state.collectAsState()
    val p by vm.pai.collectAsState()
    when (p.phase) {
        1 -> {
            LoadingBlock(p.loadingLabel.ifEmpty { "Analyse en cours…" })
            return
        }
        2 -> {
            Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(12.dp)) {
                SuccessMark()
                Text("Observation enregistrée", style = MaterialTheme.typography.titleLarge)
                Text(p.message, style = MaterialTheme.typography.bodyLarge)
                val id = p.resultId
                if (id != null) AppButton("Voir le relevé", { vm.openSheet(Sheet.Detail(id)) }, Modifier.fillMaxWidth(), Kind.Primary, "list")
                AppButton("Analyser une autre photo", { vm.paiReset() }, Modifier.fillMaxWidth(), Kind.Tonal, "camera")
                AppButton("Fermer", close, Modifier.fillMaxWidth(), Kind.Quiet)
            }
            return
        }
    }
    Callout(
        if (app.serviceEnabled) "La proposition d’espèce est toujours « à vérifier » : seule la validation d’un chercheur lui donne le statut vérifié."
        else "Aucun serveur n’est connecté : la photographie sera enregistrée sur l’appareil, sans analyse assistée.",
        "", "sparkle"
    )
    PhotoStrip(p.photos, 1, "Photographiez l’animal ou la plante en entier, puis de près, avec une bonne lumière. 3 photos au maximum.")
    Field(p.locality, { vm.paiUpdate { s -> s.copy(locality = it) } }, "Lieu ou station (facultatif)", maxLength = 120)
    CheckRow(p.useGps, { v -> vm.paiUpdate { it.copy(useGps = v) } }, "Joindre ma position et les conditions du site")
    if (p.error.isNotEmpty()) Callout(p.error, "danger", "alert")
    if (app.serviceEnabled && !app.online) Callout("Hors ligne : la photographie sera enregistrée puis analysée dès que le serveur sera joignable.", "warn", "wifi-off")
    AppButton("Analyser", {
        if (p.useGps) bridge.ensure(LOCATION_PERMS, any = true, onDenied = { vm.paiUpdate { it.copy(useGps = false) }; vm.toast("Position refusée : l’observation sera enregistrée sans coordonnées.", true) }) { vm.paiRun() }
        else vm.paiRun()
    }, Modifier.fillMaxWidth(), Kind.Primary, "sparkle", enabled = p.photos.isNotEmpty())
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/ui/SheetsObservation.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/ui"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/ui/SheetsSettings.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.ui

import androidx.compose.foundation.layout.heightIn

import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import cf.oubangui.smartpro.BuildConfig
import cf.oubangui.smartpro.data.Profile
import cf.oubangui.smartpro.vm.LegalDoc
import cf.oubangui.smartpro.vm.Sheet
import cf.oubangui.smartpro.vm.deleteAllData
import cf.oubangui.smartpro.vm.logout
import cf.oubangui.smartpro.vm.submitFeedback

@Composable
private fun Block(title: String, icon: String, content: @Composable ColumnScope.() -> Unit) {
    Glass(Modifier.fillMaxWidth(), padding = 16.dp) {
        SectionTitle(title, icon)
        Spacer(Modifier.height(12.dp))
        Column(verticalArrangement = Arrangement.spacedBy(12.dp), content = content)
    }
}

@Composable
private fun ChoiceRow(options: List<Pair<String, String>>, selected: String, onSelect: (String) -> Unit) {
    Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        options.forEach { (key, label) -> FilterChip(selected = selected == key, onClick = { onSelect(key) }, label = { Text(label) }) }
    }
}

// ------------------------------------------------------------------ Paramètres

@Composable
fun SettingsSheet(close: () -> Unit) {
    val vm = LocalVm.current
    val app by vm.state.collectAsState()
    val p = app.profile
    var name by rememberSaveable(p.name) { mutableStateOf(p.name) }
    var orcid by rememberSaveable(p.orcid) { mutableStateOf(p.orcid) }
    var institution by rememberSaveable(p.institution) { mutableStateOf(p.institution) }
    var license by rememberSaveable(p.license) { mutableStateOf(p.license) }
    var units by rememberSaveable(p.units) { mutableStateOf(p.units) }
    val cfg = app.config
    var serviceUrl by rememberSaveable(cfg.serviceUrl) { mutableStateOf(cfg.serviceUrl) }
    var mailto by rememberSaveable(cfg.crossrefMailto) { mutableStateOf(cfg.crossrefMailto) }
    var quota by rememberSaveable(cfg.dailyQuota) { mutableStateOf(cfg.dailyQuota.toString()) }
    var bleService by rememberSaveable(cfg.bleServiceUuid) { mutableStateOf(cfg.bleServiceUuid) }
    var blePh by rememberSaveable(cfg.blePhUuid) { mutableStateOf(cfg.blePhUuid) }
    var bleSal by rememberSaveable(cfg.bleSalinityUuid) { mutableStateOf(cfg.bleSalinityUuid) }
    var configError by remember { mutableStateOf("") }
    var confirmDelete by remember { mutableStateOf(false) }

    Block("Compte", "key") {
        LabeledRow("Connecté en tant que", app.userEmail ?: "")
        AppButton("Fermer la session", { vm.logout() }, Modifier.fillMaxWidth(), Kind.Quiet, "logout")
    }

    Block("Profil scientifique", "flask") {
        Muted("Ces informations accompagnent vos exports Darwin Core et EML (recordedBy, recordedByID, institutionCode).")
        Field(name, { name = it }, "Nom de l’observateur", maxLength = 100)
        Field(
            orcid, { orcid = it.uppercase() }, "Identifiant ORCID", placeholder = "0000-0002-1825-0097", maxLength = 19,
            isError = app.profileError.isNotEmpty(), supporting = app.profileError.ifEmpty { "Format 0000-0000-0000-0000, clé de contrôle vérifiée." }
        )
        Field(institution, { institution = it }, "Institution ou laboratoire", maxLength = 120)
        Text("Licence des données exportées", style = MaterialTheme.typography.labelLarge)
        ChoiceRow(listOf("CC0" to "CC0 1.0", "CC-BY" to "CC BY 4.0", "CC-BY-NC" to "CC BY-NC 4.0"), license) { license = it }
        Text("Unité de température affichée", style = MaterialTheme.typography.labelLarge)
        ChoiceRow(listOf("metric" to "Degrés Celsius (°C)", "imperial" to "Degrés Fahrenheit (°F)"), units) { units = it }
        AppButton("Enregistrer le profil", { vm.saveProfile(Profile(name, orcid, institution, license, units)) }, Modifier.fillMaxWidth(), Kind.Primary, "save")
    }

    Block("Affichage et accessibilité", "sun") {
        Text("Thème", style = MaterialTheme.typography.labelLarge)
        ChoiceRow(listOf("system" to "Système", "light" to "Givre (clair)", "dark" to "Océan (sombre)"), app.theme) { vm.setTheme(it) }
        Text("Taille du texte", style = MaterialTheme.typography.labelLarge)
        ChoiceRow(listOf("1.0" to "Normal", "1.15" to "Grand", "1.3" to "Très grand"), app.fontScale.toString().let { v -> if (v == "1.0") "1.0" else v }) { vm.setFontScale(it.toFloat()) }
        SwitchRow("Son d’accueil à l’ouverture de l’application", "Un court jingle retentit à chaque lancement. Désactivez-le si vous préférez le silence.", app.welcomeSound) { vm.setWelcomeSound(it) }
        SwitchRow("Guidage vocal", "Lit à voix haute les erreurs, les alertes et les résumés d’analyse.", app.voiceGuidance) { vm.setVoiceGuidance(it) }
        Muted("Les animations décoratives (vagues, bulles, jauges) s’arrêtent automatiquement si « Supprimer les animations » est activé dans l’accessibilité d’Android.")
    }

    Block("Autorisations", "shield") {
        Muted("Chaque autorisation sert une fonction précise ; l’application reste utilisable hors ligne sans elles.")
        PermissionList()
    }

    Block("Serveur et réglages avancés", "cloud") {
        Muted("Sans serveur, l’application fonctionne en mode autonome (sans IA). L’adresse doit être en HTTPS ; la clé d’IA reste sur le serveur, jamais dans l’application.")
        Field(serviceUrl, { serviceUrl = it }, "Adresse du serveur de l’institution", keyboard = KeyboardType.Uri, placeholder = "https://serveur.exemple.org", maxLength = 200)
        Field(mailto, { mailto = it }, "E-mail de courtoisie pour Crossref", keyboard = KeyboardType.Email, maxLength = 120)
        Field(quota, { quota = it.filter { c -> c.isDigit() } }, "Quota quotidien d’analyses assistées", keyboard = KeyboardType.Number, maxLength = 4)
        Text("Sonde Bluetooth du fabricant (pH, salinité)", style = MaterialTheme.typography.labelLarge)
        Muted("La température suit le service standard 0x1809. Pour le pH et la salinité, renseignez les UUID de votre sonde (valeur décimale 32 bits, petit-boutiste).")
        Field(bleService, { bleService = it }, "Service personnalisé (UUID)", maxLength = 40)
        Field(blePh, { blePh = it }, "Caractéristique pH (UUID)", maxLength = 40)
        Field(bleSal, { bleSal = it }, "Caractéristique salinité (UUID)", maxLength = 40)
        if (configError.isNotEmpty()) Callout(configError, "danger", "alert")
        AppButton("Enregistrer ces réglages", { configError = vm.saveConfig(serviceUrl, mailto, quota, bleService, blePh, bleSal) }, Modifier.fillMaxWidth(), Kind.Primary, "save")
        if (app.serviceEnabled) {
            Wrap(spacing = 8.dp) {
                Pill(if (app.serviceReachable == true) "Serveur connecté" else if (app.serviceReachable == false) "Serveur injoignable" else "Vérification…", if (app.serviceReachable == true) "ok" else "warn", "cloud")
                if (app.serviceAi == false) Pill("IA non configurée", "warn", "sparkle")
            }
            AppButton("Tester la connexion", { vm.checkService() }, Modifier.fillMaxWidth(), Kind.Quiet, "sync")
            AppButton("Synchroniser maintenant", { vm.syncAll(false) }, Modifier.fillMaxWidth(), Kind.Tonal, "sync", busy = app.syncing)
        }
    }

    Block("Données locales", "database") {
        Muted(app.storageInfo.ifEmpty { "Calcul de l’espace utilisé…" })
        Muted("Vos relevés restent dans le stockage interne protégé de l’application et ne partent dans aucune sauvegarde cloud. Pensez à exporter régulièrement une sauvegarde.")
        AppButton("Sauvegarde et restauration", { vm.openSheet(Sheet.Export) }, Modifier.fillMaxWidth(), Kind.Tonal, "download")
        ActionMenu("Autres actions", "more", listOf(
            MenuAction("Diagnostic de l’appareil", "info") { vm.openSheet(Sheet.Diagnostic) },
            MenuAction("Effacer toutes mes données locales", "trash", danger = true) { confirmDelete = true }
        ))
    }

    Block("Informations légales, sécurité et guide", "book") {
        Muted("Documents consultables à tout moment, y compris hors ligne.")
        DocumentLinks(withContact = true)
        Glass(Modifier.fillMaxWidth(), padding = 14.dp, onClick = { vm.openSheet(Sheet.Document(LegalDoc.WELCOME)) }) {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                Ico("home", tint = MaterialTheme.colorScheme.primary, size = 24.dp)
                Column(Modifier.weight(1f)) {
                    Text(LegalDoc.WELCOME.title, style = MaterialTheme.typography.titleMedium)
                    Muted(LegalDoc.WELCOME.subtitle)
                }
                Ico("chevron", size = 18.dp)
            }
        }
        AppButton("Méthodes et sources", { vm.openSheet(Sheet.Methods) }, Modifier.fillMaxWidth(), Kind.Quiet, "flask")
        AppButton("Conditions et politique de données (résumé)", { vm.openSheet(Sheet.Terms) }, Modifier.fillMaxWidth(), Kind.Quiet, "shield")
    }

    Block("Assistance et à propos", "mail") {
        ActionMenu("Aide et informations", "info", listOf(
            MenuAction("S’il y a un problème", "alert") { vm.openSheet(Sheet.Feedback) },
            MenuAction("À propos de l’application", "drop") { vm.openSheet(Sheet.About) },
            MenuAction("Méthodes et sources", "flask") { vm.openSheet(Sheet.Methods) }
        ))
    }

    if (confirmDelete) {
        AlertDialog(
            onDismissRequest = { confirmDelete = false },
            title = { Text("Effacer toutes les données locales ?") },
            text = { Text("Tous vos relevés et photographies seront supprimés de cet appareil. Exportez d’abord une sauvegarde si vous voulez les conserver. Cette action est définitive.") },
            confirmButton = { TextButton({ confirmDelete = false; vm.deleteAllData() }) { Text("Tout effacer", color = MaterialTheme.colorScheme.error) } },
            dismissButton = { TextButton({ confirmDelete = false }) { Text("Annuler") } }
        )
    }
}

// ------------------------------------------------------------------ À propos, informations légales

@Composable
fun AboutSheet() {
    val vm = LocalVm.current
    Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(10.dp)) {
        BrandMark(88.dp)
        Text("Oubangui-SmartPro", style = MaterialTheme.typography.headlineMedium)
        Muted("Version " + BuildConfig.VERSION_NAME + " (code " + BuildConfig.VERSION_CODE + ")", style = MaterialTheme.typography.bodyMedium)
    }
    Text(
        "Station scientifique de terrain pour l’hydrobiologie, la biodiversité aquatique et le suivi environnemental, conçue pour le bassin de l’Oubangui en République centrafricaine. " +
            "Elle fonctionne d’abord hors ligne et n’appelle les services externes que pour compléter vos relevés.",
        style = MaterialTheme.typography.bodyLarge
    )
    Block("Références scientifiques", "flask") {
        Muted("Saturation en oxygène : Benson et Krause (USGS). Contrôle qualité : codes inspirés de QARTOD. Échanges : Darwin Core Archive, EML 2.2.0, OBIS EMOF, vocabulaires NERC.")
        Muted("Météo, hydrologie (GloFAS) et température de mer : Open-Meteo, licence CC BY 4.0. Taxonomie : WoRMS et GBIF. Statut de conservation : UICN. Publications : Crossref. QR Code : bibliothèque ZXing (Apache 2.0).")
    }
    ActionMenu("Informations complémentaires", "shield", listOf(
        MenuAction("Informations légales, sécurité et guide", "shield") { vm.openSheet(Sheet.Legal) },
        MenuAction("Méthodes et sources", "flask") { vm.openSheet(Sheet.Methods) }
    ), kind = Kind.Tonal)
}

@Composable
fun LegalHubSheet() {
    val vm = LocalVm.current
    Muted("Politique de confidentialité, conditions d’utilisation, sécurité et guide scientifique, présentation de l’accueil.", style = MaterialTheme.typography.bodyMedium)
    DocumentLinks(withContact = true)
    Glass(Modifier.fillMaxWidth(), padding = 14.dp, onClick = { vm.openSheet(Sheet.Document(LegalDoc.WELCOME)) }) {
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            Ico("home", tint = MaterialTheme.colorScheme.primary, size = 24.dp)
            Column(Modifier.weight(1f)) {
                Text(LegalDoc.WELCOME.title, style = MaterialTheme.typography.titleMedium)
                Muted(LegalDoc.WELCOME.subtitle)
            }
            Ico("chevron", size = 18.dp)
        }
    }
}

@Composable
fun DocumentSheet(doc: LegalDoc) {
    val ctx = LocalContext.current
    val text by produceState<String?>(null, doc) {
        value = try {
            kotlinx.coroutines.withContext(kotlinx.coroutines.Dispatchers.IO) {
                ctx.assets.open("legal/" + doc.asset).bufferedReader(Charsets.UTF_8).use { it.readText() }
            }
        } catch (e: Exception) {
            ""
        }
    }
    val t = text
    when {
        t == null -> Skeleton(8)
        t.isEmpty() -> Callout("Le document n’a pas pu être chargé.", "danger", "alert")
        else -> {
            Muted(doc.subtitle, style = MaterialTheme.typography.bodyMedium)
            MarkdownView(t)
        }
    }
}

private val METHODS_MD = """
## Version
Oubangui-SmartPro 7.1. Fonctionnement autonome sur l'appareil ; les services externes ne sont sollicités que pour compléter les relevés.

## Oxygène dissous
La saturation est calculée avec les équations de Benson et Krause, reprises par l'USGS, à partir de la température, de la salinité et de la pression atmosphérique. À défaut de pression mesurée, celle-ci est déduite de l'altitude (atmosphère standard) ; en l'absence d'altitude, la pression standard de 1 013,25 hPa est utilisée et le résultat est surestimé en altitude.

## Biodiversité
Richesse S, abondance N, indice de Shannon H' (base 2), équitabilité de Piélou J = H' / log2 S, indice de Simpson sans biais 1 − Σ n(n − 1) / N(N − 1) et richesse estimée de Chao1 (correction de biais). Ces indices ne se comparent qu'avec un effort d'échantillonnage équivalent.

## Contrôle qualité
Chaque mesure reçoit un indicateur inspiré des codes QARTOD : 1 acceptable, 3 suspecte, 4 rejetée, 9 manquante. Les seuils sont des garde-fous de saisie et ne remplacent pas l'étalonnage des instruments.

## Standards d'échange
Darwin Core Archive à noyau Event, extension Occurrence et extension Extended Measurement or Fact (OBIS), vocabulaires NERC P01 et P06 pour les paramètres et les unités, métadonnées EML 2.2.0. Les noms scientifiques sont référencés par WoRMS ou, à défaut, par le Backbone du GBIF.

## Intelligence artificielle
L'identification par l'image, l'assistant, la dictée enregistrée et le comparateur sont fournis par le serveur de l'institution ; la clé du service d'IA n'est jamais dans l'application. Une proposition de l'IA est toujours marquée « à vérifier » : seule la validation d'un chercheur lui donne le statut d'identification vérifiée. Le quota quotidien est de 15 analyses par compte (réglable).

## Sources de données
Météo, hydrologie (modèle GloFAS) et température de mer : Open-Meteo, licence CC BY 4.0. Le débit est une estimation de modèle, non une mesure de station.

Taxonomie : WoRMS et GBIF. Publications : Crossref.
""".trimIndent()

@Composable
fun MethodsSheet() {
    MarkdownView(METHODS_MD)
}

private val TERMS_MD = """
Modèle à faire valider par un juriste avant diffusion publique.

1. **Données collectées.** Adresse e-mail du compte, positions des relevés, photographies, mesures et notes de terrain.
2. **Services externes.** Les coordonnées sont transmises aux services météorologiques et hydrologiques consultés, les noms d'espèces aux registres scientifiques. Lorsque le serveur de l'institution est connecté, les photographies et les questions adressées à l'assistant sont traitées par un service d'intelligence artificielle tiers.
3. **Partage scientifique.** Aucun relevé n'est publié sans une action d'export ou de synchronisation. La licence choisie dans le profil accompagne les données exportées. Lors de la synchronisation, la position des relevés, arrondie à environ 100 mètres, peut alimenter le radar de proximité des autres utilisateurs, sans mention de votre identité.
4. **Vos droits.** Accès, rectification et suppression des données, sur demande auprès de l'institution responsable. Les données locales peuvent être effacées à tout moment depuis les paramètres.
5. **Sécurité.** Le mot de passe n'est jamais conservé en clair. Les relevés stockés sur l'appareil ne sont pas chiffrés : verrouillez votre téléphone.
""".trimIndent()

@Composable
fun TermsSheet() {
    MarkdownView(TERMS_MD)
    Text("Documents complets", style = MaterialTheme.typography.titleMedium)
    DocumentLinks(withContact = true)
}

// ------------------------------------------------------------------ S'il y a un problème

@Composable
fun FeedbackSheet() {
    val vm = LocalVm.current
    val ctx = LocalContext.current
    val app by vm.state.collectAsState()
    var text by rememberSaveable { mutableStateOf("") }
    val direct = app.serviceEnabled || BuildConfig.FEEDBACK_URL.startsWith("https://")
    Callout(
        if (direct) "Décrivez le problème ou la suggestion. Le message est transmis directement à l’équipe depuis l’application."
        else "Décrivez le problème ou la suggestion, puis touchez Envoyer : votre messagerie s’ouvre avec le message prêt à partir.",
        "", "chat"
    )
    Field(text, { text = it }, "Votre message", minLines = 4, maxLength = 2000)
    AppButton("Envoyer le message", {
        if (text.isBlank()) vm.toast("Écrivez votre message.", true)
        else if (direct) vm.submitFeedback(text)
        else if (composeSupportMail(ctx, text)) vm.closeSheet()
        else vm.toast("Aucune application de messagerie n’est installée sur cet appareil.", true)
    }, Modifier.fillMaxWidth().heightIn(min = 52.dp), Kind.Primary, "send")
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/ui/SheetsSettings.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/ui"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/ui/SheetsTools.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.ui

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.speech.RecognizerIntent
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContract
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import cf.oubangui.smartpro.core.fmt
import cf.oubangui.smartpro.core.fmtDate
import cf.oubangui.smartpro.core.fold
import cf.oubangui.smartpro.data.taxonName
import cf.oubangui.smartpro.data.title
import cf.oubangui.smartpro.domain.CHAT_SUGGESTIONS
import cf.oubangui.smartpro.domain.GLOSSARY
import cf.oubangui.smartpro.domain.LICENSES
import cf.oubangui.smartpro.vm.Sheet
import cf.oubangui.smartpro.vm.appendDictation
import cf.oubangui.smartpro.vm.askAssistant
import cf.oubangui.smartpro.vm.clearChat
import cf.oubangui.smartpro.vm.compareAi
import cf.oubangui.smartpro.vm.exportData
import cf.oubangui.smartpro.vm.importFile
import cf.oubangui.smartpro.vm.onExportSaved
import cf.oubangui.smartpro.vm.runComparison
import cf.oubangui.smartpro.vm.runDiagnostic
import cf.oubangui.smartpro.vm.scanRadar
import cf.oubangui.smartpro.vm.setChatContext
import cf.oubangui.smartpro.vm.setChatInput
import cf.oubangui.smartpro.vm.setCompareSelection
import cf.oubangui.smartpro.vm.setVerifiedExport
import cf.oubangui.smartpro.vm.submitEmergency
import cf.oubangui.smartpro.vm.testCamera
import cf.oubangui.smartpro.vm.testMic
import cf.oubangui.smartpro.vm.testPosition
import cf.oubangui.smartpro.vm.toggleRecorder

private val LOCATION_PERMS = listOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION)

// ------------------------------------------------------------------ Assistant scientifique

@Composable
fun AssistantSheet() {
    val vm = LocalVm.current
    val bridge = LocalPermissions.current
    val ctx = LocalContext.current
    val app by vm.state.collectAsState()
    val chat by vm.chat.collectAsState()
    val dictation = rememberLauncherForActivityResult(ActivityResultContracts.StartActivityForResult()) { result ->
        if (result.resultCode == Activity.RESULT_OK) {
            val heard = result.data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)?.firstOrNull()
            if (heard != null) vm.appendDictation(heard)
        }
    }
    Callout(
        if (app.serviceEnabled) "Les réponses sont générées par l’IA du serveur de l’institution : vérifiez toujours les informations importantes. " + app.quotaLeft + " analyse(s) restante(s) aujourd’hui."
        else "Aucun serveur n’est connecté : l’assistant est indisponible en mode autonome.",
        if (app.serviceEnabled) "" else "warn", "sparkle"
    )
    if (chat.messages.isEmpty()) {
        Text("Questions suggérées", style = MaterialTheme.typography.titleMedium)
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            CHAT_SUGGESTIONS.forEach { s ->
                AppButton(s, { vm.setChatInput(s); vm.askAssistant() }, Modifier.fillMaxWidth(), Kind.Quiet, "chat", enabled = app.serviceEnabled)
            }
        }
    } else {
        Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
            chat.messages.forEach { m ->
                val mine = m.role == "user"
                Row(Modifier.fillMaxWidth(), horizontalArrangement = if (mine) Arrangement.End else Arrangement.Start) {
                    Glass(
                        Modifier.fillMaxWidth(0.88f), strong = !mine, padding = 12.dp,
                        shape = RoundedCornerShape(topStart = 20.dp, topEnd = 20.dp, bottomStart = if (mine) 20.dp else 4.dp, bottomEnd = if (mine) 4.dp else 20.dp),
                        tint = if (mine) MaterialTheme.colorScheme.primary else null
                    ) {
                        Text(m.text, style = MaterialTheme.typography.bodyLarge)
                        if (!mine) {
                            Spacer(Modifier.height(6.dp))
                            TextButton({ vm.speakOnDemand(m.text.take(900)) }) { Ico("speaker", size = 18.dp); Spacer(Modifier.width(6.dp)); Text("Écouter") }
                        }
                    }
                }
            }
            if (chat.busy) Skeleton(3)
        }
    }
    if (chat.error.isNotEmpty()) Callout(chat.error, "danger", "alert")
    CheckRow(chat.includeContext, { vm.setChatContext(it) }, "Tenir compte de mes relevés récents (sans photographies, coordonnées ni notes)")
    Field(chat.input, { vm.setChatInput(it) }, "Votre question", minLines = 2, maxLength = 1500, enabled = !chat.busy)
    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
        AppButton(if (chat.recording) "Arrêter" else "Dicter", {
            val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
                .putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                .putExtra(RecognizerIntent.EXTRA_LANGUAGE, "fr-FR")
                .putExtra(RecognizerIntent.EXTRA_PROMPT, "Posez votre question")
            val available = ctx.packageManager.queryIntentActivities(intent, PackageManager.MATCH_DEFAULT_ONLY).isNotEmpty()
            if (chat.recording) vm.toggleRecorder()
            else if (available) {
                try { dictation.launch(intent) } catch (e: Exception) { vm.toast("La reconnaissance vocale n’est pas disponible.", true) }
            } else {
                bridge.ensure(listOf(Manifest.permission.RECORD_AUDIO), onDenied = { vm.toast("Microphone refusé. Saisissez votre question au clavier.", true) }) { vm.toggleRecorder() }
            }
        }, Modifier.weight(1f), if (chat.recording) Kind.Danger else Kind.Quiet, "mic")
        AppButton("Envoyer", { vm.askAssistant() }, Modifier.weight(1f), Kind.Primary, "send", busy = chat.busy, enabled = app.serviceEnabled)
    }
    if (chat.messages.isNotEmpty()) AppButton("Effacer la conversation", { vm.clearChat() }, Modifier.fillMaxWidth(), Kind.Quiet, "trash")
}

// ------------------------------------------------------------------ Diagnostic

@Composable
fun DiagnosticSheet() {
    val vm = LocalVm.current
    val bridge = LocalPermissions.current
    val rows by vm.diag.collectAsState()
    bridge.revision
    if (rows.isEmpty()) Skeleton(6)
    rows.forEachIndexed { i, r ->
        Appear(i) {
            Glass(Modifier.fillMaxWidth(), padding = 12.dp) {
                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    Text(r.label, style = MaterialTheme.typography.titleMedium, modifier = Modifier.weight(1f))
                    Pill(r.chip, r.level)
                }
                if (r.hint.isNotEmpty()) Muted(r.hint, Modifier.padding(top = 4.dp))
            }
        }
    }
    AppButton("Relancer le diagnostic", { vm.runDiagnostic() }, Modifier.fillMaxWidth(), Kind.Primary, "sync")
    Text("Tester", style = MaterialTheme.typography.titleMedium)
    AppButton("Tester la position", {
        bridge.ensure(LOCATION_PERMS, any = true, onDenied = { vm.toast("Accès à la position refusé.", true); vm.runDiagnostic() }) { vm.testPosition() }
    }, Modifier.fillMaxWidth(), Kind.Tonal, "pin")
    AppButton("Tester la caméra", {
        bridge.ensure(listOf(Manifest.permission.CAMERA), onDenied = { vm.toast("Accès à la caméra refusé.", true); vm.runDiagnostic() }) { vm.testCamera() }
    }, Modifier.fillMaxWidth(), Kind.Tonal, "camera")
    AppButton("Tester le micro", {
        bridge.ensure(listOf(Manifest.permission.RECORD_AUDIO), onDenied = { vm.toast("Accès au micro refusé.", true); vm.runDiagnostic() }) { vm.testMic() }
    }, Modifier.fillMaxWidth(), Kind.Tonal, "mic")
    Text("Autorisations", style = MaterialTheme.typography.titleMedium)
    PermissionList()
}

// ------------------------------------------------------------------ Exports et importations

/** Enregistrement d'un fichier dont le nom et le type sont choisis au dernier moment. */
class CreateAnyDocument : ActivityResultContract<Pair<String, String>, Uri?>() {
    override fun createIntent(context: Context, input: Pair<String, String>): Intent =
        Intent(Intent.ACTION_CREATE_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType(input.second).putExtra(Intent.EXTRA_TITLE, input.first)

    override fun parseResult(resultCode: Int, intent: Intent?): Uri? = if (resultCode == Activity.RESULT_OK) intent?.data else null
}

@Composable
fun ExportSheet() {
    val vm = LocalVm.current
    val app by vm.state.collectAsState()
    val io by vm.io.collectAsState()
    val pending by vm.pendingExport.collectAsState()
    val save = rememberLauncherForActivityResult(CreateAnyDocument()) { uri -> vm.onExportSaved(uri) }
    val open = rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()) { uri -> if (uri != null) vm.importFile(uri) }
    LaunchedEffect(pending) {
        val f = pending
        if (f != null) save.launch(f.name to f.mime)
    }
    val license = (LICENSES[app.profile.license] ?: LICENSES.getValue("CC-BY")).first
    Callout("Licence des données exportées : $license (modifiable dans le profil). Les fichiers sont enregistrés à l’emplacement que vous choisissez.", "", "shield")
    CheckRow(io.verifiedOnlyExport, { vm.setVerifiedExport(it) }, "Archive Darwin Core : identifications vérifiées uniquement")
    @Composable
    fun Export(title: String, sub: String, icon: String, kind: String) {
        Glass(Modifier.fillMaxWidth(), padding = 14.dp, onClick = { if (!io.busy) vm.exportData(kind) }) {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                Ico(icon, tint = MaterialTheme.colorScheme.primary, size = 26.dp)
                Column(Modifier.weight(1f)) {
                    Text(title, style = MaterialTheme.typography.titleMedium)
                    Muted(sub)
                }
                Ico("download", size = 20.dp)
            }
        }
    }
    Export("Archive Darwin Core (.zip)", "event.csv, occurrence.csv, extendedmeasurementorfact.csv, meta.xml, eml.xml", "database", "dwca")
    Export("Tableur (.csv)", "Séparateur point-virgule, virgule décimale, ouverture directe dans Excel", "list", "csv")
    Export("Carte (.geojson)", "Relevés géolocalisés avec leurs mesures", "map", "geojson")
    Export("Rapport (.pdf)", "Rapport de terrain paginé avec photographies", "book", "pdf")
    Export("Sauvegarde complète (.json)", "Tous les relevés, photographies comprises, restaurable sur un autre appareil", "save", "json")
    if (io.busy) Skeleton(2)
    if (io.exportStatus.isNotEmpty()) Callout(io.exportStatus, "", "info")
    HorizontalDivider()
    Text("Importer", style = MaterialTheme.typography.titleMedium)
    Muted("Archive Darwin Core (.zip), tableur (.csv) ou sauvegarde (.json). Les doublons sont ignorés.")
    AppButton("Importer un fichier", {
        open.launch(arrayOf("application/zip", "application/x-zip-compressed", "application/json", "text/csv", "text/comma-separated-values", "text/plain", "application/octet-stream", "application/vnd.ms-excel"))
    }, Modifier.fillMaxWidth(), Kind.Tonal, "upload", busy = io.busy)
    AppButton("Recevoir un relevé par QR Code", { vm.openSheet(Sheet.QrScan) }, Modifier.fillMaxWidth(), Kind.Quiet, "qr")
    if (io.importStatus.isNotEmpty()) Callout(io.importStatus, "", "info")
}

// ------------------------------------------------------------------ Encyclopédie aquatique

@Composable
fun GlossarySheet() {
    var query by rememberSaveable { mutableStateOf("") }
    val q = fold(query).trim()
    val list = remember(q) { if (q.isEmpty()) GLOSSARY else GLOSSARY.filter { fold(it.first).contains(q) || fold(it.second).contains(q) } }
    Field(query, { query = it }, "Rechercher un terme", maxLength = 60)
    Muted(list.size.toString() + " terme(s)")
    if (list.isEmpty()) EmptyState("book", "Aucun terme trouvé", "Essayez un autre mot.")
    list.forEach { (term, def) ->
        Glass(Modifier.fillMaxWidth(), padding = 12.dp) {
            Text(term, style = MaterialTheme.typography.titleMedium, color = MaterialTheme.colorScheme.primary)
            Text(def, style = MaterialTheme.typography.bodyMedium)
        }
    }
}

// ------------------------------------------------------------------ Radar 5 km

@Composable
fun RadarSheet() {
    val vm = LocalVm.current
    val bridge = LocalPermissions.current
    val radar by vm.radar.collectAsState()
    Callout("Relevés enregistrés dans un rayon de 5 km. Si le serveur est connecté, les observations d’autres chercheurs (position arrondie à environ 100 m, sans identité) s’y ajoutent.", "", "radar")
    AppButton("Analyser autour de moi", {
        bridge.ensure(LOCATION_PERMS, any = true, onDenied = { vm.toast("Accès à la position refusé. Autorisez la localisation dans les paramètres du téléphone.", true) }) { vm.scanRadar() }
    }, Modifier.fillMaxWidth(), Kind.Primary, "radar", busy = radar.busy)
    if (radar.busy) Skeleton(4)
    if (radar.message.isNotEmpty()) Callout(radar.message, "warn", "alert")
    if (radar.done && radar.message.isEmpty()) {
        Text("Vos relevés à proximité (" + radar.own.size + ")", style = MaterialTheme.typography.titleMedium)
        if (radar.own.isEmpty()) Muted("Aucun relevé personnel dans ce rayon.")
        radar.own.forEach { (r, d) ->
            Glass(Modifier.fillMaxWidth(), padding = 12.dp, onClick = { vm.openSheet(Sheet.Detail(r.id)) }) {
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    Column(Modifier.weight(1f)) {
                        Text(r.title(), style = MaterialTheme.typography.titleMedium)
                        Muted(fmtDate(r.date))
                    }
                    Pill(fmt(d, 2) + " km", "")
                }
            }
        }
        Text("Observations d’autres chercheurs (" + radar.community.size + ")", style = MaterialTheme.typography.titleMedium)
        if (radar.community.isEmpty()) Muted("Aucune observation partagée dans ce rayon, ou serveur non connecté.")
        radar.community.forEach { c ->
            Glass(Modifier.fillMaxWidth(), padding = 12.dp) {
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    Column(Modifier.weight(1f)) {
                        Text(c.taxon, style = MaterialTheme.typography.titleMedium)
                        if (c.date.isNotEmpty()) Muted(fmtDate(c.date, false))
                    }
                    Pill(fmt(c.distanceKm, 2) + " km", "")
                }
            }
        }
    }
}

// ------------------------------------------------------------------ Comparateur

@Composable
private fun ReportPicker(label: String, selectedId: String, onSelect: (String) -> Unit) {
    val vm = LocalVm.current
    val app by vm.state.collectAsState()
    var open by remember { mutableStateOf(false) }
    val current = app.reports.firstOrNull { it.id == selectedId }
    Box(Modifier.fillMaxWidth()) {
        Field(current?.let { it.title() + " · " + fmtDate(it.date, false) } ?: "Choisir un relevé", {}, label, Modifier.fillMaxWidth(), enabled = false)
        Box(Modifier.matchParentSize().clip(RoundedCornerShape(16.dp)).clickable { open = true })
        DropdownMenu(open, { open = false }) {
            app.reports.take(100).forEach { r ->
                DropdownMenuItem(text = { Text(r.title() + " · " + fmtDate(r.date, false)) }, onClick = { onSelect(r.id); open = false })
            }
        }
    }
}

@Composable
fun ComparatorSheet() {
    val vm = LocalVm.current
    val app by vm.state.collectAsState()
    val cmp by vm.compare.collectAsState()
    if (app.reports.size < 2) {
        EmptyState("compare", "Deux relevés sont nécessaires", "Enregistrez au moins deux relevés pour les comparer.")
        return
    }
    ReportPicker("Relevé A", cmp.aId) { vm.setCompareSelection(it, cmp.bId) }
    ReportPicker("Relevé B", cmp.bId) { vm.setCompareSelection(cmp.aId, it) }
    AppButton("Comparer", { vm.runComparison() }, Modifier.fillMaxWidth(), Kind.Primary, "compare")
    if (cmp.message.isNotEmpty()) Callout(cmp.message, "warn", "info")
    val res = cmp.result
    if (res != null) {
        Glass(Modifier.fillMaxWidth(), padding = 14.dp) {
            Row(Modifier.fillMaxWidth().padding(bottom = 6.dp)) {
                Text("Paramètre", Modifier.weight(1.4f), style = MaterialTheme.typography.labelLarge)
                Text("A", Modifier.weight(0.8f), textAlign = TextAlign.End, style = MaterialTheme.typography.labelLarge)
                Text("B", Modifier.weight(0.8f), textAlign = TextAlign.End, style = MaterialTheme.typography.labelLarge)
                Text("Écart", Modifier.weight(0.8f), textAlign = TextAlign.End, style = MaterialTheme.typography.labelLarge)
            }
            if (res.rows.isEmpty()) Muted("Aucune mesure commune à comparer.")
            res.rows.forEach { r ->
                Row(Modifier.fillMaxWidth().padding(vertical = 4.dp)) {
                    Text(r.label, Modifier.weight(1.4f), style = MaterialTheme.typography.bodyMedium)
                    Text(r.a, Modifier.weight(0.8f), textAlign = TextAlign.End, style = MaterialTheme.typography.bodyMedium)
                    Text(r.b, Modifier.weight(0.8f), textAlign = TextAlign.End, style = MaterialTheme.typography.bodyMedium)
                    Text(r.delta, Modifier.weight(0.8f), textAlign = TextAlign.End, style = MaterialTheme.typography.bodyMedium, fontWeight = FontWeight.Bold)
                }
            }
            Spacer(Modifier.height(6.dp))
            Muted("A : " + res.a.title() + " · B : " + res.b.title() + " · distance entre les stations : " + res.distance)
        }
        AppButton("Analyser la différence avec l’IA", { vm.compareAi() }, Modifier.fillMaxWidth(), Kind.Tonal, "sparkle", busy = cmp.aiBusy, enabled = app.serviceEnabled && app.online)
        if (!app.serviceEnabled) Muted("Aucun serveur n’est connecté : l’analyse assistée est indisponible.")
        if (cmp.aiText.isNotEmpty()) Callout(cmp.aiText, "", "sparkle")
    }
}

// ------------------------------------------------------------------ Alerte écologique

@Composable
fun EmergencySheet() {
    val vm = LocalVm.current
    val bridge = LocalPermissions.current
    var text by rememberSaveable { mutableStateOf("") }
    var busy by remember { mutableStateOf(false) }
    Callout("Pollution, mortalité de poissons, déversement : décrivez la situation. L’alerte est enregistrée en priorité avec votre position, puis synchronisée dès que possible. En cas de danger immédiat, contactez les secours.", "danger", "alert")
    Field(text, { text = it }, "Description de la situation", minLines = 4, maxLength = 2000)
    AppButton("Enregistrer l’alerte", {
        busy = true
        val send = { vm.submitEmergency(text) { busy = false } }
        bridge.ensure(LOCATION_PERMS, any = true, onDenied = { send() }) { send() }
    }, Modifier.fillMaxWidth(), Kind.Danger, "alert", busy = busy)
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/ui/SheetsTools.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/ui"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/ui/Theme.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.ui

import android.app.Activity
import android.provider.Settings
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Shapes
import androidx.compose.material3.Typography
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.remember
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.view.WindowCompat

/** Couleurs sémantiques : palette sobre et contrastée, surfaces planes. */
@Immutable
class AppColors(
    val dark: Boolean,
    val ok: Color, val okSoft: Color,
    val warn: Color, val warnSoft: Color,
    val danger: Color, val dangerSoft: Color,
    val infoSoft: Color,
    val line: Color,
    val muted: Color,
    val abyss: Color, val deep: Color, val lagoon: Color, val aqua: Color, val mint: Color,
    val glassFill: Color, val glassFillStrong: Color, val glassEdge: Color, val glassEdgeSoft: Color
)

val LocalAppColors = staticCompositionLocalOf<AppColors> { error("AppColors non fournies") }
val LocalReducedMotion = staticCompositionLocalOf { false }

private val DarkColors = AppColors(
    dark = true,
    ok = Color(0xFF6FD3A5), okSoft = Color(0xFF123428),
    warn = Color(0xFFF2C26B), warnSoft = Color(0xFF3A2F14),
    danger = Color(0xFFFF8F85), dangerSoft = Color(0xFF3F1A1C),
    infoSoft = Color(0xFF14304B),
    line = Color(0xFF263443), muted = Color(0xFF9FB0C0),
    abyss = Color(0xFF0D1319), deep = Color(0xFF141B23), lagoon = Color(0xFF1F6FB5), aqua = Color(0xFF6DB3F2), mint = Color(0xFF7CCBA6),
    glassFill = Color(0xFF141B23), glassFillStrong = Color(0xFF1A2430), glassEdge = Color(0xFF2B3A4A), glassEdgeSoft = Color(0xFF2B3A4A)
)

private val LightColors = AppColors(
    dark = false,
    ok = Color(0xFF166A3E), okSoft = Color(0xFFE3F3EA),
    warn = Color(0xFF8A4B08), warnSoft = Color(0xFFFCF0DA),
    danger = Color(0xFFB42318), dangerSoft = Color(0xFFFDECEA),
    infoSoft = Color(0xFFE4EFF9),
    line = Color(0xFFD5DDE5), muted = Color(0xFF4B5E70),
    abyss = Color(0xFFF3F6F9), deep = Color(0xFFE9EEF3), lagoon = Color(0xFF0B5394), aqua = Color(0xFF2E7DC1), mint = Color(0xFF1F7A5C),
    glassFill = Color.White, glassFillStrong = Color(0xFFF8FAFC), glassEdge = Color(0xFFD5DDE5), glassEdgeSoft = Color(0xFFD5DDE5)
)

private val darkScheme = darkColorScheme(
    primary = Color(0xFF6DB3F2), onPrimary = Color(0xFF06223D),
    primaryContainer = Color(0xFF12426E), onPrimaryContainer = Color(0xFFD6E9FB),
    secondary = Color(0xFF7CCBA6), onSecondary = Color(0xFF04281C),
    secondaryContainer = Color(0xFF14503F), onSecondaryContainer = Color(0xFFD8F7EA),
    tertiary = Color(0xFF8FB8D9), onTertiary = Color(0xFF03202F),
    background = Color(0xFF0D1319), onBackground = Color(0xFFE6EDF3),
    surface = Color(0xFF141B23), onSurface = Color(0xFFE6EDF3),
    surfaceVariant = Color(0xFF1D2833), onSurfaceVariant = Color(0xFF9FB0C0),
    surfaceContainerLowest = Color(0xFF0D1319), surfaceContainerLow = Color(0xFF111820), surfaceContainer = Color(0xFF17202A),
    surfaceContainerHigh = Color(0xFF1D2833), surfaceContainerHighest = Color(0xFF243140),
    outline = Color(0xFF6B7F92), outlineVariant = Color(0xFF263443),
    error = Color(0xFFFF8F85), onError = Color(0xFF3A0A07),
    errorContainer = Color(0xFF3F1A1C), onErrorContainer = Color(0xFFFFDAD6)
)

private val lightScheme = lightColorScheme(
    primary = Color(0xFF0B5394), onPrimary = Color.White,
    primaryContainer = Color(0xFFDCEBF9), onPrimaryContainer = Color(0xFF08233F),
    secondary = Color(0xFF1F7A5C), onSecondary = Color.White,
    secondaryContainer = Color(0xFFD5F0E4), onSecondaryContainer = Color(0xFF05382A),
    tertiary = Color(0xFF2E6E9E), onTertiary = Color.White,
    background = Color(0xFFF3F6F9), onBackground = Color(0xFF0F1D2B),
    surface = Color.White, onSurface = Color(0xFF0F1D2B),
    surfaceVariant = Color(0xFFE9EEF3), onSurfaceVariant = Color(0xFF4B5E70),
    surfaceContainerLowest = Color.White, surfaceContainerLow = Color(0xFFF8FAFC), surfaceContainer = Color(0xFFEFF3F7),
    surfaceContainerHigh = Color(0xFFE9EEF3), surfaceContainerHighest = Color(0xFFE1E8EE),
    outline = Color(0xFF7A8B9B), outlineVariant = Color(0xFFD5DDE5),
    error = Color(0xFFB42318), onError = Color.White,
    errorContainer = Color(0xFFFDECEA), onErrorContainer = Color(0xFF5C0F08)
)

private val appShapes = Shapes(
    extraSmall = RoundedCornerShape(6.dp), small = RoundedCornerShape(8.dp), medium = RoundedCornerShape(12.dp),
    large = RoundedCornerShape(14.dp), extraLarge = RoundedCornerShape(20.dp)
)

private val appTypography = Typography(
    headlineMedium = TextStyle(fontSize = 24.sp, lineHeight = 30.sp, fontWeight = FontWeight.Bold),
    titleLarge = TextStyle(fontSize = 21.sp, lineHeight = 27.sp, fontWeight = FontWeight.SemiBold),
    titleMedium = TextStyle(fontSize = 16.sp, lineHeight = 22.sp, fontWeight = FontWeight.SemiBold),
    bodyLarge = TextStyle(fontSize = 16.sp, lineHeight = 23.sp),
    bodyMedium = TextStyle(fontSize = 14.sp, lineHeight = 20.sp),
    bodySmall = TextStyle(fontSize = 12.sp, lineHeight = 17.sp),
    labelLarge = TextStyle(fontSize = 14.sp, lineHeight = 18.sp, fontWeight = FontWeight.SemiBold),
    labelMedium = TextStyle(fontSize = 12.sp, lineHeight = 16.sp, fontWeight = FontWeight.Medium)
)

/** « Animations supprimées » du système (échelle de durée nulle) : toute animation décorative est alors coupée. */
@Composable
fun rememberReducedMotion(): Boolean {
    val ctx = LocalContext.current
    return remember(ctx) {
        try {
            Settings.Global.getFloat(ctx.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) == 0f
        } catch (e: Exception) {
            false
        }
    }
}

@Composable
fun OubanguiTheme(theme: String, fontScale: Float, content: @Composable () -> Unit) {
    val dark = when (theme) {
        "dark" -> true
        "light" -> false
        else -> isSystemInDarkTheme()
    }
    val colors = if (dark) DarkColors else LightColors
    val density = LocalDensity.current
    val view = LocalView.current
    if (!view.isInEditMode) {
        SideEffect {
            val window = (view.context as? Activity)?.window
            if (window != null) {
                val controller = WindowCompat.getInsetsController(window, view)
                controller.isAppearanceLightStatusBars = !dark
                controller.isAppearanceLightNavigationBars = !dark
            }
        }
    }
    CompositionLocalProvider(
        LocalAppColors provides colors,
        LocalReducedMotion provides rememberReducedMotion(),
        LocalDensity provides Density(density.density, density.fontScale * fontScale)
    ) {
        MaterialTheme(
            colorScheme = if (dark) darkScheme else lightScheme,
            typography = appTypography,
            shapes = appShapes,
            content = content
        )
    }
}

@Composable
fun levelColor(level: String): Color {
    val c = LocalAppColors.current
    return when (level) {
        "ok" -> c.ok
        "warn" -> c.warn
        "danger" -> c.danger
        else -> MaterialTheme.colorScheme.primary
    }
}

@Composable
fun levelSoft(level: String): Color {
    val c = LocalAppColors.current
    return when (level) {
        "ok" -> c.okSoft
        "warn" -> c.warnSoft
        "danger" -> c.dangerSoft
        else -> c.infoSoft
    }
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/ui/Theme.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/vm"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/vm/AppViewModel.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.vm

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import cf.oubangui.smartpro.OubanguiApp
import cf.oubangui.smartpro.core.fmt
import cf.oubangui.smartpro.core.isNum
import cf.oubangui.smartpro.core.todayKey
import cf.oubangui.smartpro.data.AppConfig
import cf.oubangui.smartpro.data.Profile
import cf.oubangui.smartpro.data.Quota
import cf.oubangui.smartpro.data.Report
import cf.oubangui.smartpro.data.Session
import cf.oubangui.smartpro.data.toJson
import cf.oubangui.smartpro.device.AudioRecorder
import cf.oubangui.smartpro.device.BleProbe
import cf.oubangui.smartpro.device.BleUuids
import cf.oubangui.smartpro.device.ConnectivityMonitor
import cf.oubangui.smartpro.device.LocationProvider
import cf.oubangui.smartpro.device.PositionException
import cf.oubangui.smartpro.device.Tts
import cf.oubangui.smartpro.domain.Security
import cf.oubangui.smartpro.domain.validOrcid
import cf.oubangui.smartpro.io.ExportFile
import cf.oubangui.smartpro.net.Endpoints
import cf.oubangui.smartpro.net.EnvironmentService
import cf.oubangui.smartpro.net.InstitutionApi
import cf.oubangui.smartpro.net.RegistryService
import cf.oubangui.smartpro.net.serviceErrorMessage
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharedFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asSharedFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.flowOf
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.json.JSONArray
import org.json.JSONObject
import kotlin.math.min

/** Erreur dont le message est destiné à l'utilisateur. */
class UserMessage(message: String) : Exception(message)

fun positionErrorMessage(e: Throwable): String = when ((e as? PositionException)?.code) {
    1 -> "Accès à la position refusé. Autorisez la localisation dans les paramètres du téléphone."
    2 -> "Position indisponible. Vérifiez que le GPS est activé."
    3 -> "La localisation a pris trop de temps. Réessayez."
    else -> "Impossible d’obtenir votre position."
}

fun fmtTemperature(c: Double?, units: String): String {
    if (c == null || !isNum(c)) return "—"
    return if (units == "imperial") fmt(c * 9 / 5 + 32) + " °F" else fmt(c) + " °C"
}

@OptIn(ExperimentalCoroutinesApi::class)
class AppViewModel(app: Application) : AndroidViewModel(app) {
    internal val oa: OubanguiApp = app as OubanguiApp
    internal val prefs = oa.prefs
    internal val dao = oa.db.reports()
    internal val photos = oa.photos
    internal val api = InstitutionApi(prefs)
    internal val registry = RegistryService(prefs)
    internal val location = LocationProvider(app)
    internal val recorder = AudioRecorder(app)
    val tts = Tts(app)
    private val connectivity = ConnectivityMonitor(app)

    internal val _state = MutableStateFlow(initialState())
    val state: StateFlow<AppState> = _state.asStateFlow()
    internal val _obs = MutableStateFlow(ObsState())
    val obs: StateFlow<ObsState> = _obs.asStateFlow()
    internal val _pai = MutableStateFlow(PaiState())
    val pai: StateFlow<PaiState> = _pai.asStateFlow()
    internal val _chat = MutableStateFlow(ChatState())
    val chat: StateFlow<ChatState> = _chat.asStateFlow()
    internal val _species = MutableStateFlow(SpeciesState())
    val species: StateFlow<SpeciesState> = _species.asStateFlow()
    internal val _biblio = MutableStateFlow(BiblioState())
    val biblio: StateFlow<BiblioState> = _biblio.asStateFlow()
    internal val _radar = MutableStateFlow(RadarState())
    val radar: StateFlow<RadarState> = _radar.asStateFlow()
    internal val _compare = MutableStateFlow(CompareState())
    val compare: StateFlow<CompareState> = _compare.asStateFlow()
    internal val _diag = MutableStateFlow<List<DiagRow>>(emptyList())
    val diag: StateFlow<List<DiagRow>> = _diag.asStateFlow()
    internal val _io = MutableStateFlow(IoState())
    val io: StateFlow<IoState> = _io.asStateFlow()
    internal val _qrScan = MutableStateFlow(QrScanState())
    val qrScan: StateFlow<QrScanState> = _qrScan.asStateFlow()
    internal val _ble = MutableStateFlow(BleScanState())
    val bleState: StateFlow<BleScanState> = _ble.asStateFlow()
    internal val _pendingExport = MutableStateFlow<ExportFile?>(null)
    val pendingExport: StateFlow<ExportFile?> = _pendingExport.asStateFlow()
    private val _toasts = MutableSharedFlow<ToastMsg>(extraBufferCapacity = 16)
    val toasts: SharedFlow<ToastMsg> = _toasts.asSharedFlow()

    internal var ble: BleProbe? = null
    internal var syncJob: Job? = null
    internal var queueJob: Job? = null
    internal var obsGen = 0
    internal var paiGen = 0
    private var lastTouch = 0L
    private var toastSeq = 0L

    private fun initialState(): AppState {
        val stored = prefs.session
        val valid = stored?.let { if (sessionExpired(it)) null else it }
        if (stored != null && valid == null) prefs.session = null
        return AppState(
            onboardingDone = prefs.onboardingDone,
            userEmail = valid?.email,
            loginNotice = if (stored != null && valid == null) "Session expirée : reconnectez-vous." else "",
            online = connectivity.online.value,
            config = prefs.config,
            quotaCount = prefs.quota.count,
            profile = prefs.profile,
            theme = prefs.theme,
            fontScale = prefs.fontScale,
            voiceGuidance = prefs.voiceGuidance,
            welcomeSound = prefs.welcomeSound,
            secureScreen = prefs.secureScreen,
            env = prefs.envCache
        )
    }

    /** La connexion est permanente : elle ne prend fin que par la déconnexion ou l'effacement des données de l'application. */
    @Suppress("UNUSED_PARAMETER")
    private fun sessionExpired(s: Session): Boolean = false

    init {
        viewModelScope.launch {
            _state.map { it.userEmail }.distinctUntilChanged()
                .flatMapLatest { email -> if (email == null) flowOf(emptyList<Report>()) else dao.observe(email) }
                .collect { list -> _state.update { it.copy(reports = list) } }
        }
        viewModelScope.launch {
            connectivity.online.collect { on ->
                _state.update { it.copy(online = on) }
                if (on && _state.value.userEmail != null) {
                    checkService()
                    processIdentifyQueue(true)
                    syncAll(true)
                    flushFeedbackRelay()
                }
            }
        }
        viewModelScope.launch {
            while (isActive) {
                delay(15000)
                if (_state.value.userEmail != null && readSession() == null) endSession("Session expirée : reconnectez-vous.")
            }
        }
        if (_state.value.userEmail != null) onSessionStarted(_state.value.userEmail!!, restored = true)
    }

    // ------------------------------------------------------------------ Session

    internal fun readSession(): Session? {
        val s = prefs.session ?: return null
        return if (sessionExpired(s)) null else s
    }

    /** À appeler à chaque interaction : prolonge la session (au plus une écriture toutes les 5 secondes). */
    fun touchSession() {
        if (_state.value.userEmail == null) return
        val now = System.currentTimeMillis()
        if (now - lastTouch < 5000) return
        val s = readSession()
        if (s == null) {
            endSession("Session expirée : reconnectez-vous.")
            return
        }
        lastTouch = now
        prefs.session = s.copy(last = now)
    }

    // ------------------------------------------------------------------ Messages

    fun toast(message: String, assertive: Boolean = false, durationMs: Long = if (assertive) 6000L else 3500L) {
        _toasts.tryEmit(ToastMsg(++toastSeq, message, assertive, durationMs))
        if (assertive && _state.value.voiceGuidance) tts.speak(message)
    }

    fun speakOnDemand(text: String) {
        if (!tts.available) {
            toast("La lecture vocale n’est pas disponible sur cet appareil.", true)
            return
        }
        tts.speak(text)
    }

    // ------------------------------------------------------------------ Navigation et fenêtres

    fun selectTab(index: Int) = _state.update { if (it.tab == index) it else it.copy(prevTab = it.tab, tab = index) }

    fun openSheet(sheet: Sheet) {
        closeSheetResources(_state.value.sheet)
        _state.update { it.copy(sheet = sheet) }
        when (sheet) {
            is Sheet.Observation -> resetObservation()
            is Sheet.PhotoAi -> resetPhotoAi()
            is Sheet.Assistant -> loadChat()
            is Sheet.Diagnostic -> runDiagnostic()
            is Sheet.Settings -> refreshStorageInfo()
            is Sheet.Comparator -> prepareComparator()
            is Sheet.Radar -> _radar.value = RadarState()
            is Sheet.Export -> _io.update { it.copy(exportStatus = "", importStatus = "") }
            is Sheet.QrScan -> _qrScan.value = QrScanState()
            else -> Unit
        }
    }

    fun closeSheet() {
        closeSheetResources(_state.value.sheet)
        _state.update { it.copy(sheet = null) }
    }

    /** Libère ce qu'une fenêtre fermée ne doit pas laisser derrière elle (photos non enregistrées, enregistrement, sonde). */
    private fun closeSheetResources(sheet: Sheet?) {
        when (sheet) {
            is Sheet.Observation -> {
                if (_obs.value.phase == 0) photos.deleteAll(_obs.value.photos)
                ble?.disconnect()
                _ble.value = BleScanState()
            }
            is Sheet.PhotoAi -> if (_pai.value.phase == 0) photos.deleteAll(_pai.value.photos)
            is Sheet.Assistant -> {
                recorder.cancel()
                _chat.update { it.copy(recording = false) }
                tts.stop()
            }
            else -> tts.stop()
        }
    }

    fun completeOnboarding() {
        prefs.onboardingDone = true
        _state.update { it.copy(onboardingDone = true) }
    }

    // ------------------------------------------------------------------ Réglages

    fun setTheme(theme: String) {
        prefs.theme = theme
        _state.update { it.copy(theme = theme) }
    }

    fun setFontScale(scale: Float) {
        prefs.fontScale = scale
        _state.update { it.copy(fontScale = scale) }
    }

    fun setVoiceGuidance(on: Boolean) {
        prefs.voiceGuidance = on
        _state.update { it.copy(voiceGuidance = on) }
        if (!on) tts.stop()
    }

    fun setWelcomeSound(on: Boolean) {
        prefs.welcomeSound = on
        _state.update { it.copy(welcomeSound = on) }
    }

    fun setSecureScreen(on: Boolean) {
        prefs.secureScreen = on
        _state.update { it.copy(secureScreen = on) }
    }

    fun saveProfile(p: Profile) {
        val clean = p.copy(
            name = p.name.trim(), orcid = p.orcid.trim().uppercase(), institution = p.institution.trim()
        )
        if (clean.orcid.isNotEmpty() && !validOrcid(clean.orcid)) {
            _state.update { it.copy(profileError = "Identifiant ORCID invalide : vérifiez les 16 caractères (clé de contrôle incorrecte).") }
            return
        }
        prefs.profile = clean
        _state.update { it.copy(profile = clean, profileError = "") }
        toast("Profil enregistré.")
    }

    /** Réglages avancés. Renvoie un message d'erreur, ou une chaîne vide si tout est valide et enregistré. */
    fun saveConfig(serviceUrl: String, crossrefMailto: String, dailyQuota: String, bleService: String, blePh: String, bleSalinity: String): String {
        val url = serviceUrl.trim().trimEnd('/')
        val candidate = AppConfig(url, crossrefMailto.trim(), 15, "", "", "")
        if (url.isNotEmpty() && !candidate.serviceEnabled) return "L’adresse du serveur doit commencer par https:// (http:// n’est accepté que pour localhost)."
        val mail = crossrefMailto.trim()
        if (mail.isNotEmpty() && !Regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]{2,}$").matches(mail)) return "L’adresse e-mail Crossref est invalide."
        val quota = dailyQuota.trim().toIntOrNull()
        if (quota == null || quota < 1 || quota > 1000) return "Le quota quotidien doit être un entier entre 1 et 1000."
        for (u in listOf(bleService, blePh, bleSalinity)) {
            if (u.trim().isNotEmpty() && BleUuids.parse(u) == null) return "Identifiant Bluetooth invalide : utilisez un UUID complet ou un code hexadécimal court."
        }
        if (blePh.trim().isNotEmpty() && bleService.trim().isEmpty()) return "Renseignez aussi le service Bluetooth personnalisé."
        if (bleSalinity.trim().isNotEmpty() && bleService.trim().isEmpty()) return "Renseignez aussi le service Bluetooth personnalisé."
        val cfg = AppConfig(url, mail, quota, bleService.trim(), blePh.trim(), bleSalinity.trim())
        prefs.config = cfg
        _state.update { it.copy(config = cfg, serviceReachable = null, serviceAi = null) }
        checkService()
        toast("Réglages enregistrés.")
        return ""
    }

    fun refreshStorageInfo() {
        val email = _state.value.userEmail ?: return
        viewModelScope.launch {
            val text = withContext(Dispatchers.IO) {
                val count = dao.count(email)
                var bytes = 0L
                getApplication<Application>().filesDir.walkTopDown().forEach { if (it.isFile) bytes += it.length() }
                getApplication<Application>().getDatabasePath("oubangui_smartpro.db").let { if (it.exists()) bytes += it.length() }
                val free = getApplication<Application>().filesDir.usableSpace
                "$count relevé(s) sur l’appareil · " + fmt(bytes / 1048576.0, 1) + " Mo utilisés · " + fmt(free / 1048576.0, 0) +
                    " Mo libres · stockage interne protégé (exclu des sauvegardes cloud)."
            }
            _state.update { it.copy(storageInfo = text) }
        }
    }

    // ------------------------------------------------------------------ Quota et serveur

    internal fun applyServerQuota(res: JSONObject?) {
        val q = prefs.quota
        val used = res?.optJSONObject("quota")?.let { if (it.has("used")) it.optInt("used", q.count) else null }
        val next = Quota(todayKey(), used ?: (q.count + 1))
        prefs.quota = next
        _state.update { it.copy(quotaCount = next.count) }
    }

    internal fun quotaLeft(): Int = _state.value.quotaLeft

    fun checkService() {
        viewModelScope.launch {
            if (!_state.value.serviceEnabled) {
                _state.update { it.copy(serviceReachable = null, serviceAi = null) }
                return@launch
            }
            try {
                val h = api.health()
                _state.update { it.copy(serviceReachable = true, serviceAi = if (h.has("ai")) h.optBoolean("ai") else null) }
            } catch (e: Exception) {
                _state.update { it.copy(serviceReachable = false) }
            }
        }
    }

    // ------------------------------------------------------------------ Conditions du site

    fun loadEnvironment(useGps: Boolean) {
        viewModelScope.launch {
            _state.update { it.copy(envLoading = true, envMessage = null) }
            try {
                var lat = Endpoints.BANGUI_LAT
                var lon = Endpoints.BANGUI_LON
                var label = Endpoints.BANGUI_LABEL
                if (useGps) {
                    val c = try { location.current() } catch (e: PositionException) { throw UserMessage(positionErrorMessage(e)) }
                    lat = c.lat
                    lon = c.lon
                    label = "Position " + cf.oubangui.smartpro.core.fix(lat, 3) + ", " + cf.oubangui.smartpro.core.fix(lon, 3)
                }
                val env = try {
                    EnvironmentService.fetch(lat, lon, label)
                } catch (e: Exception) {
                    throw UserMessage("Services météo et hydrologie injoignables.")
                }
                prefs.envCache = env
                _state.update { it.copy(env = env, envLoading = false) }
            } catch (e: UserMessage) {
                val cached = prefs.envCache
                _state.update { it.copy(env = cached ?: it.env, envLoading = false, envMessage = if (cached == null) e.message else null) }
                toast(e.message ?: "", true)
            }
        }
    }

    // ------------------------------------------------------------------ Synchronisation (serveur de l'institution)

    fun syncAll(quiet: Boolean = false) {
        val st = _state.value
        if (!st.serviceEnabled || st.syncing) return
        val owner = st.userEmail ?: return
        if (prefs.session == null || prefs.token.isEmpty()) {
            if (!quiet) toast("Reconnectez-vous en ligne pour synchroniser.", true)
            return
        }
        _state.update { it.copy(syncing = true) }
        syncJob = viewModelScope.launch {
            try {
                val pending = dao.all(owner).filter { !it.synced }.sortedByDescending { it.priority }
                var done = 0
                for (batch in pending.chunked(10)) {
                    // Le serveur ne conserve pas les images : elles restent sur l'appareil et ne sont pas envoyées.
                    val arr = JSONArray()
                    batch.forEach { arr.put(it.toJson(emptyList())) }
                    val res = api.observations(arr)
                    val savedArr = res.optJSONArray("saved") ?: JSONArray()
                    val saved = (0 until savedArr.length()).map { savedArr.optString(it) }.toSet()
                    for (r in batch) if (saved.contains(r.occurrenceID)) {
                        dao.put(r.copy(synced = true))
                        done++
                    }
                }
                val queue = prefs.feedbackQueue
                if (queue.isNotEmpty()) {
                    val arr = JSONArray()
                    queue.take(50).forEach { arr.put(JSONObject().put("date", it.date).put("text", it.text).put("from", it.from)) }
                    api.feedback(arr)
                    prefs.feedbackQueue = prefs.feedbackQueue.drop(min(queue.size, 50))
                }
                if (!quiet) toast(if (pending.isNotEmpty()) "$done relevé(s) synchronisé(s)." else "Tout est déjà synchronisé.")
            } catch (e: Exception) {
                if (!quiet) toast(serviceErrorMessage(e), true)
            } finally {
                _state.update { it.copy(syncing = false) }
            }
        }
    }

    override fun onCleared() {
        ble?.disconnect()
        recorder.cancel()
        tts.shutdown()
        super.onCleared()
    }

}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/vm/AppViewModel.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/vm"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/vm/UiModels.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.vm

import android.bluetooth.BluetoothDevice
import cf.oubangui.smartpro.data.AppConfig
import cf.oubangui.smartpro.data.ChatMsg
import cf.oubangui.smartpro.data.EnvData
import cf.oubangui.smartpro.data.Profile
import cf.oubangui.smartpro.data.Report
import cf.oubangui.smartpro.device.Position
import cf.oubangui.smartpro.net.Publication
import cf.oubangui.smartpro.net.TaxonInfo

enum class AuthMode { LOGIN, SIGNUP }

enum class LegalDoc(val title: String, val asset: String, val subtitle: String) {
    PRIVACY("Politique de confidentialité", "politique_confidentialite.md", "Comment vos données et votre localisation sont protégées et traitées."),
    TERMS("Conditions d’utilisation", "conditions_utilisation.md", "Règles d’usage, responsabilités sur le terrain et licences scientifiques."),
    SAFETY("Sécurité et guide scientifique", "informations_securite_scientifique.md", "Limites des modèles, sécurité des données et conseils d’utilisation."),
    WELCOME("Présentation et accueil", "ecran_bienvenue_integration.md", "Contenu et comportement de l’écran de bienvenue.")
}

/** Fenêtre (feuille) ouverte au premier plan ; une seule à la fois. */
sealed class Sheet {
    object Observation : Sheet()
    object Settings : Sheet()
    object Assistant : Sheet()
    object PhotoAi : Sheet()
    object Diagnostic : Sheet()
    object Export : Sheet()
    object Glossary : Sheet()
    object Radar : Sheet()
    object Comparator : Sheet()
    object Emergency : Sheet()
    object Feedback : Sheet()
    object QrScan : Sheet()
    object Methods : Sheet()
    object Terms : Sheet()
    object About : Sheet()
    object Legal : Sheet()
    class Detail(val id: String) : Sheet()
    class Qr(val id: String) : Sheet()
    class Document(val doc: LegalDoc) : Sheet()
}

class ToastMsg(val id: Long, val message: String, val assertive: Boolean, val durationMs: Long)

data class AppState(
    val onboardingDone: Boolean,
    val userEmail: String?,
    val authMode: AuthMode = AuthMode.LOGIN,
    val loginError: String = "",
    val loginNotice: String = "",
    val signupError: String = "",
    val authBusy: Boolean = false,
    val tab: Int = 0,
    val prevTab: Int = 0,
    val online: Boolean = true,
    val config: AppConfig,
    val serviceReachable: Boolean? = null,
    /** Réponse de /v1/health : l'IA est-elle configurée sur le serveur ? null si inconnu. */
    val serviceAi: Boolean? = null,
    val secureScreen: Boolean = false,
    val sheet: Sheet? = null,
    val env: EnvData? = null,
    val envLoading: Boolean = false,
    val envMessage: String? = null,
    val reports: List<Report> = emptyList(),
    val filter: String = "all",
    val query: String = "",
    val quotaCount: Int = 0,
    val verifiedOnly: Boolean = false,
    val profile: Profile = Profile(),
    val theme: String = "system",
    val fontScale: Float = 1f,
    val voiceGuidance: Boolean = false,
    val welcomeSound: Boolean = true,
    val profileError: String = "",
    val storageInfo: String = "",
    val syncing: Boolean = false
) {
    val serviceEnabled: Boolean get() = config.serviceEnabled
    val quotaLeft: Int get() = maxOf(0, config.dailyQuota - quotaCount)
    val queued: Int get() = reports.count { it.identifyQueued }
}

data class ObsState(
    val phase: Int = 0,
    val locality: String = "",
    val habitat: String = "",
    val name: String = "",
    val vernacular: String = "",
    val count: String = "",
    val altitude: String = "",
    val notes: String = "",
    val values: Map<String, String> = emptyMap(),
    val coords: Position? = null,
    val gpsText: String = "Position non demandée",
    val gpsLevel: String = "",
    val gpsBusy: Boolean = false,
    val env: EnvData? = null,
    val taxon: TaxonInfo? = null,
    val taxonLoading: Boolean = false,
    val taxonNotFound: String? = null,
    val taxonUnreachable: Boolean = false,
    val photos: List<String> = emptyList(),
    val bleText: String = "",
    val error: String = "",
    val saving: Boolean = false,
    val outcome: String = "",
    val resultId: String? = null
)

data class BleScanState(
    val visible: Boolean = false,
    val scanning: Boolean = false,
    val devices: List<BluetoothDevice> = emptyList(),
    val message: String = ""
)

data class PaiState(
    val photos: List<String> = emptyList(),
    val useGps: Boolean = true,
    val locality: String = "",
    val error: String = "",
    val phase: Int = 0,
    val loadingLabel: String = "",
    val resultId: String? = null,
    val message: String = ""
)

data class ChatState(
    val messages: List<ChatMsg> = emptyList(),
    val input: String = "",
    val busy: Boolean = false,
    val error: String = "",
    val includeContext: Boolean = false,
    val recording: Boolean = false
)

/** phase : 0 repos, 1 chargement, 2 résultat, 3 message. */
data class SpeciesState(val query: String = "", val phase: Int = 0, val result: TaxonInfo? = null, val message: String = "")

data class BiblioState(val query: String = "", val phase: Int = 0, val items: List<Publication> = emptyList(), val message: String = "")

class CommunityItem(val taxon: String, val distanceKm: Double, val date: String)

data class RadarState(
    val busy: Boolean = false,
    val done: Boolean = false,
    val own: List<Pair<Report, Double>> = emptyList(),
    val community: List<CommunityItem> = emptyList(),
    val message: String = ""
)

class CompareRow(val label: String, val a: String, val b: String, val delta: String)

class CompareResult(val a: Report, val b: Report, val rows: List<CompareRow>, val distance: String)

data class CompareState(
    val aId: String = "",
    val bId: String = "",
    val result: CompareResult? = null,
    val aiBusy: Boolean = false,
    val aiText: String = "",
    val message: String = ""
)

class DiagRow(val label: String, val level: String, val chip: String, val hint: String)

data class IoState(
    val verifiedOnlyExport: Boolean = false,
    val exportStatus: String = "",
    val importStatus: String = "",
    val busy: Boolean = false
)

data class QrScanState(val status: String = "Activation de la caméra…", val active: Boolean = true)
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/vm/UiModels.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/vm"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/vm/VmAuth.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.vm

import androidx.lifecycle.viewModelScope
import cf.oubangui.smartpro.data.AuthGuard
import cf.oubangui.smartpro.data.ChatMsg
import cf.oubangui.smartpro.data.Session
import cf.oubangui.smartpro.domain.Security
import cf.oubangui.smartpro.domain.checkPassword
import cf.oubangui.smartpro.domain.emailError
import cf.oubangui.smartpro.domain.normalizeEmail
import cf.oubangui.smartpro.net.HttpException
import cf.oubangui.smartpro.net.ServiceUnavailable
import cf.oubangui.smartpro.net.serviceErrorMessage
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.security.MessageDigest
import java.security.SecureRandom
import java.util.Base64
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.PBEKeySpec
import kotlin.math.ceil
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow

// ------------------------------------------------------------------ Dérivation du mot de passe (PBKDF2-SHA256, sel aléatoire)

private fun derivePassword(password: String, salt: ByteArray, iterations: Int): String {
    val spec = PBEKeySpec(password.toCharArray(), salt, iterations, 256)
    try {
        val key = SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).encoded
        return Base64.getEncoder().encodeToString(key)
    } finally {
        spec.clearPassword()
    }
}

private suspend fun AppViewModel.saveAccount(email: String, password: String, source: String) {
    val salt = ByteArray(16).also { SecureRandom().nextBytes(it) }
    val hash = withContext(Dispatchers.Default) { derivePassword(password, salt, Security.PBKDF2_ITERATIONS) }
    val accounts = prefs.accounts
    accounts.put(
        email,
        JSONObject().put("salt", Base64.getEncoder().encodeToString(salt)).put("hash", hash)
            .put("iterations", Security.PBKDF2_ITERATIONS).put("source", source)
    )
    prefs.accounts = accounts
}

private suspend fun AppViewModel.checkAccount(email: String, password: String): Boolean {
    val account = prefs.accounts.optJSONObject(email) ?: return false
    if (state.value.serviceEnabled && account.optString("source") != "server") return false
    val salt = try { Base64.getDecoder().decode(account.optString("salt")) } catch (e: IllegalArgumentException) { return false }
    val expected = account.optString("hash")
    val iterations = account.optInt("iterations", Security.PBKDF2_ITERATIONS)
    val actual = withContext(Dispatchers.Default) { derivePassword(password, salt, iterations) }
    return MessageDigest.isEqual(actual.toByteArray(), expected.toByteArray())
}

// ------------------------------------------------------------------ Verrouillage progressif après échecs

fun AppViewModel.lockRemaining(): Int {
    val until = prefs.authGuard.until
    return max(0, ceil((until - System.currentTimeMillis()) / 1000.0).toInt())
}

private fun AppViewModel.registerFailure(): Int {
    var g = prefs.authGuard
    g = g.copy(count = g.count + 1)
    if (g.count >= Security.MAX_ATTEMPTS) {
        val wait = min(Security.LOCK_BASE_S * 2.0.pow(g.level), 3600.0)
        g = AuthGuard(0, g.level + 1, System.currentTimeMillis() + (wait * 1000).toLong())
    }
    prefs.authGuard = g
    return lockRemaining()
}

// ------------------------------------------------------------------ Écrans de connexion et de création de compte

fun AppViewModel.setAuthMode(mode: AuthMode) {
    _state.update { it.copy(authMode = mode, loginError = "", signupError = "", loginNotice = "") }
}

private fun AppViewModel.startSession(email: String, token: String?) {
    prefs.token = token ?: ""
    val now = System.currentTimeMillis()
    prefs.session = Session(email, now, now)
    prefs.authGuard = AuthGuard()
    _state.update { it.copy(userEmail = email, authMode = AuthMode.LOGIN, loginError = "", signupError = "", loginNotice = "", tab = 0, prevTab = 0) }
    onSessionStarted(email, restored = false)
}

/** Initialise ce qui dépend du compte : relevés orphelins, historique de l'assistant, état du serveur, files d'attente. */
fun AppViewModel.onSessionStarted(email: String, restored: Boolean) {
    viewModelScope.launch {
        dao.claimLegacy(email)
        _state.update { it.copy(env = prefs.envCache ?: it.env) }
    }
    loadChat()
    checkService()
    if (!restored) {
        processIdentifyQueue(true)
        syncAll(true)
    }
}

fun AppViewModel.login(emailRaw: String, password: String) {
    if (state.value.authBusy) return
    val email = normalizeEmail(emailRaw)
    _state.update { it.copy(loginError = "", loginNotice = "") }
    val lock = lockRemaining()
    if (lock > 0) {
        _state.update { it.copy(loginError = "Trop de tentatives. Réessayez dans $lock secondes.") }
        return
    }
    val invalid = emailError(email).ifEmpty { if (password.isEmpty()) "Saisissez votre mot de passe." else "" }
    if (invalid.isNotEmpty()) {
        _state.update { it.copy(loginError = invalid) }
        return
    }
    _state.update { it.copy(authBusy = true) }
    viewModelScope.launch {
        fun fail() {
            val wait = registerFailure()
            _state.update {
                it.copy(loginError = if (wait > 0) "Trop de tentatives. Accès bloqué pendant $wait secondes." else "Identifiants incorrects.")
            }
        }
        suspend fun offline() {
            if (checkAccount(email, password)) startSession(email, null) else fail()
        }
        try {
            if (state.value.serviceEnabled) {
                try {
                    val token = api.login(email, password)
                    saveAccount(email, password, "server")
                    startSession(email, token)
                } catch (e: HttpException) {
                    if (e.status == 401) fail()
                    else if (e.status > 0) _state.update { it.copy(loginError = e.message ?: "Connexion impossible pour le moment.") }
                    else offline()
                } catch (e: ServiceUnavailable) {
                    offline()
                }
            } else offline()
        } catch (e: Exception) {
            _state.update { it.copy(loginError = "Connexion impossible pour le moment.") }
        } finally {
            _state.update { it.copy(authBusy = false) }
        }
    }
}

fun AppViewModel.signup(emailRaw: String, password: String, confirm: String, termsAccepted: Boolean) {
    if (state.value.authBusy) return
    val email = normalizeEmail(emailRaw)
    _state.update { it.copy(signupError = "") }
    val check = checkPassword(password, email)
    val invalid = emailError(email)
        .ifEmpty { if (!check.ok) check.message else "" }
        .ifEmpty { if (password != confirm) "Les deux mots de passe ne sont pas identiques." else "" }
        .ifEmpty { if (!termsAccepted) "Veuillez accepter les conditions d’utilisation." else "" }
        .ifEmpty { if (!state.value.serviceEnabled && prefs.accounts.has(email)) "Un compte existe déjà avec cette adresse : connectez-vous." else "" }
    if (invalid.isNotEmpty()) {
        _state.update { it.copy(signupError = invalid) }
        return
    }
    _state.update { it.copy(authBusy = true) }
    viewModelScope.launch {
        try {
            val enabled = state.value.serviceEnabled
            val token = if (enabled) api.register(email, password) else null
            saveAccount(email, password, if (enabled) "server" else "local")
            startSession(email, token)
            toast("Compte créé. Bienvenue.")
        } catch (e: Exception) {
            _state.update { it.copy(signupError = serviceErrorMessage(e)) }
        } finally {
            _state.update { it.copy(authBusy = false) }
        }
    }
}

/** Ferme la session : jeton révoqué côté serveur, mémoire de travail effacée, retour à l'écran de connexion. */
fun AppViewModel.endSession(message: String) {
    val token = prefs.token
    prefs.token = ""
    prefs.session = null
    if (token.isNotEmpty() && state.value.serviceEnabled && state.value.online) {
        viewModelScope.launch {
            try { api.logoutWith(token) } catch (e: Exception) { /* le jeton expire de lui-même */ }
        }
    }
    ble?.disconnect()
    recorder.cancel()
    tts.stop()
    _obs.value = ObsState()
    _pai.value = PaiState()
    _chat.value = ChatState()
    _species.value = SpeciesState()
    _biblio.value = BiblioState()
    _radar.value = RadarState()
    _compare.value = CompareState()
    _io.value = IoState()
    _state.update {
        it.copy(userEmail = null, sheet = null, tab = 0, prevTab = 0, authMode = AuthMode.LOGIN, loginNotice = message, loginError = "", reports = emptyList(), storageInfo = "")
    }
}

fun AppViewModel.logout() = endSession("")

// ------------------------------------------------------------------ Historique de l'assistant (par compte)

fun AppViewModel.loadChat() {
    val email = state.value.userEmail ?: return
    val mine = prefs.chatHistory.filter { it.owner == email }
    _chat.update { it.copy(messages = mine, error = "", busy = false) }
}

internal fun AppViewModel.saveChat(list: List<ChatMsg>) {
    val email = state.value.userEmail ?: return
    val others = prefs.chatHistory.filter { it.owner != email }
    prefs.chatHistory = (others + list.takeLast(20)).takeLast(200)
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/vm/VmAuth.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/vm"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/vm/VmIo.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.vm

import android.Manifest
import android.app.Application
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.camera2.CameraManager
import android.net.Uri
import android.speech.RecognizerIntent
import androidx.lifecycle.viewModelScope
import cf.oubangui.smartpro.core.parseInstant
import cf.oubangui.smartpro.data.title
import cf.oubangui.smartpro.device.Perms
import cf.oubangui.smartpro.device.PositionException
import cf.oubangui.smartpro.io.ExportFile
import cf.oubangui.smartpro.io.ExportResult
import cf.oubangui.smartpro.io.Exporters
import cf.oubangui.smartpro.io.ImportException
import cf.oubangui.smartpro.io.Importer
import cf.oubangui.smartpro.io.PdfExporter
import cf.oubangui.smartpro.io.QrShare
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import javax.crypto.SecretKeyFactory

// ------------------------------------------------------------------ Exports

fun AppViewModel.setVerifiedExport(v: Boolean) = _io.update { it.copy(verifiedOnlyExport = v) }

/** kind : dwca, csv, geojson, pdf ou json. Le fichier est ensuite enregistré par le sélecteur de documents du système. */
fun AppViewModel.exportData(kind: String) {
    val email = state.value.userEmail ?: return
    if (_io.value.busy) return
    _io.update { it.copy(busy = true, exportStatus = "Préparation de l’export…") }
    viewModelScope.launch {
        try {
            val all = dao.all(email)
            val profile = state.value.profile
            val verified = _io.value.verifiedOnlyExport
            val result: ExportResult = withContext(Dispatchers.Default) {
                when (kind) {
                    "dwca" -> Exporters.dwca(all, verified, profile, email)
                    "csv" -> Exporters.csv(all)
                    "geojson" -> Exporters.geoJson(all)
                    "pdf" -> PdfExporter.build(all, profile, email, photos)
                    else -> Exporters.json(all, photos)
                }
            }
            if (result.file == null) {
                _io.update { it.copy(exportStatus = result.status) }
                toast(result.status, true)
            } else {
                _io.update { it.copy(exportStatus = result.status) }
                _pendingExport.value = result.file
            }
        } catch (e: Exception) {
            _io.update { it.copy(exportStatus = "Export impossible.") }
            toast("Export impossible.", true)
        } finally {
            _io.update { it.copy(busy = false) }
        }
    }
}

fun AppViewModel.onExportSaved(uri: Uri?) {
    val file: ExportFile = _pendingExport.value ?: return
    _pendingExport.value = null
    if (uri == null) {
        _io.update { it.copy(exportStatus = "Enregistrement annulé.") }
        return
    }
    viewModelScope.launch {
        try {
            withContext(Dispatchers.IO) {
                getApplication<Application>().contentResolver.openOutputStream(uri, "wt")?.use { it.write(file.bytes) }
                    ?: throw java.io.IOException("Flux indisponible")
            }
            _io.update { it.copy(exportStatus = it.exportStatus + " Fichier enregistré : " + file.name + ".") }
            toast("Fichier enregistré.")
        } catch (e: Exception) {
            _io.update { it.copy(exportStatus = "Enregistrement du fichier impossible.") }
            toast("Enregistrement du fichier impossible.", true)
        }
    }
}

// ------------------------------------------------------------------ Import (Darwin Core .zip, CSV, JSON)

fun AppViewModel.importFile(uri: Uri) {
    val email = state.value.userEmail ?: return
    if (_io.value.busy) return
    _io.update { it.copy(busy = true, importStatus = "Lecture du fichier…") }
    viewModelScope.launch {
        try {
            val bytes = withContext(Dispatchers.IO) {
                val input = getApplication<Application>().contentResolver.openInputStream(uri) ?: throw ImportException("READ")
                input.use { it.readNBytes((Importer.MAX_FILE_BYTES + 1).toInt()) }
            }
            if (bytes.size > Importer.MAX_FILE_BYTES) throw ImportException("SIZE")
            val parsed = withContext(Dispatchers.Default) { Importer.parse(bytes, photos, email) }
            val existing = dao.all(email).map { it.occurrenceID }.toMutableSet()
            var imported = 0
            var skipped = 0
            for (rec in parsed) {
                val valid = parseInstant(rec.date) != null
                if (!valid || existing.contains(rec.occurrenceID)) {
                    photos.deleteAll(rec.photos)
                    skipped++
                    continue
                }
                dao.put(rec.copy(owner = email, identifyQueued = false, synced = false))
                existing.add(rec.occurrenceID)
                imported++
            }
            val status = "$imported relevé(s) importé(s)" + (if (skipped > 0) ", $skipped ignoré(s) (doublons ou format invalide)" else "") + "."
            _io.update { it.copy(importStatus = status) }
            toast(status)
        } catch (e: Exception) {
            _io.update { it.copy(importStatus = "Import impossible : fichier illisible ou format non reconnu.") }
            toast("Import impossible : fichier illisible ou format non reconnu.", true)
        } finally {
            _io.update { it.copy(busy = false) }
        }
    }
}

// ------------------------------------------------------------------ QR Code : réception d'un relevé

fun AppViewModel.onQrScanned(text: String) {
    val email = state.value.userEmail ?: return
    if (!_qrScan.value.active) return
    val record = QrShare.parse(text, email)
    if (record == null) {
        _qrScan.update { it.copy(status = "Ce QR Code n’est pas un relevé Oubangui-SmartPro.") }
        return
    }
    _qrScan.update { it.copy(active = false) }
    viewModelScope.launch {
        dao.put(record)
        closeSheet()
        toast("Relevé importé : " + record.title(), true)
    }
}

fun AppViewModel.setQrStatus(text: String) = _qrScan.update { it.copy(status = text) }

// ------------------------------------------------------------------ Diagnostic de l'appareil

fun AppViewModel.runDiagnostic() {
    viewModelScope.launch {
        val app = getApplication<Application>()
        val st = state.value
        val pm = app.packageManager
        val asked = prefs.permissionsAsked
        fun row(label: String, level: String, chip: String, hint: String = "") = DiagRow(label, level, chip, hint)
        fun perm(label: String, present: Boolean, perms: List<String>, any: Boolean, hint: String): DiagRow {
            if (!present) return row(label, "danger", "Indisponible", hint)
            val ok = if (any) perms.any { Perms.granted(app, it) } else perms.all { Perms.granted(app, it) }
            if (ok) return row(label, "ok", "Autorisé")
            return if (perms.any { asked.contains(it) }) row(label, "danger", "Refusé", hint)
            else row(label, "info", "À autoriser", "L’autorisation sera demandée à la première utilisation.")
        }
        fun feature(label: String, ok: Boolean, hint: String) = if (ok) row(label, "ok", "Disponible") else row(label, "warn", "Indisponible", hint)
        val cryptoOk = try { SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256"); true } catch (e: Exception) { false }
        val speechIntent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
        val recognizer = pm.queryIntentActivities(speechIntent, PackageManager.MATCH_DEFAULT_ONLY).isNotEmpty()
        val bleOk = pm.hasSystemFeature(PackageManager.FEATURE_BLUETOOTH_LE)
        val bleGranted = Perms.granted(app, Manifest.permission.BLUETOOTH_SCAN) && Perms.granted(app, Manifest.permission.BLUETOOTH_CONNECT)
        val rows = listOf(
            perm("Position (GPS)", pm.hasSystemFeature(PackageManager.FEATURE_LOCATION), listOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION), true,
                "Autorisez la localisation dans les paramètres du téléphone, puis activez le GPS."),
            perm("Appareil photo", pm.hasSystemFeature(PackageManager.FEATURE_CAMERA_ANY), listOf(Manifest.permission.CAMERA), false,
                "Autorisez la caméra dans les paramètres de l’application."),
            perm("Microphone", pm.hasSystemFeature(PackageManager.FEATURE_MICROPHONE), listOf(Manifest.permission.RECORD_AUDIO), false,
                "Autorisez le microphone dans les paramètres de l’application."),
            if (cryptoOk) row("Chiffrement du mot de passe", "ok", "Disponible", "PBKDF2-SHA256, sel aléatoire, 600 000 itérations.")
            else row("Chiffrement du mot de passe", "danger", "Indisponible", "Le chiffrement PBKDF2 n’est pas disponible sur cet appareil."),
            if (st.online) row("Connexion réseau", "ok", "En ligne") else row("Connexion réseau", "warn", "Hors ligne", "Les observations restent enregistrées sur l’appareil."),
            when {
                !st.serviceEnabled -> row("Serveur de l’institution", "", "Non configuré", "Mode autonome : l’IA est indisponible.")
                st.serviceReachable == true && st.serviceAi == false -> row("Serveur de l’institution", "warn", "IA non configurée", "Le serveur répond, mais aucune clé d’IA n’y est installée : les analyses sont indisponibles.")
                st.serviceReachable == true -> row("Serveur de l’institution", "ok", "Connecté")
                else -> row("Serveur de l’institution", "warn", "Injoignable", "Vérifiez la connexion, puis réessayez.")
            },
            row("Stockage protégé", "ok", "Protégé", "Stockage interne de l’application, exclu des sauvegardes cloud."),
            if (!bleOk) row("Sonde Bluetooth", "warn", "Indisponible", "La saisie manuelle des mesures reste possible.")
            else if (!bleGranted) row("Sonde Bluetooth", "info", "À autoriser", "Autorisez « Appareils à proximité » pour connecter une sonde.")
            else row("Sonde Bluetooth", "ok", "Disponible"),
            feature("Lecture vocale", tts.available, "Les résumés restent lisibles à l’écran."),
            feature("Dictée vocale", recognizer || st.serviceEnabled, "Saisissez les questions au clavier."),
            row("Scanner et générateur de QR Code", "ok", "Disponible"),
            row("Archives ZIP (Darwin Core)", "ok", "Disponible")
        )
        _diag.value = rows
        val problems = rows.filter { it.level == "danger" }.map { it.label }
        toast(
            if (problems.isNotEmpty()) problems.size.toString() + " point(s) à corriger : " + problems.joinToString(", ") + "."
            else "Diagnostic terminé : aucune autorisation bloquante.", true, 7000L
        )
    }
}

fun AppViewModel.testPosition() {
    viewModelScope.launch {
        try {
            location.current()
            toast("Position opérationnelle.")
        } catch (e: PositionException) {
            toast(positionErrorMessage(e), true)
        }
        runDiagnostic()
    }
}

fun AppViewModel.testCamera() {
    val app = getApplication<Application>()
    val ok = try { app.getSystemService(CameraManager::class.java)?.cameraIdList?.isNotEmpty() == true } catch (e: Exception) { false }
    if (ok && Perms.granted(app, Manifest.permission.CAMERA)) toast("Appareil photo opérationnel.")
    else toast("Appareil photo indisponible ou autorisation refusée. Autorisez-le dans les paramètres du téléphone.", true)
    runDiagnostic()
}

fun AppViewModel.testMic() {
    val app = getApplication<Application>()
    viewModelScope.launch {
        if (!Perms.granted(app, Manifest.permission.RECORD_AUDIO)) {
            toast("Microphone indisponible ou autorisation refusée. Autorisez-le dans les paramètres du téléphone.", true)
        } else if (recorder.start()) {
            delay(500)
            recorder.stop()
            toast("Microphone opérationnel.")
        } else {
            toast("Microphone indisponible ou autorisation refusée. Autorisez-le dans les paramètres du téléphone.", true)
        }
        runDiagnostic()
    }
}

// ------------------------------------------------------------------ Effacement des données locales

fun AppViewModel.deleteAllData() {
    val email = state.value.userEmail ?: return
    viewModelScope.launch {
        try {
            dao.all(email).forEach { photos.deleteAll(it.photos) }
            dao.deleteAll(email)
            prefs.envCache = null
            _state.update { it.copy(env = null) }
            toast("Toutes vos données locales ont été effacées.", true)
            refreshStorageInfo()
        } catch (e: Exception) {
            toast("Effacement impossible.", true)
        }
    }
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/vm/VmIo.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/vm"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/vm/VmObservation.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.vm

import android.app.Application
import android.bluetooth.BluetoothDevice
import android.net.Uri
import androidx.lifecycle.viewModelScope
import cf.oubangui.smartpro.core.fix
import cf.oubangui.smartpro.core.fold
import cf.oubangui.smartpro.core.isNum
import cf.oubangui.smartpro.core.nowIso
import cf.oubangui.smartpro.core.parseInput
import cf.oubangui.smartpro.core.uid
import cf.oubangui.smartpro.core.uuid
import cf.oubangui.smartpro.data.PhotoLimits
import cf.oubangui.smartpro.data.PhotoResult
import cf.oubangui.smartpro.data.Report
import cf.oubangui.smartpro.data.Taxonomy
import cf.oubangui.smartpro.data.withMeasure
import cf.oubangui.smartpro.device.BleException
import cf.oubangui.smartpro.device.BleProbe
import cf.oubangui.smartpro.device.BleTarget
import cf.oubangui.smartpro.device.BleUuids
import cf.oubangui.smartpro.device.PositionException
import cf.oubangui.smartpro.domain.MEASURES
import cf.oubangui.smartpro.domain.assessWater
import cf.oubangui.smartpro.domain.qcFlag
import cf.oubangui.smartpro.domain.sitePressure
import cf.oubangui.smartpro.net.EnvironmentService
import cf.oubangui.smartpro.net.TaxonInfo
import cf.oubangui.smartpro.net.httpStatus
import cf.oubangui.smartpro.net.serviceErrorMessage
import cf.oubangui.smartpro.net.HttpException
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import org.json.JSONObject
import java.util.Locale
import kotlin.math.roundToInt

private val MARINE_HABITATS = setOf("Littoral marin", "Pleine mer")

fun AppViewModel.updateObs(f: (ObsState) -> ObsState) {
    _obs.update(f)
}

fun AppViewModel.setObsValue(key: String, value: String) {
    _obs.update { it.copy(values = it.values + (key to value)) }
}

/** Température de mer proposée pour un habitat explicitement marin. */
fun seaEstimate(o: ObsState): Double? =
    if (MARINE_HABITATS.contains(o.habitat) && o.env != null && isNum(o.env.seaTemp)) o.env.seaTemp else null

fun obsMeasureValues(o: ObsState): Map<String, Double?> = MEASURES.associate { it.key to parseInput(o.values[it.key]) }

fun AppViewModel.resetObservation() {
    obsGen++
    _obs.value = ObsState()
}

// ------------------------------------------------------------------ Position et conditions du site

fun AppViewModel.obsLocate() {
    val gen = obsGen
    viewModelScope.launch {
        _obs.update { it.copy(gpsBusy = true, gpsLevel = "warn") }
        try {
            val c = location.current()
            if (gen != obsGen) return@launch
            val acc = c.accuracy
            val label = fix(c.lat, 5) + ", " + fix(c.lon, 5) + (if (acc != null && acc >= 1) " (± " + acc.roundToInt() + " m)" else "")
            _obs.update { it.copy(coords = c, gpsText = label, gpsLevel = "ok") }
            try {
                val env = EnvironmentService.fetch(c.lat, c.lon, "Position " + fix(c.lat, 3) + ", " + fix(c.lon, 3))
                if (gen != obsGen) return@launch
                prefs.envCache = env
                _state.update { it.copy(env = env) }
                _obs.update { it.copy(env = env, gpsText = "$label · conditions relevées") }
            } catch (e: Exception) {
                if (gen == obsGen) _obs.update { it.copy(gpsText = "$label · conditions indisponibles") }
            }
        } catch (e: PositionException) {
            val message = positionErrorMessage(e)
            _obs.update { it.copy(gpsText = message, gpsLevel = "danger") }
            toast(message, true)
        } finally {
            _obs.update { it.copy(gpsBusy = false) }
        }
    }
}

fun AppViewModel.obsCheckName() {
    val name = _obs.value.name.trim()
    if (name.length < 3) {
        toast("Saisissez d’abord un nom scientifique.", true)
        return
    }
    viewModelScope.launch {
        _obs.update { it.copy(taxonLoading = true, taxon = null, taxonNotFound = null, taxonUnreachable = false) }
        try {
            val t = registry.lookupTaxon(name)
            if (_obs.value.name.trim() != name) return@launch
            _obs.update { it.copy(taxon = if (t.found) t else null, taxonNotFound = if (t.found) null else t.query) }
        } catch (e: Exception) {
            _obs.update { it.copy(taxonUnreachable = true) }
        } finally {
            _obs.update { it.copy(taxonLoading = false) }
        }
    }
}

// ------------------------------------------------------------------ Photographies (3 au maximum)

/** target : 0 = observation, 1 = identification par photo. */
fun AppViewModel.addPhotos(target: Int, uris: List<Uri>, fromCamera: Boolean) {
    viewModelScope.launch {
        for (uri in uris) {
            val current = if (target == 0) _obs.value.photos else _pai.value.photos
            if (current.size >= PhotoLimits.MAX_PHOTOS) {
                toast("Seules ${PhotoLimits.MAX_PHOTOS} photographies sont conservées.")
                break
            }
            when (val r = photos.importUri(uri, enforceSize = !fromCamera)) {
                is PhotoResult.Ok -> if (target == 0) _obs.update { it.copy(photos = it.photos + r.name) } else _pai.update { it.copy(photos = it.photos + r.name) }
                is PhotoResult.Rejected -> toast(r.reason, true)
            }
        }
        val n = if (target == 0) _obs.value.photos.size else _pai.value.photos.size
        if (target == 1 && n > 0) toast("$n photographie(s) prête(s).")
    }
}

fun AppViewModel.removePhoto(target: Int, index: Int) {
    val list = if (target == 0) _obs.value.photos else _pai.value.photos
    val name = list.getOrNull(index) ?: return
    photos.delete(name)
    if (target == 0) _obs.update { it.copy(photos = it.photos.filterIndexed { i, _ -> i != index }) }
    else _pai.update { it.copy(photos = it.photos.filterIndexed { i, _ -> i != index }) }
    toast("Photographie retirée.")
}

// ------------------------------------------------------------------ Taxon et identification

internal fun applyTaxon(r: Report, t: TaxonInfo): Report = r.copy(
    scientificName = t.name, authorship = t.authorship, taxonRank = t.rank,
    kingdom = t.classification["kingdom"] ?: "", aphiaID = t.aphiaID, gbifKey = t.gbifKey, iucn = t.iucn ?: "",
    taxonomy = Taxonomy(t.classification["family"] ?: "", t.classification["genus"] ?: "", t.name.split(" ").getOrNull(1) ?: "")
)

private fun JSONObject.text(key: String): String = if (has(key) && !isNull(key)) optString(key, "") else ""

/** Identification par l'image via le serveur de l'institution ; la proposition reste « à vérifier ». */
internal suspend fun AppViewModel.identifyRecord(record: Report): Pair<String, Report> {
    if (quotaLeft() <= 0) throw HttpException(429, "Quota quotidien d’analyses atteint. Il sera rétabli demain.")
    val field = JSONObject()
    field.put("temperature", record.temperature ?: JSONObject.NULL)
    field.put("salinity", record.salinity ?: JSONObject.NULL)
    field.put("ph", record.ph ?: JSONObject.NULL)
    field.put("depth", record.depth ?: JSONObject.NULL)
    field.put("habitat", record.habitat)
    field.put("locality", record.locality)
    field.put("lat", record.lat ?: JSONObject.NULL)
    field.put("lon", record.lon ?: JSONObject.NULL)
    val res = api.identify(photos.toDataUrls(record.photos), field)
    applyServerQuota(res)
    var r = record.copy(identifyQueued = false)
    if (!res.optBoolean("isAquatic", false)) {
        r = r.copy(synced = false)
        dao.put(r)
        return "Observation enregistrée. L’image n’a pas été reconnue comme un sujet aquatique." to r
    }
    val t = res.optJSONObject("taxonomy") ?: JSONObject()
    fun known(v: String) = v.isNotBlank() && v != "Indéterminé"
    val genus = t.text("genus")
    val species = t.text("species")
    val family = t.text("family")
    val proposed = if (known(genus)) genus + (if (known(species)) " $species" else "") else ""
    r = r.copy(scientificReport = res.text("scientificReport").take(5000), audioSummary = res.text("audioSummary").take(500))
    if (r.scientificName.isNotBlank()) {
        r = r.copy(suggestion = proposed)
    } else {
        val conf = res.optDouble("confidenceIndexPercentage")
        r = r.copy(confidence = if (conf.isNaN()) null else conf, commonName = r.commonName.ifBlank { res.text("commonName") })
        if (proposed.isNotEmpty()) {
            r = r.copy(
                scientificName = proposed,
                taxonomy = Taxonomy(if (known(family)) family else "", genus, if (known(species)) species else ""),
                identificationStatus = "proposed", identificationMethod = "analyse d’image assistée", identifiedBy = "analyse assistée"
            )
            try {
                val check = registry.lookupTaxon(proposed)
                if (check.found) r = applyTaxon(r, check)
            } catch (e: Exception) {
                // Registres injoignables : la proposition reste telle quelle.
            }
        }
        r = r.copy(species = r.commonName.ifBlank { proposed })
    }
    r = r.copy(synced = false)
    dao.put(r)
    val message = if (proposed.isNotEmpty()) "Proposition : $proposed. À vérifier par un chercheur." else "Analyse reçue, sans identification certaine."
    return message to r
}

/** Photographies enregistrées hors ligne : analysées automatiquement dès que le serveur répond. */
fun AppViewModel.processIdentifyQueue(quiet: Boolean) {
    val st = state.value
    val owner = st.userEmail ?: return
    if (!st.serviceEnabled || !st.online || prefs.token.isEmpty() || queueJob?.isActive == true) return
    queueJob = viewModelScope.launch {
        val queued = dao.all(owner).filter { it.identifyQueued && it.photos.isNotEmpty() }
        var done = 0
        for (r in queued) {
            if (quotaLeft() <= 0) break
            try {
                identifyRecord(r)
                done++
            } catch (e: Exception) {
                val s = e.httpStatus
                if (s == 429 || s == 401 || s == 0) break
                dao.put(r.copy(identifyQueued = false))
            }
        }
        if (done > 0 || !quiet) toast("$done observation(s) en attente ont été analysées. Vérifiez les propositions.", durationMs = 6000)
    }
}

// ------------------------------------------------------------------ Enregistrement d'une observation

fun AppViewModel.saveObservation(identify: Boolean) {
    val o = _obs.value
    if (o.saving) return
    val email = state.value.userEmail ?: return
    val values = obsMeasureValues(o)
    fun err(m: String) { _obs.update { it.copy(error = m) } }
    _obs.update { it.copy(error = "") }
    val count: Int? = if (o.count.isBlank()) null else o.count.trim().toIntOrNull() ?: -1
    if (MEASURES.any { qcFlag(it, values[it.key]) == 4 }) { err("Corrigez les valeurs impossibles signalées dans la qualité de l’eau."); return }
    if (count != null && count < 1) { err("Le nombre d’individus doit être un entier positif."); return }
    val altitude = parseInput(o.altitude)
    if (altitude != null && (altitude < -500 || altitude > 9000)) { err("L’altitude doit se situer entre −500 et 9 000 mètres."); return }
    val name = o.name.trim().replace(Regex("\\s+"), " ")
    val hasContent = name.isNotEmpty() || o.vernacular.isNotBlank() || o.notes.isNotBlank() || o.photos.isNotEmpty() || values.values.any { isNum(it) }
    if (!hasContent) { err("Ajoutez au moins une photo, un nom, une mesure ou une note."); return }
    if (identify && o.photos.isEmpty()) { err("Ajoutez au moins une photo pour l’identification par l’image."); return }

    var temperature = values["temperature"]
    var temperatureSource: String? = if (isNum(temperature)) "mesure sur place" else null
    val estimate = seaEstimate(o)
    if (!isNum(temperature) && estimate != null) {
        temperature = estimate
        temperatureSource = "estimation Open-Meteo Marine"
    }
    val envData = o.env
    val snapshot = envData?.snapshot()
    val author = state.value.profile.name.ifBlank { email }
    val all = values + ("temperature" to temperature)
    val saturation = assessWater(all, sitePressure(snapshot, altitude, o.coords?.altitude)).saturation
    var record = Report(
        id = uid(), occurrenceID = uuid(), date = nowIso(), type = "analyse", owner = email,
        lat = o.coords?.lat, lon = o.coords?.lon, gpsAccuracy = o.coords?.accuracy,
        altitude = altitude, locality = o.locality.trim(), habitat = o.habitat,
        commonName = o.vernacular.trim(), individualCount = count, notes = o.notes.trim(),
        photos = o.photos, env = snapshot,
        oxygenSat = saturation, temperatureSource = temperatureSource,
        scientificName = name,
        identificationStatus = if (name.isNotEmpty()) "proposed" else "pending",
        identifiedBy = if (name.isNotEmpty()) author else "",
        identificationMethod = if (name.isNotEmpty()) "identification visuelle sur le terrain" else ""
    )
    for (m in MEASURES) record = record.withMeasure(m.key, all[m.key])
    val taxon = o.taxon
    record = if (taxon != null && fold(taxon.query) == fold(name)) applyTaxon(record, taxon)
    else if (name.isNotEmpty()) record.copy(taxonomy = Taxonomy("", name.split(" ")[0], name.split(" ").getOrNull(1) ?: ""))
    else record
    record = record.copy(species = record.commonName.ifBlank { record.scientificName })

    _obs.update { it.copy(saving = true) }
    val gen = obsGen
    viewModelScope.launch {
        try {
            dao.put(record)
        } catch (e: Exception) {
            _obs.update { it.copy(saving = false, error = "Enregistrement impossible : espace de stockage insuffisant ou indisponible.") }
            return@launch
        }
        var outcome = "Observation enregistrée sur l’appareil."
        if (identify) {
            _obs.update { it.copy(phase = 1) }
            try {
                val (message, updated) = identifyRecord(record)
                outcome = message
                record = updated
            } catch (e: Exception) {
                outcome = "Observation enregistrée. Identification non réalisée : " + serviceErrorMessage(e)
            }
        }
        toast(outcome)
        if (gen == obsGen) _obs.update { it.copy(phase = 2, saving = false, outcome = outcome, resultId = record.id) }
    }
}

// ------------------------------------------------------------------ Sonde Bluetooth (BLE)

private fun AppViewModel.bleTargets(): List<BleTarget> {
    val cfg = state.value.config
    val list = mutableListOf(BleTarget(BleUuids.HEALTH_THERMOMETER, BleUuids.TEMPERATURE_MEASUREMENT, "temperature"))
    val service = BleUuids.parse(cfg.bleServiceUuid)
    if (service != null) {
        BleUuids.parse(cfg.blePhUuid)?.let { list += BleTarget(service, it, "ph") }
        BleUuids.parse(cfg.bleSalinityUuid)?.let { list += BleTarget(service, it, "salinity") }
    }
    return list
}

private fun AppViewModel.bleProbe(): BleProbe {
    ble?.let { return it }
    val probe = BleProbe(
        getApplication<Application>(),
        onReading = { kind, v ->
            val text = when (kind) {
                "temperature" -> String.format(Locale.US, "%.1f", v)
                else -> String.format(Locale.US, "%.2f", v)
            }
            _obs.update { it.copy(values = it.values + (kind to text), bleText = "Sonde BLE connectée : mesures injectées automatiquement.") }
        },
        onState = { text -> _obs.update { it.copy(bleText = text) } }
    )
    ble = probe
    return probe
}

fun AppViewModel.bleScan() {
    viewModelScope.launch {
        _ble.value = BleScanState(visible = true, scanning = true)
        try {
            val services = bleTargets().map { it.service }.distinct()
            val found = bleProbe().scan(services)
            _ble.update { it.copy(scanning = false, devices = found, message = if (found.isEmpty()) "Aucune sonde détectée à proximité. Allumez-la puis relancez la recherche." else "") }
        } catch (e: BleException) {
            _ble.update { it.copy(scanning = false, message = e.message ?: "Bluetooth indisponible.") }
        } catch (e: SecurityException) {
            _ble.update { it.copy(scanning = false, message = "Autorisation Bluetooth refusée. Autorisez « Appareils à proximité » dans les paramètres du téléphone.") }
        } catch (e: Exception) {
            _ble.update { it.copy(scanning = false, message = "Connexion impossible : " + (e.message ?: "erreur inconnue")) }
        }
    }
}

fun AppViewModel.bleConnect(device: BluetoothDevice) {
    try {
        bleProbe().connect(device, bleTargets())
        _ble.value = BleScanState()
    } catch (e: SecurityException) {
        _ble.update { it.copy(message = "Autorisation Bluetooth refusée.") }
    } catch (e: Exception) {
        _obs.update { it.copy(bleText = "Connexion impossible : " + (e.message ?: "erreur inconnue")) }
        toast("Connexion à la sonde BLE impossible. La saisie manuelle reste disponible.", true)
    }
}

fun AppViewModel.bleDismiss() {
    _ble.value = BleScanState()
}

fun AppViewModel.bleDisconnect() {
    ble?.disconnect()
    _obs.update { it.copy(bleText = "Sonde BLE déconnectée.") }
}

// ------------------------------------------------------------------ Identification par photo (écran dédié)

fun AppViewModel.resetPhotoAi() {
    paiGen++
    _pai.value = PaiState()
}

fun AppViewModel.paiReset() {
    resetPhotoAi()
}

fun AppViewModel.paiUpdate(f: (PaiState) -> PaiState) {
    _pai.update(f)
}

fun AppViewModel.paiRun() {
    val p = _pai.value
    if (p.phase == 1) return
    val email = state.value.userEmail ?: return
    if (p.photos.isEmpty()) {
        _pai.update { it.copy(error = "Ajoutez au moins une photographie.") }
        return
    }
    val gen = paiGen
    _pai.update { it.copy(phase = 1, error = "", loadingLabel = "Préparation de l’observation…") }
    viewModelScope.launch {
        var coords: cf.oubangui.smartpro.device.Position? = null
        var envSnap: cf.oubangui.smartpro.data.EnvSnapshot? = null
        if (p.useGps) {
            try { coords = location.current() } catch (e: PositionException) { toast(positionErrorMessage(e), true) }
            val c = coords
            if (c != null) {
                try {
                    val env = EnvironmentService.fetch(c.lat, c.lon, "Position " + fix(c.lat, 3) + ", " + fix(c.lon, 3))
                    prefs.envCache = env
                    _state.update { it.copy(env = env) }
                    envSnap = env.snapshot()
                } catch (e: Exception) {
                    // Conditions indisponibles : l'observation reste valable.
                }
            }
        }
        var record = Report(
            id = uid(), occurrenceID = uuid(), date = nowIso(), type = "analyse", owner = email,
            lat = coords?.lat, lon = coords?.lon, gpsAccuracy = coords?.accuracy,
            locality = p.locality.trim(), photos = p.photos, env = envSnap
        )
        try {
            dao.put(record)
        } catch (e: Exception) {
            _pai.update { it.copy(phase = 0, error = "Enregistrement impossible : espace de stockage insuffisant ou indisponible.") }
            return@launch
        }
        val st = state.value
        val message: String
        if (st.serviceEnabled && st.online) {
            _pai.update { it.copy(loadingLabel = "Analyse des photographies en cours…") }
            message = try {
                val (m, updated) = identifyRecord(record)
                record = updated
                m
            } catch (e: Exception) {
                val s = e.httpStatus
                val retry = s == 0 || s >= 500 || s == 429 || s == 401
                record = record.copy(identifyQueued = retry)
                dao.put(record)
                "Observation enregistrée. " + serviceErrorMessage(e) + (if (retry) " L’analyse sera relancée automatiquement." else "")
            }
        } else {
            record = record.copy(identifyQueued = true)
            dao.put(record)
            message = "Photographie enregistrée sur l’appareil. L’analyse sera lancée dès que le serveur sera joignable."
        }
        toast(record.audioSummary.ifBlank { message }, true, 7000L)
        if (gen == paiGen) _pai.update { it.copy(phase = 2, message = message, resultId = record.id) }
    }
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/vm/VmObservation.kt"

mkdir -p "$ROOT/app/src/main/java/cf/oubangui/smartpro/vm"
cat > "$ROOT/app/src/main/java/cf/oubangui/smartpro/vm/VmReports.kt" <<'__OUBANGUI_EOF_7F3A__'
package cf.oubangui.smartpro.vm

import androidx.lifecycle.viewModelScope
import cf.oubangui.smartpro.core.fmt
import cf.oubangui.smartpro.core.haversineKm
import cf.oubangui.smartpro.core.isNum
import cf.oubangui.smartpro.core.nowIso
import cf.oubangui.smartpro.core.uid
import cf.oubangui.smartpro.core.uuid
import cf.oubangui.smartpro.data.ChatMsg
import cf.oubangui.smartpro.data.FeedbackMsg
import cf.oubangui.smartpro.data.Report
import cf.oubangui.smartpro.data.Taxonomy
import cf.oubangui.smartpro.data.isUrgence
import cf.oubangui.smartpro.data.measure
import cf.oubangui.smartpro.data.taxonName
import cf.oubangui.smartpro.data.title
import cf.oubangui.smartpro.device.PositionException
import cf.oubangui.smartpro.domain.MEASURES
import cf.oubangui.smartpro.domain.OXYGEN_SAT_SPEC
import cf.oubangui.smartpro.net.Endpoints
import cf.oubangui.smartpro.net.TaxonInfo
import cf.oubangui.smartpro.net.serviceErrorMessage
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import org.json.JSONArray
import org.json.JSONObject
import java.util.Base64

fun AppViewModel.setFilter(f: String) = _state.update { it.copy(filter = f) }

fun AppViewModel.setQuery(q: String) = _state.update { it.copy(query = q) }

fun AppViewModel.setVerifiedOnly(v: Boolean) = _state.update { it.copy(verifiedOnly = v) }

// ------------------------------------------------------------------ Fiche d'un relevé

private suspend fun AppViewModel.reportById(id: String): Report? {
    val email = state.value.userEmail ?: return null
    return dao.get(id, email)
}

fun AppViewModel.saveReportName(id: String, nameRaw: String, onDone: () -> Unit) {
    viewModelScope.launch {
        try {
            val email = state.value.userEmail ?: return@launch
            val r = reportById(id) ?: return@launch
            val name = nameRaw.trim().replace(Regex("\\s+"), " ")
            var found: TaxonInfo? = null
            if (name.length >= 3) {
                try {
                    val t = registry.lookupTaxon(name)
                    if (t.found) found = t
                } catch (e: Exception) {
                    // Hors ligne : le nom est conservé tel que saisi.
                }
            }
            var u = r.copy(
                scientificName = name, authorship = "", aphiaID = null, gbifKey = null, iucn = "", taxonRank = "", kingdom = "",
                confidence = null,
                taxonomy = if (name.isNotEmpty()) Taxonomy("", name.split(" ")[0], name.split(" ").getOrNull(1) ?: "") else null,
                identificationStatus = if (name.isNotEmpty()) "proposed" else "pending",
                identifiedBy = if (name.isNotEmpty()) state.value.profile.name.ifBlank { email } else "",
                identificationMethod = if (name.isNotEmpty()) "saisie par le chercheur" else "",
                synced = false
            )
            val f = found
            if (f != null) u = applyTaxon(u, f)
            u = u.copy(species = u.commonName.ifBlank { u.scientificName })
            dao.put(u)
            toast(if (name.isEmpty()) "Nom effacé." else if (f != null) "Nom contrôlé dans les registres et enregistré." else "Nom enregistré, non confirmé par les registres.")
        } finally {
            onDone()
        }
    }
}

fun AppViewModel.verifyReport(id: String) {
    viewModelScope.launch {
        val email = state.value.userEmail ?: return@launch
        val r = reportById(id) ?: return@launch
        dao.put(r.copy(identificationStatus = "verified", identifiedBy = state.value.profile.name.ifBlank { email }, synced = false))
        toast("Identification validée.")
    }
}

fun AppViewModel.identifyDetail(id: String, onDone: () -> Unit) {
    viewModelScope.launch {
        try {
            val r = reportById(id) ?: return@launch
            val (message, _) = identifyRecord(r)
            toast(message)
        } catch (e: Exception) {
            toast(serviceErrorMessage(e), true)
        } finally {
            onDone()
        }
    }
}

fun AppViewModel.deleteReport(id: String) {
    viewModelScope.launch {
        val r = reportById(id)
        if (r != null) {
            photos.deleteAll(r.photos)
            dao.delete(id)
        }
        closeSheet()
        toast("Relevé supprimé.")
    }
}

// ------------------------------------------------------------------ Registre des espèces et littérature

fun AppViewModel.searchSpecies(query: String) {
    val q = query.trim()
    _species.value = SpeciesState(query = query)
    if (q.length < 3) {
        _species.value = SpeciesState(query, 3, null, "Saisissez au moins trois lettres d’un nom scientifique.")
        return
    }
    _species.value = SpeciesState(query, 1)
    viewModelScope.launch {
        try {
            _species.value = SpeciesState(query, 2, registry.lookupTaxon(q))
        } catch (e: Exception) {
            _species.value = SpeciesState(query, 3, null, "Registres injoignables. Vérifiez la connexion.")
        }
    }
}

fun AppViewModel.searchLiterature(query: String) {
    val q = query.trim()
    if (q.length < 3) {
        _biblio.value = BiblioState(query, 3, emptyList(), "Précisez le sujet recherché.")
        return
    }
    _biblio.value = BiblioState(query, 1)
    viewModelScope.launch {
        try {
            val items = registry.searchLiterature(q)
            _biblio.value = if (items.isEmpty()) BiblioState(query, 3, emptyList(), "Aucune publication trouvée.") else BiblioState(query, 2, items)
        } catch (e: Exception) {
            _biblio.value = BiblioState(query, 3, emptyList(), "Base bibliographique injoignable. Vérifiez la connexion.")
        }
    }
}

// ------------------------------------------------------------------ Assistant scientifique

fun AppViewModel.setChatInput(text: String) = _chat.update { it.copy(input = text) }

fun AppViewModel.setChatContext(on: Boolean) = _chat.update { it.copy(includeContext = on) }

fun AppViewModel.clearChat() {
    val email = state.value.userEmail ?: return
    prefs.chatHistory = prefs.chatHistory.filter { it.owner != email }
    _chat.update { it.copy(messages = emptyList(), error = "") }
    toast("Conversation effacée.")
}

fun AppViewModel.appendDictation(text: String) {
    val clean = text.trim()
    if (clean.isEmpty()) return
    _chat.update { it.copy(input = (it.input + " " + clean).trim()) }
    toast("Texte reconnu : $clean. Vérifiez puis envoyez.", true, 8000L)
}

/** Dictée enregistrée (Ogg/Opus) transcrite par le serveur ; la reconnaissance du système reste prioritaire. */
fun AppViewModel.toggleRecorder() {
    if (recorder.recording) {
        val bytes = recorder.stop()
        _chat.update { it.copy(recording = false) }
        if (bytes == null || bytes.isEmpty()) {
            toast("Aucun enregistrement exploitable.", true)
            return
        }
        toast("Transcription en cours…")
        viewModelScope.launch {
            try {
                val text = api.transcribe("audio/ogg", Base64.getEncoder().encodeToString(bytes))
                applyServerQuota(null)
                appendDictation(text.ifBlank { "" })
                if (text.isBlank()) toast("Texte reconnu : aucun. Saisissez votre question.", true)
            } catch (e: Exception) {
                toast(serviceErrorMessage(e), true)
            }
        }
    } else {
        if (!state.value.serviceEnabled) {
            toast("La dictée n’est pas disponible ici : saisissez votre question au clavier.", true)
            return
        }
        if (recorder.start()) {
            _chat.update { it.copy(recording = true) }
            toast("Enregistrement en cours. Appuyez de nouveau pour arrêter.")
        } else {
            toast("Micro indisponible ou refusé. Autorisez le microphone dans les paramètres du téléphone, ou saisissez votre question.", true)
        }
    }
}

private fun fieldSummary(r: Report): JSONObject {
    val o = JSONObject()
    o.put("date", r.date.take(10))
    o.put("taxon", r.taxonName().ifEmpty { r.commonName }.ifEmpty { null } ?: JSONObject.NULL)
    o.put("habitat", r.habitat.ifEmpty { null } ?: JSONObject.NULL)
    MEASURES.forEach { m -> val v = r.measure(m.key); if (isNum(v)) o.put(m.key, v) }
    if (isNum(r.oxygenSat)) o.put("oxygenSat", r.oxygenSat)
    return o
}

fun AppViewModel.askAssistant() {
    val c = _chat.value
    if (c.busy) return
    val question = c.input.trim()
    val email = state.value.userEmail ?: return
    if (question.isEmpty()) { toast("Saisissez ou dictez une question.", true); return }
    if (!state.value.serviceEnabled) { toast("Aucun serveur n’est connecté : l’assistant est indisponible.", true); return }
    if (quotaLeft() <= 0) {
        val m = "Quota quotidien atteint. Il sera rétabli demain."
        _chat.update { it.copy(error = m) }
        toast(m, true)
        return
    }
    val history = c.messages
    val list = history + ChatMsg(email, "user", question, System.currentTimeMillis())
    saveChat(list)
    _chat.update { it.copy(messages = list, input = "", error = "", busy = true) }
    viewModelScope.launch {
        try {
            val hist = JSONArray()
            history.takeLast(6).forEach { hist.put(JSONObject().put("role", if (it.role == "user") "user" else "model").put("text", it.text.take(1500))) }
            var ctx: JSONArray? = null
            if (_chat.value.includeContext) {
                ctx = JSONArray()
                dao.all(email).filter { !it.isUrgence }.take(10).forEach { ctx.put(fieldSummary(it)) }
            }
            val res = api.ask(question, hist, ctx)
            applyServerQuota(res)
            val answer = res.optString("answer", "").take(6000).ifBlank { "Aucune réponse n’a été reçue." }
            val done = list + ChatMsg(email, "bot", answer, System.currentTimeMillis())
            saveChat(done)
            _chat.update { it.copy(messages = done) }
            val flat = answer.replace(Regex("\\s+"), " ")
            val first = Regex("^.{1,140}?[.!?](\\s|$)").find(flat)?.value?.trim() ?: flat.take(140)
            toast("Réponse de l’assistant reçue. $first")
        } catch (e: Exception) {
            val m = serviceErrorMessage(e)
            _chat.update { it.copy(error = m) }
            toast(m, true)
        } finally {
            _chat.update { it.copy(busy = false) }
        }
    }
}

// ------------------------------------------------------------------ Radar local (5 km)

fun AppViewModel.scanRadar() {
    val email = state.value.userEmail ?: return
    _radar.value = RadarState(busy = true)
    viewModelScope.launch {
        try {
            val c = location.current()
            val near = dao.all(email).filter { it.lat != null && it.lon != null }
                .map { it to haversineKm(c.lat, c.lon, it.lat!!, it.lon!!) }
                .filter { it.second <= Endpoints.RADAR_RADIUS_KM }
                .sortedBy { it.second }
            var community = emptyList<CommunityItem>()
            val st = state.value
            if (st.serviceEnabled && prefs.token.isNotEmpty() && st.online) {
                try {
                    val arr = api.nearby(c.lat, c.lon, Endpoints.RADAR_RADIUS_KM)
                    community = (0 until arr.length()).mapNotNull { i ->
                        val o = arr.optJSONObject(i) ?: return@mapNotNull null
                        CommunityItem(o.optString("taxon", "").ifBlank { "Observation sans nom" }, o.optDouble("distanceKm", 0.0), o.optString("date", ""))
                    }
                } catch (e: Exception) {
                    // Serveur injoignable : relevés locaux seuls.
                }
            }
            _radar.value = RadarState(busy = false, done = true, own = near, community = community.take(30))
            val names = (near.map { it.first.taxonName().ifEmpty { it.first.commonName } } + community.map { it.taxon }).filter { it.isNotEmpty() }.distinct().take(4)
            toast(
                near.size.toString() + " relevé(s) personnel(s) et " + community.size + " observation(s) d’autres chercheurs à proximité." +
                    (if (names.isNotEmpty()) " Espèces signalées : " + names.joinToString(", ") + "." else ""), true, 7000L
            )
        } catch (e: PositionException) {
            val m = positionErrorMessage(e)
            _radar.value = RadarState(busy = false, done = true, message = m)
            toast(m, true)
        }
    }
}

// ------------------------------------------------------------------ Comparateur de relevés

fun AppViewModel.prepareComparator() {
    val list = state.value.reports
    _compare.value = CompareState(aId = list.getOrNull(0)?.id ?: "", bId = list.getOrNull(1)?.id ?: list.getOrNull(0)?.id ?: "")
}

fun AppViewModel.setCompareSelection(aId: String, bId: String) {
    _compare.update { it.copy(aId = aId, bId = bId, result = null, aiText = "", message = "") }
}

fun AppViewModel.runComparison() {
    val c = _compare.value
    val list = state.value.reports
    val a = list.firstOrNull { it.id == c.aId }
    val b = list.firstOrNull { it.id == c.bId }
    if (a == null || b == null || a.id == b.id) {
        _compare.update { it.copy(result = null, message = "Choisissez deux relevés différents.") }
        return
    }
    val rows = (MEASURES + OXYGEN_SAT_SPEC).filter { isNum(a.measure(it.key)) || isNum(b.measure(it.key)) }.map { m ->
        val va = a.measure(m.key)
        val vb = b.measure(m.key)
        val label = (if (m.key == "oxygenSat") "Saturation O₂" else m.label) + (if (m.unit.isNotEmpty()) " (" + m.unit + ")" else "")
        val delta = if (isNum(va) && isNum(vb)) (if (vb!! > va!!) "+" else "") + fmt(vb - va, 2) else "—"
        CompareRow(label, fmt(va, 2), fmt(vb, 2), delta)
    }
    val distance = if (a.lat != null && a.lon != null && b.lat != null && b.lon != null) fmt(haversineKm(a.lat, a.lon, b.lat, b.lon), 2) + " km" else "—"
    _compare.update { it.copy(result = CompareResult(a, b, rows, distance), message = "", aiText = "") }
}

fun AppViewModel.compareAi() {
    val r = _compare.value.result ?: return
    if (quotaLeft() <= 0) { toast("Quota quotidien atteint. Il sera rétabli demain.", true); return }
    _compare.update { it.copy(aiBusy = true) }
    viewModelScope.launch {
        try {
            val res = api.compare(fieldSummary(r.a), fieldSummary(r.b))
            applyServerQuota(res)
            val text = res.optString("analysis", "").take(4000)
            _compare.update { it.copy(aiText = text) }
            toast(text.take(300), durationMs = 6000L)
        } catch (e: Exception) {
            toast(serviceErrorMessage(e), true)
        } finally {
            _compare.update { it.copy(aiBusy = false) }
        }
    }
}

// ------------------------------------------------------------------ Alerte écologique et messages d'assistance

fun AppViewModel.submitEmergency(text: String, onDone: () -> Unit) {
    val clean = text.trim()
    val email = state.value.userEmail ?: return
    if (clean.isEmpty()) {
        toast("Décrivez la situation avant d’enregistrer.", true)
        onDone()
        return
    }
    viewModelScope.launch {
        var coords: cf.oubangui.smartpro.device.Position? = null
        try { coords = location.current() } catch (e: PositionException) { /* enregistrement sans position */ }
        try {
            dao.put(
                Report(
                    id = uid(), occurrenceID = uuid(), date = nowIso(), type = "urgence", owner = email, priority = true,
                    lat = coords?.lat, lon = coords?.lon, gpsAccuracy = coords?.accuracy,
                    species = "Alerte écologique", reportText = clean.take(2000)
                )
            )
            closeSheet()
            toast("Alerte enregistrée en priorité sur l’appareil." + (if (coords == null) " Position non disponible." else ""), true)
            val st = state.value
            if (st.serviceEnabled && st.online) syncAll(true)
        } catch (e: Exception) {
            toast("Enregistrement impossible.", true)
        } finally {
            onDone()
        }
    }
}

private fun feedbackRelayConfigured(): Boolean = cf.oubangui.smartpro.BuildConfig.FEEDBACK_URL.startsWith("https://")

fun AppViewModel.submitFeedback(text: String): Boolean {
    val clean = text.trim()
    val email = state.value.userEmail ?: return false
    if (clean.isEmpty()) {
        toast("Écrivez votre message.", true)
        return false
    }
    prefs.feedbackQueue = prefs.feedbackQueue + FeedbackMsg(nowIso(), clean.take(2000), email)
    closeSheet()
    val st = state.value
    val relay = feedbackRelayConfigured()
    toast(if (st.serviceEnabled || relay) "Message enregistré, envoi dès que possible." else "Message enregistré sur l’appareil.")
    if (st.online) {
        if (st.serviceEnabled) syncAll(true) else if (relay) flushFeedbackRelay()
    }
    return true
}

/** Envoie les messages en attente au relais de l'application (sans serveur) ; l'adresse de réception n'est jamais dans l'interface. */
fun AppViewModel.flushFeedbackRelay() {
    if (!feedbackRelayConfigured()) return
    viewModelScope.launch {
        val queue = prefs.feedbackQueue
        if (queue.isEmpty()) return@launch
        try {
            val arr = org.json.JSONArray()
            queue.take(50).forEach { arr.put(org.json.JSONObject().put("date", it.date).put("text", it.text).put("from", it.from)) }
            cf.oubangui.smartpro.net.FeedbackRelay.send(cf.oubangui.smartpro.BuildConfig.FEEDBACK_URL, arr)
            prefs.feedbackQueue = prefs.feedbackQueue.drop(minOf(queue.size, 50))
        } catch (e: Exception) {
            // Le message reste en attente et sera renvoyé à la prochaine connexion.
        }
    }
}
__OUBANGUI_EOF_7F3A__
note "app/src/main/java/cf/oubangui/smartpro/vm/VmReports.kt"

mkdir -p "$ROOT/.github/workflows"
if [ -f "$ROOT/.github/workflows/build.yml" ]; then
  echo "  = .github/workflows/build.yml existe déjà : conservé"
else
cat > "$ROOT/.github/workflows/build.yml" <<'__OUBANGUI_EOF_7F3A__'
# Oubangui-SmartPro 7.1 : compilation de l'APK Android (Kotlin, Jetpack Compose, Material 3).
# Le projet est régénéré à chaque exécution à partir de setup_oubangui_smartpro.sh (racine du dépôt).
# Aucun fichier gradlew n'est nécessaire : Gradle 8.13 est installé par l'action setup-gradle.
#
# Réglages facultatifs (Settings > Secrets and variables > Actions) :
#   Variables : OUBANGUI_SERVICE_URL (https://...), OUBANGUI_CROSSREF_MAILTO, OUBANGUI_DAILY_QUOTA
#   Secrets   : OUBANGUI_FEEDBACK_URL (relais des messages d'assistance), OUBANGUI_KEYSTORE_BASE64, OUBANGUI_KEYSTORE_PASSWORD, OUBANGUI_KEY_ALIAS, OUBANGUI_KEY_PASSWORD
# Sans keystore, l'APK est signé avec la clé de débogage (installable, mais non publiable sur le Play Store).
name: Build Oubangui-SmartPro APK

on:
  push:
    branches: [main, master]
  pull_request:
  workflow_dispatch:

permissions:
  contents: read

concurrency:
  group: build-${{ github.ref }}
  cancel-in-progress: true

jobs:
  build:
    name: Compiler les APK (debug et release)
    runs-on: ubuntu-latest
    timeout-minutes: 60
    env:
      OUBANGUI_SERVICE_URL: ${{ vars.OUBANGUI_SERVICE_URL }}
      OUBANGUI_CROSSREF_MAILTO: ${{ vars.OUBANGUI_CROSSREF_MAILTO }}
      OUBANGUI_DAILY_QUOTA: ${{ vars.OUBANGUI_DAILY_QUOTA }}
      OUBANGUI_FEEDBACK_URL: ${{ secrets.OUBANGUI_FEEDBACK_URL }}

    steps:
      - name: Récupérer le dépôt
        uses: actions/checkout@v5

      - name: Générer le projet à partir du script
        run: |
          set -euo pipefail
          test -f setup_oubangui_smartpro.sh || { echo "setup_oubangui_smartpro.sh introuvable à la racine du dépôt."; exit 1; }
          bash setup_oubangui_smartpro.sh

      - name: Vérifier la présence du projet et du son d'accueil
        run: |
          set -euo pipefail
          test -f settings.gradle.kts || { echo "settings.gradle.kts introuvable après génération."; exit 1; }
          test -f app/build.gradle.kts || { echo "app/build.gradle.kts introuvable."; exit 1; }
          ls app/src/main/res/raw/glass_canopy.* >/dev/null 2>&1 || { echo "Son d'accueil manquant : app/src/main/res/raw/glass_canopy.mp3"; exit 1; }
          ls app/src/main/assets/legal/*.md

      - name: Installer JDK 17
        uses: actions/setup-java@v5
        with:
          distribution: temurin
          java-version: '17'

      - name: Installer Gradle 8.13 (avec cache)
        uses: gradle/actions/setup-gradle@v5
        with:
          gradle-version: '8.13'
          cache-read-only: ${{ github.ref != 'refs/heads/main' && github.ref != 'refs/heads/master' }}

      - name: Installer le SDK Android 36 et accepter les licences
        run: |
          set -euo pipefail
          SDK="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-/usr/local/lib/android/sdk}}"
          SDKMANAGER="$(command -v sdkmanager || true)"
          if [ -z "$SDKMANAGER" ]; then SDKMANAGER="$SDK/cmdline-tools/latest/bin/sdkmanager"; fi
          yes | "$SDKMANAGER" --sdk_root="$SDK" --licenses >/dev/null || true
          "$SDKMANAGER" --sdk_root="$SDK" "platforms;android-36" "build-tools;36.0.0" "platform-tools"
          echo "ANDROID_SDK_ROOT=$SDK" >> "$GITHUB_ENV"
          echo "ANDROID_HOME=$SDK" >> "$GITHUB_ENV"
          echo "sdk.dir=$SDK" > local.properties

      - name: Préparer la clé de signature (facultatif)
        env:
          KEYSTORE_B64: ${{ secrets.OUBANGUI_KEYSTORE_BASE64 }}
          KEYSTORE_PASSWORD: ${{ secrets.OUBANGUI_KEYSTORE_PASSWORD }}
          KEY_ALIAS: ${{ secrets.OUBANGUI_KEY_ALIAS }}
          KEY_PASSWORD: ${{ secrets.OUBANGUI_KEY_PASSWORD }}
        run: |
          set -euo pipefail
          if [ -n "${KEYSTORE_B64:-}" ]; then
            echo "$KEYSTORE_B64" | base64 -d > "$RUNNER_TEMP/oubangui-release.jks"
            {
              echo "OUBANGUI_KEYSTORE_PATH=$RUNNER_TEMP/oubangui-release.jks"
              echo "OUBANGUI_KEYSTORE_PASSWORD=$KEYSTORE_PASSWORD"
              echo "OUBANGUI_KEY_ALIAS=$KEY_ALIAS"
              echo "OUBANGUI_KEY_PASSWORD=$KEY_PASSWORD"
            } >> "$GITHUB_ENV"
            echo "Signature : keystore fourni par les secrets."
          else
            echo "Signature : clé de débogage (aucun keystore fourni)."
          fi

      - name: Compiler les APK debug et release
        run: gradle --no-daemon --stacktrace :app:assembleDebug :app:assembleRelease

      - name: Vérifier les APK produits
        run: |
          set -euo pipefail
          ls -la app/build/outputs/apk/debug app/build/outputs/apk/release
          DEBUG_APK="$(ls app/build/outputs/apk/debug/*.apk | head -n 1)"
          RELEASE_APK="$(ls app/build/outputs/apk/release/*.apk | head -n 1)"
          APKSIGNER="$ANDROID_SDK_ROOT/build-tools/36.0.0/apksigner"
          "$APKSIGNER" verify --print-certs "$DEBUG_APK" > "$RUNNER_TEMP/debug-certs.txt"
          "$APKSIGNER" verify --print-certs "$RELEASE_APK" > "$RUNNER_TEMP/release-certs.txt"
          head -n 3 "$RUNNER_TEMP/debug-certs.txt"
          head -n 3 "$RUNNER_TEMP/release-certs.txt"
          sha256sum "$DEBUG_APK" "$RELEASE_APK"

      - name: Publier l'APK de débogage
        uses: actions/upload-artifact@v6
        with:
          name: Oubangui-SmartPro-debug-apk
          path: app/build/outputs/apk/debug/*.apk
          if-no-files-found: error
          retention-days: 30

      - name: Publier l'APK release
        uses: actions/upload-artifact@v6
        with:
          name: Oubangui-SmartPro-release-apk
          path: app/build/outputs/apk/release/*.apk
          if-no-files-found: error
          retention-days: 30

      - name: Publier la table de désobfuscation R8
        uses: actions/upload-artifact@v6
        with:
          name: Oubangui-SmartPro-mapping
          path: app/build/outputs/mapping/release/mapping.txt
          if-no-files-found: warn
          retention-days: 30
__OUBANGUI_EOF_7F3A__
note ".github/workflows/build.yml"
fi

mkdir -p "$ROOT/docs"
cat > "$ROOT/docs/OUBANGUI_MISE_EN_SERVICE.md" <<'__OUBANGUI_EOF_7F3A__'
# Oubangui-SmartPro 7.1 : mise en service de l'application Android

## 1. Construire l'APK sur GitHub
1. Déposez à la racine du dépôt le script `setup_oubangui_smartpro.sh`, puis exécutez-le (`bash setup_oubangui_smartpro.sh`) ou utilisez-le depuis un Codespace.
2. Ajoutez `.github/workflows/build.yml`, validez et poussez sur `main` : l'onglet **Actions** compile l'application.
3. Téléchargez l'APK dans les **Artifacts** du workflow (`Oubangui-SmartPro-release-apk`). Android 14 (API 34) ou plus récent.

## 2. Réglages (facultatifs)
| Réglage | Où | Rôle |
| --- | --- | --- |
| `OUBANGUI_SERVICE_URL` | Variable GitHub Actions | Adresse HTTPS du serveur de l'institution. Vide = mode autonome, sans IA. |
| `OUBANGUI_CROSSREF_MAILTO` | Variable GitHub Actions | E-mail de courtoisie pour l'API Crossref. |
| `OUBANGUI_DAILY_QUOTA` | Variable GitHub Actions | Quota quotidien d'analyses assistées (15 par défaut). |
| `OUBANGUI_FEEDBACK_URL` | **Secret** GitHub Actions | Relais HTTPS des messages d'assistance (facultatif, sans serveur). Votre adresse de réception reste chez le fournisseur du relais et n'apparaît nulle part dans l'application. |
| `OUBANGUI_KEYSTORE_BASE64`, `OUBANGUI_KEYSTORE_PASSWORD`, `OUBANGUI_KEY_ALIAS`, `OUBANGUI_KEY_PASSWORD` | Secrets GitHub Actions | Signature de l'APK release avec votre propre clé. |

Les mêmes réglages (adresse du serveur, e-mail Crossref, quota, identifiants Bluetooth de la sonde) se modifient aussi dans l'application : **Paramètres > Serveur et réglages avancés**.

## 3. Serveur de l'institution (facultatif)
Voir `oubangui_server.py` et `LISEZ-MOI.txt` fournis avec le serveur : l'application utilise les mêmes routes (`/v1/auth/*`, `/v1/identify`, `/v1/ask`, `/v1/transcribe`, `/v1/compare`, `/v1/nearby`, `/v1/observations`, `/v1/feedback`, `/v1/health`).
Conseils de sécurité à respecter :
- La clé de l'IA (`GEMINI_API_KEY`) reste sur le serveur, **jamais dans l'application**.
- Placez le serveur derrière HTTPS (Caddy ou nginx) : l'application refuse toute adresse `http://` autre que `localhost`.
- Le jeton ADMIN (`ADMIN_TOKEN`) ne doit être saisi dans aucune application.
- La dictée enregistrée est envoyée en Ogg/Opus, directement acceptée par le serveur (ffmpeg n'est plus nécessaire pour ce format).

## 4. Son d'accueil
Le fichier `app/src/main/res/raw/glass_canopy.mp3` est joué à chaque ouverture. Pour le remplacer, gardez le même nom de fichier. L'interrupteur se trouve dans **Paramètres > Affichage et accessibilité**.

## 5. Messages d'assistance et connexion
- Les messages écrits dans l'application partent par le serveur (`FEEDBACK_TO`, `SMTP_*` côté serveur) ou, sans serveur, par le relais `OUBANGUI_FEEDBACK_URL`. Sans serveur ni relais, le bouton Envoyer ouvre la messagerie de l'appareil avec le message prêt ; l'adresse de réception est dans le code et n'est jamais affichée.
- La connexion est conservée sur l'appareil (jeton chiffré dans l'Android Keystore) jusqu'à la déconnexion ou l'effacement des données de l'application. Côté serveur, la durée du jeton se règle avec `TOKEN_TTL_DAYS` (365 par défaut).
__OUBANGUI_EOF_7F3A__
note "docs/OUBANGUI_MISE_EN_SERVICE.md"


# --- Contrôles finaux --------------------------------------------------------
test -s "$ROOT/app/src/main/res/raw/glass_canopy.mp3" || { echo "ERREUR : son d'accueil vide"; exit 1; }
test -f "$ROOT/app/src/main/assets/legal/politique_confidentialite.md" || { echo "ERREUR : documents légaux manquants"; exit 1; }
KT=$(find "$ROOT/app/src/main/java" -name '*.kt' | wc -l | tr -d ' ')

echo ""
echo "Terminé : $COUNT fichiers écrits ($KT fichiers Kotlin) dans $(cd "$ROOT" && pwd)."
echo "Étapes suivantes :"
echo "  1. git add -A && git commit -m \"Oubangui-SmartPro 7.1 (Android natif)\" && git push"
echo "  2. Ouvrez l'onglet Actions du dépôt : le workflow « Build Oubangui-SmartPro APK » compile l'APK."
echo "  3. Téléchargez l'APK dans les Artifacts du workflow (Android 14 ou plus récent requis)."
