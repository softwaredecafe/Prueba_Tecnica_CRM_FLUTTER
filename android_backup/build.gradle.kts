buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        // ✅ 1. SE AGREGÓ EL PLUGIN DE ANDROID QUE FALTABA
        classpath("com.android.tools.build:gradle:8.1.4")

        // ✅ 2. SE ACTUALIZÓ KOTLIN A LA VERSIÓN MÁS RECIENTE
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:1.9.24")
        
        classpath("com.google.gms:google-services:4.4.0")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

tasks.register("clean", Delete::class) {
    delete(rootProject.buildDir)
}