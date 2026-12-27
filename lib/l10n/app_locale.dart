import 'package:flutter/widgets.dart';

class AppLocaleSettings {
  static const localeKey = 'app.locale';
  static const defaultLocale = Locale('en');
  static const supportedLocales = <Locale>[Locale('en'), Locale('zh')];

  const AppLocaleSettings._();

  /// A null preference follows the device. Keep accepting old settings and
  /// distinguish an explicit English selection from the English fallback.
  static Locale? parse(String? value) {
    final language = value?.trim().toLowerCase().split(RegExp('[-_]')).first;
    return switch (language) {
      'zh' || 'chinese' => const Locale('zh'),
      'en' || 'english' => const Locale('en'),
      _ => null,
    };
  }

  static String storageValue(Locale? preference) =>
      preference?.languageCode ?? 'system';

  static Locale resolve(Iterable<Locale> preferred) {
    for (final locale in preferred) {
      for (final supported in supportedLocales) {
        if (supported.languageCode == locale.languageCode) return supported;
      }
    }
    return defaultLocale;
  }
}
