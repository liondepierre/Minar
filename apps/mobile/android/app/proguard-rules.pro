# Flutter Wrapper
-keep class io.flutter.** { *; }

# Keep explicitly annotated classes
-keep @androidx.annotation.Keep class * { *; }

# Minar Android entry points, receivers, workers & widgets
-keep class com.minar.app.MainActivity { *; }
-keep class com.minar.app.ScheduleRefreshWorker {
    public <init>(android.content.Context, androidx.work.WorkerParameters);
}
-keep class com.minar.app.* extends android.content.BroadcastReceiver {
    public <init>();
}
-keep class com.minar.app.notifications.* extends android.content.BroadcastReceiver {
    public <init>();
}
-keep class com.minar.app.* extends androidx.glance.appwidget.GlanceAppWidget {
    public <init>();
}
-keep class com.minar.app.* extends es.antonborri.home_widget.HomeWidgetGlanceWidgetReceiver {
    public <init>();
}
-keep class com.dexterous.flutterlocalnotifications.MinarNotificationBootReceiver {
    public <init>();
}
-keep class com.dexterous.flutterlocalnotifications.MinarScheduledNotificationAccess { *; }

# Scheduled notification JSON uses Gson's generic type tokens and model fields.
-keepattributes Signature
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
-keep class com.dexterous.flutterlocalnotifications.models.** { *; }

# Google Play Core Deferred Components
-dontwarn com.google.android.play.core.**
