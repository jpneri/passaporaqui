import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Configuracao de release (nao versionar key.properties/keystore).
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

// APP_ID / APP_LINK_HOST em android/gradle.properties (ou -PAPP_ID=... -PAPP_LINK_HOST=...).
val appId = (project.findProperty("APP_ID") as String?)?.takeIf { it.isNotBlank() }
    ?: "com.example.carris_passageiro"
val appLinkHost = (project.findProperty("APP_LINK_HOST") as String?)?.takeIf { it.isNotBlank() }
    ?: "ppa.exemplo.pt"

android {
    namespace = "com.example.carris_passageiro"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "27.0.12077973"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        applicationId = appId
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // Usado no AndroidManifest para o App Link HTTPS (/verify).
        manifestPlaceholders["appLinkHost"] = appLinkHost
    }

    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // Sem key.properties, usa debug apenas para permitir compilacao local.
            // Para loja, configurar key.properties com a keystore da TML.
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                logger.warn("AVISO: key.properties ausente; release sera assinado com chave de debug.")
                signingConfigs.getByName("debug")
            }
        }
    }
}

flutter {
    source = "../.."
}
