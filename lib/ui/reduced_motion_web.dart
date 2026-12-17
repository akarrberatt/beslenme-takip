import 'dart:js_interop';

import 'package:flutter/foundation.dart';

extension type _MediaQueryList._(JSObject _) implements JSObject {
  external bool get matches;
  external void addEventListener(String type, JSFunction listener);
}

@JS('matchMedia')
external _MediaQueryList _matchMedia(String query);

/// Web: `matchMedia('(prefers-reduced-motion: reduce)')` değerini okur ve
/// değişikliğini (kullanıcı işletim sistemi ayarını çalışırken değiştirirse) dinler.
ValueNotifier<bool> createReducedMotionNotifier() {
  try {
    final mql = _matchMedia('(prefers-reduced-motion: reduce)');
    final notifier = ValueNotifier<bool>(mql.matches);
    mql.addEventListener(
      'change',
      ((JSAny? _) => notifier.value = mql.matches).toJS,
    );
    return notifier;
  } catch (_) {
    return ValueNotifier<bool>(false);
  }
}
