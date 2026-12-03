import 'package:JsxposedX/core/models/hook_environment.dart';
import 'package:JsxposedX/generated/status_management.g.dart';
import 'package:flutter_test/flutter_test.dart';

HookEnvironmentData _data({
  bool rooted = true,
  String rootManagerId = 'sukisu-nova',
  String rootManagerName = 'SukiSU Nova',
  String zygiskProviderId = 'nya',
  String zygiskProviderName = 'NyaZygisk',
  bool xposedActive = false,
  String xposedFrameworkName = '',
  String xposedFrameworkVersion = '',
  bool fridaInstalled = true,
  bool fridaReady = true,
  String hookEngine = 'frida',
}) {
  return HookEnvironmentData(
    rooted: rooted,
    rootManagerId: rootManagerId,
    rootManagerName: rootManagerName,
    zygiskProviderId: zygiskProviderId,
    zygiskProviderName: zygiskProviderName,
    xposedActive: xposedActive,
    xposedFrameworkName: xposedFrameworkName,
    xposedFrameworkVersion: xposedFrameworkVersion,
    fridaInstalled: fridaInstalled,
    fridaReady: fridaReady,
    hookEngine: hookEngine,
  );
}

void main() {
  group('HookEnvironment.fromNative', () {
    test('maps the frida channel on SukiSU Nova', () {
      final environment = HookEnvironment.fromNative(_data());

      expect(environment.engine, HookEngine.frida);
      expect(environment.hasFridaHooks, isTrue);
      expect(environment.hasXposedHooks, isFalse);
      expect(environment.hasAnyHook, isTrue);
      expect(environment.isSukiSu, isTrue);
      expect(environment.isKernelSuFamily, isTrue);
      expect(environment.frameworkLabel, isNull);
    });

    test('maps the xposed channel and exposes the framework label', () {
      final environment = HookEnvironment.fromNative(
        _data(
          xposedActive: true,
          xposedFrameworkName: 'LSPosed',
          xposedFrameworkVersion: '1.9.3',
          hookEngine: 'xposed',
        ),
      );

      expect(environment.engine, HookEngine.xposed);
      expect(environment.hasXposedHooks, isTrue);
      expect(environment.frameworkLabel, 'LSPosed 1.9.3');
    });

    test('falls back to libxposed when the framework name is empty', () {
      final environment = HookEnvironment.fromNative(
        _data(xposedActive: true, hookEngine: 'xposed'),
      );

      expect(environment.frameworkLabel, 'libxposed');
    });

    test('reports no channel when nothing is available', () {
      final environment = HookEnvironment.fromNative(
        _data(
          rooted: false,
          rootManagerId: 'none',
          rootManagerName: '',
          zygiskProviderId: 'none',
          zygiskProviderName: '',
          fridaInstalled: false,
          fridaReady: false,
          hookEngine: 'none',
        ),
      );

      expect(environment.engine, HookEngine.none);
      expect(environment.hasAnyHook, isFalse);
      expect(environment.isKernelSuFamily, isFalse);
      expect(environment, isNot(HookEnvironment.unknown));
    });

    test('unknown engines degrade to none', () {
      final environment = HookEnvironment.fromNative(
        _data(hookEngine: 'something-new'),
      );

      expect(environment.engine, HookEngine.none);
    });
  });

  test('installed but not ready frida does not count as a channel', () {
    final environment = HookEnvironment.fromNative(
      _data(fridaInstalled: true, fridaReady: false, hookEngine: 'none'),
    );

    expect(environment.fridaInstalled, isTrue);
    expect(environment.hasFridaHooks, isFalse);
    expect(environment.hasAnyHook, isFalse);
  });
}
