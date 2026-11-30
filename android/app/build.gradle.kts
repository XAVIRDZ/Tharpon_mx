
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.tharpom_mx"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "30.0.16248370"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.example.tharpom_mx"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    flavorDimensions += "aplicacion"
    productFlavors {
        create("cliente") {
            dimension = "aplicacion"
            manifestPlaceholders["appLabel"] = "Tharpon MX"
            manifestPlaceholders["authScheme"] = "tharponmx"
            manifestPlaceholders["appIcon"] = "@mipmap/ic_launcher"
        }
        create("admin") {
            dimension = "aplicacion"
            applicationIdSuffix = ".admin"
            manifestPlaceholders["appLabel"] = "Tharpon MX Admin"
            manifestPlaceholders["authScheme"] = "tharponmx-admin"
            manifestPlaceholders["appIcon"] = "@drawable/ic_launcher_admin"
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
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
