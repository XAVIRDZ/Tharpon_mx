
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseSigning = listOf("cliente", "admin").associateWith { flavor ->
    val prefix = "THARPON_${flavor.uppercase()}_"
    listOf("KEYSTORE", "STORE_PASSWORD", "KEY_ALIAS", "KEY_PASSWORD")
        .associateWith { providers.environmentVariable(prefix + it).orNull }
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
        minSdk = maxOf(flutter.minSdkVersion, 24)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    flavorDimensions += "aplicacion"
    signingConfigs {
        releaseSigning.forEach { (flavor, values) ->
            if (values.values.all { !it.isNullOrBlank() }) {
                create("${flavor}Distribution") {
                    storeFile = file(values.getValue("KEYSTORE")!!)
                    storePassword = values.getValue("STORE_PASSWORD")
                    keyAlias = values.getValue("KEY_ALIAS")
                    keyPassword = values.getValue("KEY_PASSWORD")
                }
            }
        }
    }
    productFlavors {
        create("cliente") {
            signingConfig = signingConfigs.findByName("clienteDistribution")
            dimension = "aplicacion"
            manifestPlaceholders["appLabel"] = "Tharpon MX"
            manifestPlaceholders["authScheme"] = "tharponmx"
            manifestPlaceholders["appIcon"] = "@mipmap/ic_launcher"
        }
        create("admin") {
            signingConfig = signingConfigs.findByName("adminDistribution")
            dimension = "aplicacion"
            applicationIdSuffix = ".admin"
            manifestPlaceholders["appLabel"] = "Tharpon MX Admin"
            manifestPlaceholders["authScheme"] = "tharponmx-admin"
            manifestPlaceholders["appIcon"] = "@mipmap/ic_launcher"
        }
    }

}

tasks.configureEach {
    val flavor = releaseSigning.keys.firstOrNull {
        name.equals("pre${it.replaceFirstChar(Char::uppercaseChar)}ReleaseBuild", ignoreCase = true)
    }
    if (flavor != null) {
        doFirst {
            val values = releaseSigning.getValue(flavor)
            check(values.values.all { !it.isNullOrBlank() } &&
                file(values.getValue("KEYSTORE")!!).isFile) {
                "Configura la firma de distribución de $flavor antes de compilar release."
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
