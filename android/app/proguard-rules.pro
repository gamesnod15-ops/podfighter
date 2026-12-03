# Add project-specific ProGuard rules here.
# By default, the flags in this file are appended to flags specified
# in the system ProGuard configuration file (which is used by
# ProGuard). If you want to customize the system ProGuard
# configuration file, you can do so by copying it into your
# project and adjusting the proguardFiles directive in build.gradle.kts.

# Add any rules specific to your app here.
-keep class * {
    *;
}
-dontwarn **