# Preserve Taricordi Android entry points and alarm receiver classes under R8
-keep class it.radeox.taricordi.MainActivity { *; }
-keep class it.radeox.taricordi.TaricordiAlarmReceiver { *; }
-keep class it.radeox.taricordi.AlarmHelper { *; }
-keep class it.radeox.taricordi.NativeAlarmScheduler { *; }

# Preserve Flutter embedding wrapper classes
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Flutter PlayStoreDeferredComponentManager references optional Play Core classes
-dontwarn com.google.android.play.core.**
