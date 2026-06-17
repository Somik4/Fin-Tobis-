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

subprojects {
    val project = this
    if (project.name != "app") {
        if (project.state.executed) {
            configureProject(project)
        } else {
            project.afterEvaluate {
                configureProject(project)
            }
        }
    }
}

fun configureProject(project: Project) {
    if (project.hasProperty("android")) {
        project.extensions.findByName("android")?.let { android ->
            try {
                // Try setCompileSdkVersion if compileSdkVersion is not directly accessible
                val method = android.javaClass.methods.find { 
                    it.name == "compileSdkVersion" && it.parameterCount == 1 && it.parameterTypes[0] == Int::class.javaPrimitiveType
                }
                method?.invoke(android, 36)
            } catch (e: Exception) {
                // Ignore
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
