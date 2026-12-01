# LeitaWalleT ProGuard / R8 Rules

# Keep native Android entrypoints & services
-keep class com.leita.leita_wallet.** { *; }

# Kotlin & Serialization metadata
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod
-keep class kotlin.Metadata { *; }

# Drift / sqlite3_flutter_libs / JNA
-keep class eu.simonbinder.sqlite3.** { *; }
-keep class com.sun.jna.** { *; }
-dontwarn com.sun.jna.**

# Firebase & Google Play Services
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.firebase.**
-dontwarn com.google.android.gms.**

# Google ML Kit Text Recognition
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**
-dontwarn com.google.android.datatransport.**

# Local Auth / Biometric
-keep class io.flutter.plugins.localauth.** { *; }
-keep class androidx.biometric.** { *; }
-dontwarn androidx.biometric.**

# Speech to Text / Home Widget / Local Notifications / Gson
-keep class com.csdcorp.speech_to_text.** { *; }
-keep class es.antonborri.home_widget.** { *; }
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keep class com.google.gson.** { *; }
-dontwarn com.google.errorprone.annotations.**
-dontwarn javax.annotation.**
