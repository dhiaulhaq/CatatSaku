# Keep ML Kit & Firebase ComponentRegistrars and their no-arg constructors
# (required in AGP 9 / R8 Full Mode so reflection discovery does not fail at runtime).
-keep class * implements com.google.firebase.components.ComponentRegistrar {
    <init>();
    java.util.List getComponents();
}
-keep class com.google.firebase.components.ComponentRegistrar { *; }
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_common.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_common.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_text_common.** { *; }
-keep class com.google_mlkit_text_recognition.** { *; }
-keep class com.google_mlkit_commons.** { *; }

# Keep DataTransport backend factory loaded via reflection from AndroidManifest.
-keep class * implements com.google.android.datatransport.runtime.backends.BackendFactory {
    <init>();
}

# Optional Google ML Kit non-Latin text recognition scripts are intentionally omitted
# to keep the APK lightweight (MoneyTracker uses Latin script only).
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
