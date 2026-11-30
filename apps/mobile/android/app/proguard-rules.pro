# Flutter Wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

# Minar App & Widgets
-keep class com.minar.app.** { *; }
-dontwarn com.minar.app.**

# Scheduled notification JSON uses Gson's generic type tokens and model fields.
-keepattributes Signature
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
-keep class com.dexterous.flutterlocalnotifications.models.** { *; }

# Google Play Core Deferred Components
-dontwarn com.google.android.play.core.**
