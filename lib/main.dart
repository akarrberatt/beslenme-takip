import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Web'de erişilebilirlik ağacını baştan açmak için: adrese `?a11y` ekle
  // (ekran okuyucu/otomatik test; normalde Flutter bunu "Enable accessibility"
  // düğmesi ile ister).
  if (kIsWeb && Uri.base.queryParameters.containsKey('a11y')) {
    SemanticsBinding.instance.ensureSemantics();
  }
  final overrides = await bootstrapOverrides();
  runApp(ProviderScope(overrides: overrides, child: const BeslenmeTakipApp()));
}
