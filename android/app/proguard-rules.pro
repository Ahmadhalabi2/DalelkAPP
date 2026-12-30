# ===== Flutter Play Store Split Application =====
-keep class com.google.android.play.core.** { *; }
-dontwarn com.google.android.play.core.**


# package الحقيقي هو com.dexterous.flutterlocalnotifications (بدون underscores)
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keepclassmembers class com.dexterous.flutterlocalnotifications.** { *; }

# ===== Timezone =====
-keep class org.threeten.bp.** { *; }
-dontwarn org.threeten.bp.**

# ===== Firebase =====
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }

# ===== Geolocator =====
-keep class com.baseflow.geolocator.** { *; }

# ===== Permission Handler =====
-keep class com.baseflow.permissionhandler.** { *; }

# ===== Connectivity Plus =====
-keep class dev.fluttercommunity.plus.connectivity.** { *; }

# ===== just_audio =====
-keep class com.ryanheise.just_audio.** { *; }
-keepclassmembers class com.ryanheise.just_audio.** { *; }

# ===== Enums =====
-keepclassmembers enum * {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}

# ===== Flutter =====
-keep class io.flutter.** { *; }
-keepclassmembers class io.flutter.** { *; }

# ===== Remove debug logging in release =====
-assumenosideeffects class android.util.Log {
    public static int v(...);
    public static int d(...);
    public static int i(...);
}
