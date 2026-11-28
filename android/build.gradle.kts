allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

// Some older plugins (notably isar_flutter_libs) predate the Android Gradle
// Plugin namespace requirement and target very old SDKs. Give any Android
// module without a namespace one, and lift its compileSdk, so the build can
// configure it.
subprojects {
    afterEvaluate {
        val androidExtension =
            project.extensions.findByName("android") ?: return@afterEvaluate
        try {
            val current = androidExtension.javaClass
                .getMethod("getNamespace")
                .invoke(androidExtension)
            if (current == null) {
                val namespace = project.group.toString()
                    .ifEmpty { "dev.isar.${project.name}" }
                androidExtension.javaClass
                    .getMethod("setNamespace", String::class.java)
                    .invoke(androidExtension, namespace)
            }
        } catch (_: Throwable) {
            // Not an AGP module or the API moved — nothing to patch.
        }
        val currentSdk = runCatching {
            androidExtension.javaClass.getMethod("getCompileSdk").invoke(androidExtension)
        }.getOrNull() as? Int
        if (currentSdk != null && currentSdk < 36) {
            val setter = listOfNotNull(
                runCatching {
                    androidExtension.javaClass
                        .getMethod("setCompileSdk", Int::class.javaObjectType)
                }.getOrNull(),
                runCatching {
                    androidExtension.javaClass
                        .getMethod("setCompileSdk", Int::class.javaPrimitiveType)
                }.getOrNull(),
                runCatching {
                    androidExtension.javaClass
                        .getMethod("setCompileSdkVersion", Int::class.javaPrimitiveType)
                }.getOrNull(),
            ).firstOrNull()
            runCatching { setter?.invoke(androidExtension, 36) }
        }
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
