-keep class com.builttoroam.devicecalendar.** { *; }
-keepclassmembers class com.builttoroam.devicecalendar.** { *; }

# flutter_local_notifications keeps scheduled notifications as JSON through Gson.
# Without these, R8 drops the generic types and scheduling fails in release builds.
-keepattributes Signature
-keepattributes *Annotation*
-keep class com.dexterous.** { *; }
-dontwarn sun.misc.**
-keep class * extends com.google.gson.TypeAdapter
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer
-keepclassmembers,allowobfuscation class * {
  @com.google.gson.annotations.SerializedName <fields>;
}
-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class * extends com.google.gson.reflect.TypeToken
