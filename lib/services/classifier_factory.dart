// Choix du classifieur selon la plateforme :
// - Android / iOS : TFLite natif (dart:ffi)
// - Web : pas de TFLite natif -> classifieur "indisponible".
export 'classifier_factory_web.dart'
    if (dart.library.ffi) 'classifier_factory_native.dart';
