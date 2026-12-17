import 'package:flutter/foundation.dart';

import 'reduced_motion_stub.dart'
    if (dart.library.js_interop) 'reduced_motion_web.dart'
    as impl;

/// Sistemin "hareketi azalt" tercihi (web: `prefers-reduced-motion: reduce`).
/// Değişiklik anında dinlenir; true iken uygulama animasyonları kapatır
/// (`MediaQuery.disableAnimations` — bkz. `lib/app.dart`, `sure()` format.dart).
/// Mobilde (Android/iOS) sistem ayarı zaten `MediaQuery` ile gelir; burada false.
final ValueNotifier<bool> reducedMotion = impl.createReducedMotionNotifier();
