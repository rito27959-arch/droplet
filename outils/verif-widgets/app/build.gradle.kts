// Un mini-projet qui compile les widgets d'écran d'accueil de Droplet
// SEULS, avec un faux MainActivity, et rend leurs captures (Paparazzi).
// Il sert à vérifier les widgets sans construire toute l'app Flutter.
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("app.cash.paparazzi")
}

android {
    namespace = "com.droplet.droplet"
    compileSdk = 35
    defaultConfig {
        applicationId = "com.droplet.droplet.verif"
        minSdk = 24
        targetSdk = 35
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions { jvmTarget = "17" }
}

dependencies {
    testImplementation("junit:junit:4.13.2")
}
