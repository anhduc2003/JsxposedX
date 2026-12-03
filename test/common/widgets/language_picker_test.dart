import 'package:JsxposedX/common/widgets/language_picker.dart';
import 'package:JsxposedX/core/extensions/context_extensions.dart';
import 'package:JsxposedX/l10n/app_locale.dart';
import 'package:JsxposedX/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap({required Locale locale, required Widget child}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (_, __) => Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets('every supported language renders its endonym', (tester) async {
    await tester.pumpWidget(
      _wrap(
        locale: const Locale('vi'),
        child: Column(
          children: [
            for (final code in AppLocale.supportedCodes)
              LanguageOptionTile(
                code: code,
                selected: false,
                onTap: () {},
              ),
          ],
        ),
      ),
    );

    for (final code in AppLocale.supportedCodes) {
      expect(
        find.text(AppLocale.nativeNames[code]!),
        findsOneWidget,
        reason: code,
      );
    }
    expect(find.text('Tiếng Việt'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('中文'), findsOneWidget);
  });

  testWidgets('tapping an option reports its language code', (tester) async {
    String? picked;
    await tester.pumpWidget(
      _wrap(
        locale: const Locale('vi'),
        child: LanguageOptionTile(
          code: AppLocale.vietnamese,
          selected: false,
          onTap: () => picked = AppLocale.vietnamese,
        ),
      ),
    );

    await tester.tap(find.text('Tiếng Việt'));
    await tester.pump();

    expect(picked, AppLocale.vietnamese);
  });

  testWidgets('the selected language shows a check mark', (tester) async {
    Widget tile({required bool selected}) => _wrap(
      locale: const Locale('vi'),
      child: LanguageOptionTile(
        code: AppLocale.vietnamese,
        selected: selected,
        onTap: () {},
      ),
    );

    await tester.pumpWidget(tile(selected: true));
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

    await tester.pumpWidget(tile(selected: false));
    expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
  });

  testWidgets('context.tr resolves Vietnamese from the inline dictionary', (
    tester,
  ) async {
    late String resolved;
    await tester.pumpWidget(
      _wrap(
        locale: const Locale('vi'),
        child: Builder(
          builder: (context) {
            resolved = context.tr('保存到文件', 'Save to file');
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    await tester.pump();

    expect(resolved, 'Lưu vào tệp');
  });

  testWidgets('context.tr falls back to English for unknown Vietnamese', (
    tester,
  ) async {
    late String resolved;
    await tester.pumpWidget(
      _wrap(
        locale: const Locale('vi'),
        child: Builder(
          builder: (context) {
            resolved = context.tr('未收录的文案', 'Not catalogued');
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    await tester.pump();

    expect(resolved, 'Not catalogued');
  });
}
