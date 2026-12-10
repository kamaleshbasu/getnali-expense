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
subprojects {
    project.evaluationDependsOn(":app")
}

// Release builds run Android lint ("lintVital") on every plugin. With AGP 9.x,
// lint crashes on JDKs older than 21 (NoSuchMethodError: List.removeLast) while
// analysing image_picker_android. Lint is not needed to produce the APK/AAB,
// so skip those tasks. Run `./gradlew lint` on JDK 21 for a full lint pass.
subprojects {
    tasks.configureEach {
        if (name.startsWith("lintVital")) {
            enabled = false
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
