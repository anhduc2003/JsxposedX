import 'package:JsxposedX/l10n/app_locale.dart';
import 'package:JsxposedX/l10n/vi_inline_strings.dart';

/// Resolves an inline bilingual literal for the given language [code].
///
/// Legacy UI code carries `zh ? '中文' : 'English'` pairs. Those strings are not
/// part of the generated ARB catalog, so Vietnamese lives in
/// [viInlineStrings] keyed by the Chinese source. Pass [vi] explicitly for
/// literals that interpolate values and therefore cannot be looked up.
String localeText(String code, String zh, String en, {String? vi}) {
  switch (AppLocale.normalize(code)) {
    case AppLocale.chinese:
      return zh;
    case AppLocale.vietnamese:
      return vi ?? viInlineStrings[zh] ?? en;
    default:
      return en;
  }
}

/// Same as [localeText] but reads the language from [AppLocale].
///
/// For domain code without a [BuildContext]; widgets use `context.tr`.
String appText(String zh, String en, {String? vi}) =>
    localeText(AppLocale.code, zh, en, vi: vi);

/// Resolves inline text for a helper that carries an explicit `isZh` flag.
///
/// Domain helpers (tool handlers, prompt builders, message codecs) receive the
/// session prompt language instead of reading the widget locale. Vietnamese
/// sessions run the English prompt, so their output text is still Vietnamese.
String sessionText(bool isZh, String zh, String en, {String? vi}) {
  if (isZh) return zh;
  if (AppLocale.isVietnamese) return vi ?? viInlineStrings[zh] ?? en;
  return en;
}

/// Translates a Chinese-only literal, leaving non-Vietnamese languages intact.
///
/// [viInlineStrings] wins, then the explicit [vi] override, then the source.
String trZh(String zh, {String? vi}) {
  if (!AppLocale.isVietnamese) return zh;
  return vi ?? viInlineStrings[zh] ?? zh;
}
