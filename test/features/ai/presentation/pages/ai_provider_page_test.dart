import 'package:JsxposedX/core/providers/pinia_provider.dart';
import 'package:JsxposedX/features/ai/presentation/pages/ai_provider_page.dart';
import 'package:JsxposedX/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

Widget _wrap({required Widget home, _FakePiniaStorage? storage}) {
  return ProviderScope(
    overrides: [
      piniaStorageLocalProvider.overrideWith(
        (ref) => storage ?? _FakePiniaStorage(),
      ),
    ],
    child: MaterialApp(
      locale: const Locale('vi'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, __) => home,
      ),
    ),
  );
}

void main() {
  testWidgets('lists built-in presets and the add-API action', (tester) async {
    await tester.pumpWidget(_wrap(home: const AiProviderPage()));
    await tester.pumpAndSettle();

    expect(find.text('Nhà cung cấp của tôi'), findsOneWidget);
    expect(find.text('Bộ cài sẵn'), findsOneWidget);
    expect(find.text('OpenAI'), findsOneWidget);
    expect(find.text('Thêm API'), findsOneWidget);

    // 预设列表可滚动到 Anthropic，说明内置服务商整体都已渲染。
    await tester.scrollUntilVisible(find.text('Anthropic'), 200);
    expect(find.text('Anthropic'), findsOneWidget);
  });

  testWidgets('adds a custom provider and shows it in the list', (
    tester,
  ) async {
    final storage = _FakePiniaStorage();
    await tester.pumpWidget(
      _wrap(home: const AiProviderPage(), storage: storage),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Thêm API'));
    await tester.pumpAndSettle();

    final fields = find.byType(EditableText);
    expect(fields, findsAtLeastNWidgets(3));
    await tester.enterText(fields.at(0), 'Relay của tôi');
    await tester.enterText(fields.at(1), 'https://relay.example.com/v1');
    await tester.enterText(fields.at(2), 'model-a\nmodel-b');

    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();

    expect(find.text('Relay của tôi'), findsOneWidget);
    expect(find.textContaining('https://relay.example.com/v1'), findsOneWidget);
    expect(storage.data.values.join(), contains('Relay của tôi'));
  });

  testWidgets('deletes a custom provider after confirmation', (tester) async {
    final storage = _FakePiniaStorage();
    await tester.pumpWidget(
      _wrap(home: const AiProviderPage(), storage: storage),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Thêm API'));
    await tester.pumpAndSettle();
    final fields = find.byType(EditableText);
    await tester.enterText(fields.at(0), 'Relay');
    await tester.enterText(fields.at(1), 'https://relay.example.com/v1');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete_outline_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xóa'));
    await tester.pumpAndSettle();

    expect(find.text('Relay'), findsNothing);
  });
}

class _FakePiniaStorage implements PiniaStorage {
  final data = <String, String>{};

  @override
  Future<String> getString(
    String key, {
    String defaultValue = '',
    String space = 'pinia',
  }) async {
    return data[key] ?? defaultValue;
  }

  @override
  Future<void> setString(
    String key,
    String value, {
    String space = 'pinia',
  }) async {
    data[key] = value;
  }

  @override
  Future<void> remove(String key, {String space = 'pinia'}) async {
    data.remove(key);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
