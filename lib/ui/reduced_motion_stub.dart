import 'package:flutter/foundation.dart';

/// Web dışı platformlar: işletim sistemi tercihi Flutter tarafından
/// `MediaQuery.disableAnimations` olarak zaten verilir.
ValueNotifier<bool> createReducedMotionNotifier() => ValueNotifier<bool>(false);
