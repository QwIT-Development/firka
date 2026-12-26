import java.io.FileInputStream
import java.util.Properties
plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    id("org.jetbrains.kotlin.plugin.compose")
    id("org.jetbrains.kotlin.android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("dev.flutter.flutter-brotli")
}
android {
    namespace = "app.firka.naplo"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }
    buildFeatures {
        compose = true
    }
    // The app's languages; drops the other translations libraries bring along.
    androidResources {
        localeFilters += listOf("en", "hu", "de", "pl")
    }
    defaultConfig {
        applicationId = "app.firka.naplo"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // 26 so the adaptive launcher icons are the only ones, see res/mipmap-anydpi-v26.
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }
    val secretsDir = File(projectDir.absolutePath, "../../../secrets/")
    val propsFile = File(secretsDir, "keystore.properties")
    if (propsFile.exists()) {
        val props = Properties().apply { FileInputStream(propsFile).use { load(it) } }
        val store = File(secretsDir, props["storeFile"].toString())
        signingConfigs {
            create("release") {
                storeFile = store
                storePassword = props["storePassword"] as String
                keyPassword = props["keyPassword"] as String
                keyAlias = props["keyAlias"] as String
                // Use APK Signature Scheme v3 (and v4 for streaming verification). See:
                // https://source.android.com/docs/security/features/apksigning/v3
                enableV3Signing = true
                enableV4Signing = true
            }
        }
    }
    buildTypes {
        getByName("debug") {
            applicationIdSuffix = ".debug"
            versionNameSuffix = "-debug"
        }
        release {
            val config = signingConfigs.findByName("release")
            if (config != null) {
                signingConfig = config
            }
            proguardFiles("proguard-rules.pro")
        }
    }
}
// The built-in plugins are built from the plugins repo checked out next to
// this one, and shipped as assets. Release builds trust only the real root, so
// they must be signed with the real key.
val pluginsRepo = File(projectDir, "../../../../plugins").canonicalFile
// the KRÉTA client the KRÉTA plugin is built on, cloned next to it
val kretaApiRepo = File(projectDir, "../../../../kreta_api").canonicalFile
val bundledPlugins = File(projectDir, "../../assets/plugins").canonicalFile
val pluginSigningKey = File(projectDir, "../../../secrets/plugin-signer.key.pem").canonicalFile
val pluginSigningChain = File(projectDir, "../../../secrets/plugin-chain.pem").canonicalFile

fun bundlePlugins(release: Boolean) =
    tasks.register<Exec>(if (release) "bundlePluginsRelease" else "bundlePluginsDebug") {
        description = "Builds the built-in plugins into assets/plugins"
        inputs.files(
            fileTree(pluginsRepo) { exclude("target/**", ".git/**") },
            fileTree(kretaApiRepo) { exclude("target/**", ".git/**") },
            fileTree(File(projectDir, "../../../firka_plugin_api")),
        )
        inputs.property("release", release)
        outputs.dir(bundledPlugins)
        doFirst {
            if (!File(pluginsRepo, "package.sh").exists()) {
                throw GradleException(
                    "Clone https://git.firka.app/firka/plugins to $pluginsRepo and " +
                        "https://git.firka.app/firka/kreta_api to $kretaApiRepo, " +
                        "they hold the built-in plugins",
                )
            }
            if (release && !(pluginSigningKey.exists() && pluginSigningChain.exists())) {
                throw GradleException(
                    "Release builds sign the built-in plugins: put the signer key in " +
                        "$pluginSigningKey and its chain in $pluginSigningChain",
                )
            }
        }
        val signing =
            if (release) {
                listOf("--release-key", pluginSigningKey.path, "--release-chain", pluginSigningChain.path)
            } else {
                emptyList()
            }
        commandLine(listOf(File(pluginsRepo, "package.sh").path, bundledPlugins.path) + signing)
    }

val bundlePluginsDebug = bundlePlugins(release = false)
val bundlePluginsRelease = bundlePlugins(release = true)

// Flutter bundles the assets in compileFlutterBuild*
tasks.matching { it.name.startsWith("compileFlutterBuild") }.configureEach {
    dependsOn(if (name.endsWith("Debug")) bundlePluginsDebug else bundlePluginsRelease)
}

tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
    compilerOptions {
        jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
    }
}
configurations.all {
    resolutionStrategy {
        force("androidx.test.espresso:espresso-core:3.6.1")
        force("androidx.test.espresso:espresso-idling-resource:3.6.1")
    }
}
dependencies {
    implementation("androidx.glance:glance-appwidget:1.1.1")
    // the widgets read the app's fonts out of the brotli-compressed flutter
    // assets; flutter_brotli already ships this decoder
    implementation("org.brotli:dec:0.1.2")
    implementation("com.google.android.gms:play-services-wearable:18.1.0")
    implementation("com.google.android.gms:play-services-base:18.5.0")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
// Ensure .env exists before Flutter bundles assets (copy from .env.example if missing)
val envFile = file("${project.projectDir}/../../.env")
val envExampleFile = file("${project.projectDir}/../../.env.example")
tasks.register("ensureEnv") {
    doLast {
        if (!envFile.exists() && envExampleFile.exists()) {
            envExampleFile.copyTo(envFile, overwrite = false)
            println("Created .env from .env.example for asset bundling.")
        }
    }
}
tasks.matching { it.name.startsWith("compileFlutterBuild") }.configureEach {
    dependsOn("ensureEnv")
}

// Ensure default ProGuard files exist at the projectDir location expected by AGP/R8 when build directory is relocated
val defaultProguardDir = file("${project.projectDir}/build/intermediates/default_proguard_files/global")
defaultProguardDir.mkdirs()
val defaultProguardOptimize = File(defaultProguardDir, "proguard-android-optimize.txt-9.2.0")
if (!defaultProguardOptimize.exists()) {
    defaultProguardOptimize.writeText("-allowaccessmodification\n")
}
tasks.register("ensureProguardFiles") {
    doLast {
        defaultProguardDir.mkdirs()
        if (!defaultProguardOptimize.exists()) {
            defaultProguardOptimize.writeText("-allowaccessmodification\n")
        }
    }
}
tasks.matching { it.name.startsWith("compile") || it.name.contains("minify", ignoreCase = true) || it.name.contains("r8", ignoreCase = true) }.configureEach {
    dependsOn("ensureProguardFiles")
}

flutter {
    source = "../.."
}

flutterBrotli {
    pluginLibs.addAll(
        "libbarhopper_v3.so",
        "libdartjni.so",
        "libandroidx.graphics.path.so",
        "libdatastore_shared_counter.so",
        "libimage_processing_util_jni.so",
        "libsurface_util_jni.so",
    )
    // No DT_SONAME, firka_common's useUnpackedIsarCore opens it by path.
    loadedByPath.add("libisar.so")
    // No DT_SONAME either, openPlugins opens it by path.
    loadedByPath.add("libfirka_plugin_core.so")
    // The icon picker draws these from the launcher icons in res/mipmap instead.
    excludedAssets.add("assets/images/icons/")
    images {
        quality = 80
    }
}