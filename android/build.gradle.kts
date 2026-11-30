
import org.gradle.api.tasks.compile.JavaCompile
import org.jetbrains.kotlin.gradle.dsl.JvmTarget
import org.jetbrains.kotlin.gradle.tasks.KotlinCompile

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// Keep each module's Kotlin JVM target in sync with its own Java target.
// Plugins declare different levels (1.8, 11, 17) and KGP 2.2 rejects mismatches.
gradle.projectsEvaluated {
    allprojects {
        tasks.withType<JavaCompile>().configureEach {
            val kotlinTask = project.tasks.findByName(
                name.replace("JavaWithJavac", "Kotlin")
            )
            if (kotlinTask is KotlinCompile) {
                kotlinTask.compilerOptions.jvmTarget.set(
                    JvmTarget.fromTarget(sourceCompatibility)
                )
            }
        }
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()

rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory =
        newBuildDir.dir(project.name)

    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
