import 'package:JsxposedX/core/models/hook_environment.dart';
import 'package:JsxposedX/core/providers/status_management_provider.dart';
import 'package:JsxposedX/features/home/presentation/widgets/hook_engine_sheet.dart';
import 'package:JsxposedX/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class _FakeHookEnvironmentStatus extends HookEnvironmentStatus {
  _FakeHookEnvironmentStatus(this.value);

  final HookEnvironment value;

  @override
  Future<HookEnvironment> build() async => value;
}

HookEnvironment _environment({
  bool rooted = true,
  String rootManagerId = 'sukisu-nova',
  String rootManagerName = 'SukiSU Nova',
  String rootManagerPackage = 'com.sukisu.nova',
  String zygiskProviderName = 'NyaZygisk',
  bool xposedActive = false,
  String frameworkName = '',
  bool fridaReady = true,
  HookEngine engine = HookEngine.frida,
  bool xposedManagerInstalled = false,
  String xposedManagerName = '',
  String xposedManagerPackage = '',
  List<String> moduleIds = const <String>['jsxposedx-frida'],
}) {
  return HookEnvironment(
    rooted: rooted,
    rootManagerId: rootManagerId,
    rootManagerName: rootManagerName,
    rootManagerPackage: rootManagerPackage,
    zygiskProviderId: zygiskProviderName.isEmpty ? 'none' : 'nya',
    zygiskProviderName: zygiskProviderName,
    xposedActive: xposedActive,
    xposedFrameworkName: frameworkName,
    xposedFrameworkVersion: '',
    xposedManagerInstalled: xposedManagerInstalled,
    xposedManagerName: xposedManagerName,
    xposedManagerPackage: xposedManagerPackage,
    fridaInstalled: fridaReady,
    fridaReady: fridaReady,
    moduleIds: moduleIds,
    engine: engine,
  );
}

Widget _wrap(HookEnvironment environment) {
  return ProviderScope(
    overrides: [
      hookEnvironmentStatusProvider.overrideWith(
        () => _FakeHookEnvironmentStatus(environment),
      ),
    ],
    child: MaterialApp(
      locale: const Locale('vi'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, __) => Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => HookEngineSheet.show(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('shows SukiSU Nova details and the Xposed-free route', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(_environment()));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('SukiSU Nova'), findsOneWidget);
    expect(find.text('NyaZygisk'), findsOneWidget);
    expect(find.text('Đã có kênh không cần Xposed'), findsOneWidget);
    expect(find.text('Kiểm tra lại'), findsOneWidget);
  });

  testWidgets('tells SukiSU Nova users how to enable the Frida module', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        _environment(
          zygiskProviderName: 'NyaZygisk',
          fridaReady: false,
          engine: HookEngine.none,
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(
      find.text('KernelSU / SukiSU: dùng kênh Frida, không cần Xposed'),
      findsOneWidget,
    );
    expect(
      find.text('Chưa có kênh hook nào. Hãy làm theo các bước bên dưới.'),
      findsOneWidget,
    );
  });

  testWidgets('reports the Xposed channel when a framework is connected', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        _environment(
          xposedActive: true,
          frameworkName: 'LSPosed',
          engine: HookEngine.xposed,
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('LSPosed'), findsOneWidget);
    expect(
      find.text(
        'Kênh Xposed đang hoạt động: script Xposed, quick functions và AI Reverse dùng được.',
      ),
      findsOneWidget,
    );
    expect(find.text('Đã có kênh không cần Xposed'), findsNothing);
  });

  testWidgets('explains an installed framework that is not enabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        _environment(
          rootManagerId: 'kernelsu-family',
          rootManagerName: 'KernelSU / SukiSU',
          zygiskProviderName: 'Zygisk',
          fridaReady: false,
          engine: HookEngine.none,
          xposedManagerInstalled: true,
          xposedManagerName: 'Vector',
          moduleIds: const <String>['rvmm-zygisk-mount'],
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Đã cài Vector nhưng module chưa bật'), findsOneWidget);
    expect(
      find.text('Đã cài Vector nhưng module JsxposedX chưa được bật'),
      findsOneWidget,
    );
    expect(find.text('Module đã cài (1)'), findsOneWidget);
  });

  testWidgets('warns when only a foreign Frida module is installed', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        _environment(
          fridaReady: false,
          engine: HookEngine.none,
          moduleIds: const <String>['zygisk-frida', 'zygisk_next'],
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(
      find.text('Chỉ có module Frida khác, cần jsxposedx-frida'),
      findsOneWidget,
    );
    expect(find.text('Phát hiện module Frida khác'), findsOneWidget);
  });
}
