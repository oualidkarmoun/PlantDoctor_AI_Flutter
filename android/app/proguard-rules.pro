# TensorFlow Lite : garder les classes utilisees par tflite_flutter en mode release
-keep class org.tensorflow.lite.** { *; }
-dontwarn org.tensorflow.lite.gpu.GpuDelegateFactory$Options