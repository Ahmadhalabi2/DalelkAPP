# ===== Flutter Play Store Split Application =====
-keep class com.google.android.play.core.** { *; }
-dontwarn com.google.android.play.core.**


# package الحقيقي هو com.dexterous.flutterlocalnotifications (بدون underscores)
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keepclassmembers class com.dexterous.flutterlocalnotifications.** { *; }

# ===== Geolocator =====
-keep class com.baseflow.geolocator.** { *; }

# ===== Permission Handler =====
-keep class com.baseflow.permissionhandler.** { *; }

# ===== just_audio =====
-keep class com.ryanheise.just_audio.** { *; }
-keepclassmembers class com.ryanheise.just_audio.** { *; }

# ===== Enums =====
-keepclassmembers enum * {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}

# ===== Remove debug logging in release =====
-assumenosideeffects class android.util.Log {
    public static int v(...);
    public static int d(...);
    public static int i(...);
}
