import 'package:pigeon/pigeon.dart';

@HostApi()
abstract class StatusManagementNative {
  bool isHook();

  bool isRoot();

  FridaStatusData isFrida();

  /// 探测当前设备的 Root 管理器、Zygisk 提供者与可用的 Hook 通道。
  ///
  /// 需要读取 /data/adb，因此是异步的；没有 Root 时只返回包名可判断的信息。
  /// [forceRefresh] 为 true 时跳过 Root / 模块列表缓存（用户手动「重新检测」）。
  @async
  HookEnvironmentData getHookEnvironment(bool forceRefresh);
}

class FridaStatusData {
  bool status;
  int type;

  FridaStatusData({
    required this.status,
    required this.type,
  });
}

/// Root 方案、Zygisk 提供者与 Hook 通道的快照。
///
/// [hookEngine] 取值 `xposed`、`frida` 或 `none`：
/// LSPosed/Vector 提供 Xposed 通道，zygisk-frida 模块提供无需 Xposed 的
/// 进程内 Frida 通道（SukiSU Nova 的 NyaZygisk 可直接加载该模块）。
class HookEnvironmentData {
  /// 是否已获得 Root 权限。
  final bool rooted;

  /// 稳定的 Root 管理器标识：magisk / kernelsu / kernelsu-next / sukisu /
  /// sukisu-nova / apatch / kernelsu-family / unknown / none。
  final String rootManagerId;

  /// Root 管理器展示名称，未知时为通用描述。
  final String rootManagerName;

  /// 稳定的 Zygisk 提供者标识：nya / zygisk-next / rezygisk / neozygisk /
  /// magisk / unknown / none。
  final String zygiskProviderId;

  /// Zygisk 提供者展示名称。
  final String zygiskProviderName;

  /// libxposed 服务是否已连接（LSPosed / Vector 等框架）。
  final bool xposedActive;

  /// 框架名称，来自 libxposed 服务；未连接时为空字符串。
  final String xposedFrameworkName;

  /// 框架版本，来自 libxposed 服务；未连接时为空字符串。
  final String xposedFrameworkVersion;

  /// zygisk-frida 模块是否已安装。
  final bool fridaInstalled;

  /// zygisk-frida 模块是否已就绪（已写入目标配置）。
  final bool fridaReady;

  /// 当前可用的 Hook 通道：xposed / frida / none。
  final String hookEngine;

  HookEnvironmentData({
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
    required this.hookEngine,
  });
}
