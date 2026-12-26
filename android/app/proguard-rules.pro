# Flutter engine and embedding
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class com.sagor.extbox.** { *; }
-dontwarn io.flutter.embedding.**

# Plugins that use reflection or JNI callbacks
-keep class com.github.** { *; }
-keep class com.google.android.exoplayer2.** { *; }
-keep class androidx.media3.** { *; }

# Keep annotations used by Gson/JSON and platform channels
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes InnerClasses
-keepattributes EnclosingMethod
