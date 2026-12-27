part of 'app_providers.dart';

typedef AppLanguage = ({Locale? preference, Locale locale});

/// The persisted choice stays separate from the language currently on
/// screen so a system change never replaces an explicit choice.
final appLocaleProvider = NotifierProvider<AppLanguageController, AppLanguage>(
  AppLanguageController.new,
);

class AppLanguageController extends Notifier<AppLanguage>
    with WidgetsBindingObserver {
  @override
  AppLanguage build() {
    final binding = WidgetsBinding.instance;
    binding.addObserver(this);
    ref.onDispose(() => binding.removeObserver(this));
    return (preference: null, locale: _deviceLocale());
  }

  Locale _deviceLocale() => AppLocaleSettings.resolve(
    WidgetsBinding.instance.platformDispatcher.locales,
  );

  @override
  void didChangeLocales(List<Locale>? locales) {
    if (!ref.mounted || state.preference != null) return;
    unawaited(_followDevice());
  }

  Future<void> _followDevice() async {
    try {
      await load();
    } catch (_) {
      // Locale changes can arrive during shutdown. Do not change the
      // stored preference if the database is no longer writable.
      if (ref.mounted && state.preference == null) {
        state = (preference: null, locale: _deviceLocale());
      }
    }
  }

  Future<void> load() => _apply();
  Future<void> selectLanguage(String value) => _apply(selection: value);

  /// Resolve the preference and apply the built-in labels inside the same
  /// transaction. A device change queued behind a selection re-reads it.
  Future<void> _apply({String? selection}) async {
    final db = ref.read(databaseProvider);
    final language = await db.transaction(() async {
      const key = AppLocaleSettings.localeKey;
      final preference = AppLocaleSettings.parse(
        selection ?? await db.getSetting(key),
      );
      final locale = preference ?? _deviceLocale();
      if (selection != null) {
        await db.setSetting(key, AppLocaleSettings.storageValue(preference));
      }
      await db.localizeStarterContent(locale.languageCode);
      return (preference: preference, locale: locale);
    });
    if (!ref.mounted) return;
    state = language;
    if (language.preference == null && language.locale != _deviceLocale()) {
      unawaited(_followDevice());
    }
  }
}
