# Flutter wrapper
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.**

# flutter_background_service
-keep class id.flutter.flutter_background_service.** { *; }
-dontwarn id.flutter.flutter_background_service.**

# flutter_local_notifications
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-dontwarn com.dexterous.flutterlocalnotifications.**

# home_widget
-keep class es.antonborri.home_widget.** { *; }

# App widget provider (must not be renamed)
-keep class com.mosquesilence.mosque_silence.PrayerWidget { *; }

# Geolocator
-keep class com.baseflow.geolocator.** { *; }
-dontwarn com.baseflow.geolocator.**

# permission_handler
-keep class com.baseflow.permissionhandler.** { *; }

# Gson / JSON (used by some plugins)
-keepattributes Signature
-keepattributes *Annotation*
-dontwarn sun.misc.**

# Keep native methods
-keepclasseswithmembernames class * {
    native <methods>;
}
