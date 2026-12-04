import 'package:JsxposedX/generated/status_management.g.dart';
import 'package:flutter/foundation.dart';

/// 可用的进程内 Hook 通道。
enum HookEngine {
  /// LSPosed / Vector 提供的 libxposed 通道，支持 Xposed 模块与脚本项目。
  xposed,

  /// zygisk-frida 模块提供的 Frida 通道，不需要 Xposed。
  frida,

  /// 两条通道都不可用。
  none,
}

/// 设备 Root / Zygisk / Hook 环境的只读快照。
///
/// 应用不再以「是否激活 Xposed」作为唯一门槛：SukiSU Nova 这类内置 Zygisk
/// 的方案可以直接加载 zygisk-frida 模块，因此 [hasFridaHooks] 也代表一个
/// 可用的 Hook 通道。
@immutable
class HookEnvironment {
  const HookEnvironment({
    required this.rooted,
    required this.rootManagerId,
    required this.rootManagerName,
    required this.zygiskProviderId,
    required this.zygiskProviderName,
    required this.xposedActive,
    required this.xposedFrameworkName,
    required this.xposedFrameworkVersion,
    required this.fridaInstalled,
    required this.fridaReady,
    required this.engine,
  });

  /// 桌面端或原生探测失败时的兜底值：不声称任何能力。
  static const HookEnvironment unknown = HookEnvironment(
    rooted: false,
    rootManagerId: 'unknown',
    rootManagerName: '',
    zygiskProviderId: 'unknown',
    zygiskProviderName: '',
    xposedActive: false,
    xposedFrameworkName: '',
    xposedFrameworkVersion: '',
    fridaInstalled: false,
    fridaReady: false,
    engine: HookEngine.none,
  );

  final bool rooted;
  final String rootManagerId;
  final String rootManagerName;
  final String zygiskProviderId;
  final String zygiskProviderName;
  final bool xposedActive;
  final String xposedFrameworkName;
  final String xposedFrameworkVersion;
  final bool fridaInstalled;
  final bool fridaReady;
  final HookEngine engine;

  factory HookEnvironment.fromNative(HookEnvironmentData data) {
    return HookEnvironment(
      rooted: data.rooted,
      rootManagerId: data.rootManagerId,
      rootManagerName: data.rootManagerName,
      zygiskProviderId: data.zygiskProviderId,
      zygiskProviderName: data.zygiskProviderName,
      xposedActive: data.xposedActive,
      xposedFrameworkName: data.xposedFrameworkName,
      xposedFrameworkVersion: data.xposedFrameworkVersion,
      fridaInstalled: data.fridaInstalled,
      fridaReady: data.fridaReady,
      engine: switch (data.hookEngine) {
        'xposed' => HookEngine.xposed,
        'frida' => HookEngine.frida,
        _ => HookEngine.none,
      },
    );
  }

  /// LSPosed / Vector 通道是否可用（Xposed 脚本与快捷功能依赖它）。
  bool get hasXposedHooks => xposedActive;

  /// Frida 通道是否可用（Frida 项目依赖它）。
  bool get hasFridaHooks => fridaReady;

  /// 是否存在任意可用的进程内 Hook 通道。
  bool get hasAnyHook => hasXposedHooks || hasFridaHooks;

  /// 是否运行在 SukiSU 系（Nova / Ultra）Root 方案上。
  bool get isSukiSu =>
      rootManagerId == 'sukisu-nova' || rootManagerId == 'sukisu';

  /// 是否运行在 KernelSU 系方案上（KernelSU / Next / SukiSU）。
  bool get isKernelSuFamily =>
      isSukiSu ||
      rootManagerId == 'kernelsu' ||
      rootManagerId == 'kernelsu-next' ||
      rootManagerId == 'kernelsu-family';

  /// 框架名称与版本，例如 `LSPosed 1.9.3`；未连接时返回 null。
  String? get frameworkLabel {
    if (!xposedActive) return null;
    final name = xposedFrameworkName.trim();
    final version = xposedFrameworkVersion.trim();
    if (name.isEmpty) return 'libxposed';
    return version.isEmpty ? name : '$name $version';
  }

  @override
  bool operator ==(Object other) {
    return other is HookEnvironment &&
        other.rooted == rooted &&
        other.rootManagerId == rootManagerId &&
        other.rootManagerName == rootManagerName &&
        other.zygiskProviderId == zygiskProviderId &&
        other.zygiskProviderName == zygiskProviderName &&
        other.xposedActive == xposedActive &&
        other.xposedFrameworkName == xposedFrameworkName &&
        other.xposedFrameworkVersion == xposedFrameworkVersion &&
        other.fridaInstalled == fridaInstalled &&
        other.fridaReady == fridaReady &&
        other.engine == engine;
  }

  @override
  int get hashCode => Object.hash(
    rooted,
    rootManagerId,
    rootManagerName,
    zygiskProviderId,
    zygiskProviderName,
    xposedActive,
    xposedFrameworkName,
    xposedFrameworkVersion,
    fridaInstalled,
    fridaReady,
    engine,
  );
}
