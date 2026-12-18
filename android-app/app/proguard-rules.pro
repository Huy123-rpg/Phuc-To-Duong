# Keep Retrofit & Gson models
-keepattributes Signature
-keepattributes *Annotation*
-keep class com.example.aimobileapp.data.model.** { *; }

# Remove debug logs in release builds
-assumenosideeffects class android.util.Log {
    public static boolean isLoggable(java.lang.String, int);
    public static int v(...);
    public static int d(...);
    public static int i(...);
}
