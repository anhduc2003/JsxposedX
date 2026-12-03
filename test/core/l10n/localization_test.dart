import 'dart:convert';
import 'dart:io';

import 'package:JsxposedX/l10n/app_locale.dart';
import 'package:JsxposedX/l10n/app_localizations.dart';
import 'package:JsxposedX/l10n/app_text.dart';
import 'package:JsxposedX/l10n/vi_inline_strings.dart';
import 'package:flutter_test/flutter_test.dart';

/// 提取 ICU 占位符名称，忽略 plural/select 关键字。
Set<String> _placeholders(String value) {
  final withoutIcuBodies = value.replaceAllMapped(
    RegExp(r'\{\s*\w+\s*,\s*(plural|select|selectordinal)\s*,'),
    (_) => '{',
  );
  return RegExp(r'\{(\w+)\}')
      .allMatches(withoutIcuBodies)
      .map((match) => match.group(1)!)
      .toSet();
}

Map<String, String> _messages(String path) {
  final raw =
      jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
  return {
    for (final entry in raw.entries)
      if (!entry.key.startsWith('@')) entry.key: entry.value as String,
  };
}

void main() {
  group('AppLocale', () {
    test('normalizes supported codes and BCP-47 tags', () {
      expect(AppLocale.normalize('vi'), AppLocale.vietnamese);
      expect(AppLocale.normalize('vi-VN'), AppLocale.vietnamese);
      expect(AppLocale.normalize('en-US'), AppLocale.english);
      expect(AppLocale.normalize('zh-CN'), AppLocale.chinese);
    });

    test('falls back to Chinese for unsupported languages', () {
      expect(AppLocale.normalize('ja'), AppLocale.chinese);
      expect(AppLocale.normalize(null), AppLocale.chinese);
    });

    test('exposes endonyms for the language picker', () {
      for (final code in AppLocale.supportedCodes) {
        expect(AppLocale.nativeNames[code], isNotEmpty);
      }
      expect(AppLocale.nativeNames[AppLocale.vietnamese], 'Tiếng Việt');
    });
  });

  group('localeText', () {
    test('returns the Chinese literal for zh', () {
      expect(localeText('zh', '保存', 'Save'), '保存');
    });

    test('returns the English literal for en', () {
      expect(localeText('en', '保存', 'Save'), 'Save');
    });

    test('prefers the explicit Vietnamese literal', () {
      expect(
        localeText(
          'vi',
          r'已保存到 $path',
          r'Saved to $path',
          vi: r'Đã lưu $path',
        ),
        r'Đã lưu $path',
      );
    });

    test('falls back to English when no Vietnamese literal exists', () {
      expect(
        localeText('vi', '未收录的文案', 'Not catalogued'),
        'Not catalogued',
      );
    });
  });

  group('sessionText', () {
    test('keeps Chinese when the session prompt language is zh', () {
      AppLocale.set('vi');
      expect(sessionText(true, '继续', 'Continue'), '继续');
      AppLocale.set('zh');
    });

    test('uses Vietnamese for a Vietnamese session', () {
      AppLocale.set('vi');
      expect(sessionText(false, '继续', 'Continue'), 'Tiếp tục');
      AppLocale.set('zh');
    });
  });

  group('inline dictionary', () {
    test('has no empty or untranslated entries', () {
      for (final entry in viInlineStrings.entries) {
        expect(entry.value.trim(), isNotEmpty, reason: entry.key);
        expect(
          RegExp(r'[\u4e00-\u9fff]').hasMatch(entry.value),
          isFalse,
          reason: '${entry.key} still contains Chinese text',
        );
      }
    });
  });

  group('ARB catalogs', () {
    final zh = _messages('lib/l10n/app_zh.arb');
    final en = _messages('lib/l10n/app_en.arb');
    final vi = _messages('lib/l10n/app_vi.arb');

    test('Vietnamese covers every template key', () {
      expect(vi.keys.toSet(), zh.keys.toSet());
      for (final key in zh.keys) {
        expect(vi[key]!.trim(), isNotEmpty, reason: key);
      }
    });

    test('placeholders match the template for Vietnamese and English', () {
      for (final key in zh.keys) {
        final expected = _placeholders(zh[key]!);
        expect(_placeholders(en[key]!), expected, reason: 'en $key');
        expect(_placeholders(vi[key]!), expected, reason: 'vi $key');
      }
    });

    test('generated localizations ship Vietnamese', () {
      expect(
        AppLocalizations.supportedLocales.map((locale) => locale.languageCode),
        containsAll(<String>['zh', 'en', 'vi']),
      );
    });
  });
}
