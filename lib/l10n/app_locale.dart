/// Runtime language holder for code paths without a [BuildContext].
///
/// The widget tree derives its language from [Locale] (see `localeProvider`),
/// but domain services, tool handlers and prompt builders have no context and
/// still need to know which language to emit. [LocaleNotifier] keeps this value
/// in sync before notifying its listeners, so both sources always agree.
class AppLocale {
  AppLocale._();

  static const String chinese = 'zh';
  static const String english = 'en';
  static const String vietnamese = 'vi';

  /// Languages shipped with the application, in the order shown to users.
  static const List<String> supportedCodes = [chinese, english, vietnamese];

  /// Endonyms used by language pickers.
  static const Map<String, String> nativeNames = {
    chinese: '中文',
    english: 'English',
    vietnamese: 'Tiếng Việt',
  };

  static String _code = chinese;

  /// Current language code, one of [supportedCodes].
  static String get code => _code;

  static bool get isChinese => _code == chinese;
  static bool get isEnglish => _code == english;
  static bool get isVietnamese => _code == vietnamese;

  /// Normalizes [value] to a supported language code, falling back to Chinese.
  static String normalize(String? value) {
    if (value == null) return chinese;
    final lower = value.toLowerCase();
    for (final supported in supportedCodes) {
      if (lower == supported || lower.startsWith('$supported-')) {
        return supported;
      }
    }
    return chinese;
  }

  static void set(String value) {
    _code = normalize(value);
  }
}
