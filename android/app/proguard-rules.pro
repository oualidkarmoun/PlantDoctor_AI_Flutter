# Règles R8 pour la version release (flutter build apk --release).
# Flutter ajoute automatiquement ce fichier à la configuration R8.

# tflite_flutter référence le délégué GPU de TensorFlow Lite, qui n'est pas
# inclus dans le projet : on ignore la classe manquante...
-dontwarn org.tensorflow.lite.gpu.GpuDelegateFactory$Options
-dontwarn org.tensorflow.lite.gpu.**
# ...et on garde les classes TFLite appelées depuis le code natif (JNI / FFI).
-keep class org.tensorflow.lite.** { *; }

# Google ML Kit (google_mlkit_image_labeling) : ML Kit instancie ses
# « ComponentRegistrar » par réflexion. Sans ces règles, R8 supprime leurs
# constructeurs et le plugin ne s'enregistre pas en release
# (MissingPluginException: vision#startImageLabelDetector).
-keep class com.google.mlkit.** { *; }
-keep class com.google_mlkit_commons.** { *; }
-keep class com.google_mlkit_image_labeling.** { *; }
-keep class * implements com.google.firebase.components.ComponentRegistrar { <init>(); }
-keep class com.google.android.gms.internal.mlkit_vision_label_bundled.** { *; }
-dontwarn com.google.mlkit.**
