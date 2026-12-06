# Wear OS R8 / ProGuard rules for Twelve Stars (:wear)

# Keep manifest-declared components and their default constructors / framework entry points.
# AAPT2 already generates rules for AndroidManifest.xml entries, and this file provides a
# standard extension point alongside proguard-android-optimize.txt for any Wear-specific keeps.
-keepattributes SourceFile,LineNumberTable
