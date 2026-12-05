# Preserve Flutter engine, SoLoud audio native bindings, AdMob, Play Billing,
# Firebase Analytics / Crashlytics, and local notification schedule models.

-keep class io.flutter.** { *; }
-keep class com.arrowmaster.arrow_master.** { *; }

# flutter_soloud native JNI hooks
-keep class com.siddharth.soloud.** { *; }
-keepclasseswithmembers class * {
    native <methods>;
}

# Google Mobile Ads & UMP consent
-keep class com.google.android.gms.ads.** { *; }
-keep class com.google.android.ump.** { *; }

# Google Play Billing Library
-keep class com.android.billingclient.** { *; }

# flutter_local_notifications + Gson serialized scheduled payloads
-keepattributes Signature
-keepattributes *Annotation*
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keep class * extends com.google.gson.TypeAdapter
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer
-keepclassmembers,allowobfuscation class * {
  @com.google.gson.annotations.SerializedName <fields>;
}
-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class * extends com.google.gson.reflect.TypeToken

# Crashlytics readable line numbers
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile

# Flutter Engine optional Play Core deferred component references
-dontwarn com.google.android.play.core.**
-dontwarn com.google.android.play.core.splitcompat.**
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.tasks.**

# WorkManager (pulled in by Google Mobile Ads / Firebase) creates its Room
# database by reflection: keep the generated *_Impl classes, or release builds
# crash at startup with "Failed to create an instance of WorkDatabase".
-keep class androidx.work.** { *; }
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class androidx.room.** { *; }
-dontwarn androidx.work.**
