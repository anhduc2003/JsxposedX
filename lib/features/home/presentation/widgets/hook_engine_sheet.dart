import 'package:JsxposedX/common/widgets/app_bottom_sheet.dart';
import 'package:JsxposedX/common/widgets/loading.dart';
import 'package:JsxposedX/core/extensions/context_extensions.dart';
import 'package:JsxposedX/core/models/hook_environment.dart';
import 'package:JsxposedX/core/providers/status_management_provider.dart';
import 'package:JsxposedX/core/utils/procedure_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Hook 环境说明面板：展示实际探测到的 Root 方案、Zygisk 提供者与可用通道，
/// 并给出 SukiSU Nova 上「无需 Xposed」与「启用 Xposed」两条路径。
class HookEngineSheet {
  const HookEngineSheet._();

  static Future<void> show(BuildContext context) {
    return AppBottomSheet.show(
      context: context,
      title: context.tr('Hook 环境', 'Hook environment', vi: 'Môi trường hook'),
      child: const _HookEngineSheetBody(),
    );
  }
}

class _HookEngineSheetBody extends ConsumerWidget {
  const _HookEngineSheetBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final environmentAsync = ref.watch(hookEnvironmentStatusProvider);
    return environmentAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: Loading()),
      ),
      error: (error, stack) => Padding(
        padding: EdgeInsets.symmetric(vertical: 16.h),
        child: Text('$error'),
      ),
      // 内容较长，小屏或横屏时允许滚动，避免底部面板溢出。
      data: (environment) => SingleChildScrollView(
        child: _HookEngineContent(environment: environment),
      ),
    );
  }
}

class _HookEngineContent extends ConsumerWidget {
  const _HookEngineContent({required this.environment});

  final HookEnvironment environment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = context.colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StatusRow(
          label: context.tr('Root', 'Root', vi: 'Root'),
          value: environment.rooted
              ? (environment.rootManagerName.isNotEmpty
                    ? environment.rootManagerName
                    : context.tr('已获取', 'Granted', vi: 'Đã cấp'))
              : context.tr('未获取', 'Not granted', vi: 'Chưa cấp'),
          active: environment.rooted,
        ),
        _StatusRow(
          label: 'Zygisk',
          value: environment.zygiskProviderName.isNotEmpty
              ? environment.zygiskProviderName
              : context.tr('未检测到', 'Not detected', vi: 'Không phát hiện'),
          active: environment.zygiskProviderId != 'none',
        ),
        _StatusRow(
          label: 'Xposed',
          value: environment.hasXposedHooks
              ? (environment.frameworkLabel ?? 'Xposed')
              : environment.xposedInstalledButInactive
              ? context.tr(
                  '已安装 ${environment.xposedManagerName}，但模块未启用',
                  '${environment.xposedManagerName} installed, module not enabled',
                  vi:
                      'Đã cài ${environment.xposedManagerName} nhưng module chưa bật',
                )
              : context.tr(
                  '未安装框架',
                  'No framework installed',
                  vi: 'Chưa cài framework',
                ),
          active: environment.hasXposedHooks,
        ),
        _StatusRow(
          label: 'Frida',
          value: environment.fridaReady
              ? context.tr('模块就绪', 'Module ready', vi: 'Module sẵn sàng')
              : environment.fridaInstalled
              ? context.tr(
                  '已安装未就绪',
                  'Installed, not ready',
                  vi: 'Đã cài, chưa sẵn sàng',
                )
              : environment.hasForeignFridaModule
              ? context.tr(
                  '只有其它 Frida 模块，需要 jsxposedx-frida',
                  'Other Frida module found, jsxposedx-frida required',
                  vi: 'Chỉ có module Frida khác, cần jsxposedx-frida',
                )
              : context.tr(
                  '未安装 jsxposedx-frida',
                  'jsxposedx-frida missing',
                  vi: 'Chưa có jsxposedx-frida',
                ),
          active: environment.fridaReady,
        ),
        SizedBox(height: 12.h),
        Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
          decoration: BoxDecoration(
            color: scheme.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Text(
            _engineSummary(context, environment),
            style: TextStyle(fontSize: 12.sp, color: scheme.onSurfaceVariant),
          ),
        ),
        if (environment.rootManagerPackage.isNotEmpty ||
            environment.xposedManagerPackage.isNotEmpty) ...[
          SizedBox(height: 12.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 6.h,
            children: [
              if (environment.rootManagerPackage.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () =>
                      ProcedureUtils.openApp(environment.rootManagerPackage),
                  icon: const Icon(Icons.shield_outlined, size: 16),
                  label: Text(
                    environment.rootManagerName.isEmpty
                        ? context.tr('打开 Root 管理器', 'Open root manager', vi: 'Mở quản lý Root')
                        : context.tr(
                            '打开 ${environment.rootManagerName}',
                            'Open ${environment.rootManagerName}',
                            vi: 'Mở ${environment.rootManagerName}',
                          ),
                  ),
                ),
              if (environment.xposedManagerPackage.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () =>
                      ProcedureUtils.openApp(environment.xposedManagerPackage),
                  icon: const Icon(Icons.extension_outlined, size: 16),
                  label: Text(
                    context.tr(
                      '打开 ${environment.xposedManagerName}',
                      'Open ${environment.xposedManagerName}',
                      vi: 'Mở ${environment.xposedManagerName}',
                    ),
                  ),
                ),
            ],
          ),
        ],
        SizedBox(height: 16.h),
        ..._guidance(context, environment),
        if (environment.moduleIds.isNotEmpty) ...[
          SizedBox(height: 4.h),
          _InstalledModules(moduleIds: environment.moduleIds),
        ],
        SizedBox(height: 8.h),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () async {
              await ref.read(hookEnvironmentStatusProvider.notifier).refresh();
              ref.invalidate(isHookProvider);
              ref.invalidate(isFridaProvider);
            },
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(context.tr('重新检测', 'Re-check', vi: 'Kiểm tra lại')),
          ),
        ),
      ],
    );
  }

  String _engineSummary(BuildContext context, HookEnvironment environment) {
    switch (environment.engine) {
      case HookEngine.xposed:
        return context.tr(
          'Xposed 通道可用：Xposed 脚本、快捷功能与 AI 逆向均可用。',
          'Xposed channel is active: Xposed scripts, quick functions and AI reverse work.',
          vi:
              'Kênh Xposed đang hoạt động: script Xposed, quick functions và AI Reverse dùng được.',
        );
      case HookEngine.frida:
        return context.tr(
          'Frida 通道可用：不需要 Xposed 即可使用 Frida 项目；Xposed 脚本仍需 LSPosed/Vector。',
          'Frida channel is active: Frida projects work without Xposed; Xposed scripts still need LSPosed/Vector.',
          vi:
              'Kênh Frida đang hoạt động: dự án Frida chạy được mà không cần Xposed; script Xposed vẫn cần LSPosed/Vector.',
        );
      case HookEngine.none:
        return context.tr(
          '尚未检测到可用的 Hook 通道，请按下方步骤启用。',
          'No hook channel yet. Follow the steps below to enable one.',
          vi: 'Chưa có kênh hook nào. Hãy làm theo các bước bên dưới.',
        );
    }
  }

  List<Widget> _guidance(BuildContext context, HookEnvironment environment) {
    final scheme = context.colorScheme;
    final items = <Widget>[];

    void addStep(String title, String body) {
      items.add(
        Padding(
          padding: EdgeInsets.only(bottom: 10.h),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.chevron_right_rounded, size: 16.sp, color: scheme.primary),
              SizedBox(width: 4.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 12.5.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      body,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: scheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (!environment.rooted) {
      addStep(
        context.tr('先获取 Root', 'Root the device first', vi: 'Cần Root trước'),
        context.tr(
          'SukiSU Nova、Magisk、KernelSU 或 APatch 任选其一，授予本应用 Root 权限。',
          'Use SukiSU Nova, Magisk, KernelSU or APatch and grant this app root.',
          vi:
              'Dùng SukiSU Nova, Magisk, KernelSU hoặc APatch và cấp quyền root cho ứng dụng.',
        ),
      );
      return items;
    }

    if (environment.xposedInstalledButInactive) {
      addStep(
        context.tr(
          '已安装 ${environment.xposedManagerName}，但模块没有启用',
          '${environment.xposedManagerName} is installed but the module is disabled',
          vi:
              'Đã cài ${environment.xposedManagerName} nhưng module JsxposedX chưa được bật',
        ),
        context.tr(
          '打开 ${environment.xposedManagerName} → 模块 → 启用 JsxposedX → 勾选目标应用 → 重启手机（或重启目标应用）。只有启用后本页的 Xposed 才会变成已连接。',
          'Open ${environment.xposedManagerName} → Modules → enable JsxposedX → tick the target apps → reboot (or restart the target app). Xposed only shows as connected after the module is enabled.',
          vi:
              'Mở ${environment.xposedManagerName} → Modules → bật JsxposedX → chọn ứng dụng mục tiêu → khởi động lại máy (hoặc khởi động lại ứng dụng đích). Chỉ sau khi bật, mục Xposed ở đây mới chuyển sang đã kết nối.',
        ),
      );
    }

    if (environment.isKernelSuFamily && !environment.hasFridaHooks) {
      addStep(
        context.tr(
          'KernelSU / SukiSU：改用无需 Xposed 的 Frida 通道',
          'KernelSU / SukiSU: use the Frida channel without Xposed',
          vi: 'KernelSU / SukiSU: dùng kênh Frida, không cần Xposed',
        ),
        context.tr(
          '确认 Zygisk 已启用，刷入 jsxposedx-frida 模块并重启，再回到「Frida 项目」。其它 Frida 模块（如 ZygiskFrida）不会被本应用使用。',
          'Make sure Zygisk is enabled, flash the jsxposedx-frida module, reboot, then open Frida Project. Other Frida modules (such as ZygiskFrida) are not used by this app.',
          vi:
              'Chắc chắn Zygisk đang bật, cài module jsxposedx-frida rồi khởi động lại, sau đó mở "Dự án Frida". Các module Frida khác (như ZygiskFrida) không được ứng dụng này dùng.',
        ),
      );
    }

    if (environment.hasForeignFridaModule) {
      addStep(
        context.tr(
          '检测到其它 Frida 模块',
          'A different Frida module was detected',
          vi: 'Phát hiện module Frida khác',
        ),
        context.tr(
          '本应用的 Frida 通道只读取 /data/adb/modules/jsxposedx-frida。请安装该模块（或先移除同名冲突模块）后重启。',
          'This app only reads /data/adb/modules/jsxposedx-frida. Install that module (and remove conflicting ones) then reboot.',
          vi:
              'Kênh Frida của ứng dụng chỉ đọc /data/adb/modules/jsxposedx-frida. Hãy cài đúng module đó (và gỡ module trùng) rồi khởi động lại.',
        ),
      );
    }

    if (!environment.hasXposedHooks) {
      addStep(
        context.tr(
          '需要 Xposed 脚本时再安装 Vector',
          'Install Vector only when you need Xposed scripts',
          vi: 'Chỉ cài Vector khi cần script Xposed',
        ),
        context.tr(
          '把 Vector（LSPosed 分支）ZIP 作为模块刷入 → 重启 → 在 Vector 中启用 JsxposedX 并勾选目标应用。KernelSU 系方案可先装 Zygisk 提供者（SukiSU Nova 自带 NyaZygisk）。',
          'Flash the Vector (LSPosed fork) ZIP as a module, reboot, then enable JsxposedX in Vector and tick the target apps. KernelSU-based setups need a Zygisk provider first (SukiSU Nova bundles NyaZygisk).',
          vi:
              'Flash ZIP Vector (bản fork của LSPosed) như một module, khởi động lại, rồi bật JsxposedX trong Vector và chọn ứng dụng mục tiêu. Các bản KernelSU cần có Zygisk (SukiSU Nova đã tích hợp NyaZygisk).',
        ),
      );
    }

    // Xposed 已生效时无需再强调 Frida 通道；仅在「没有 Xposed」时提示。
    if (environment.hasFridaHooks && !environment.hasXposedHooks) {
      addStep(
        context.tr('已具备无需 Xposed 的通道', 'Xposed-free channel available', vi: 'Đã có kênh không cần Xposed'),
        context.tr(
          '打开任意项目 → 选择「Frida 项目」即可编写并运行 Frida 脚本。',
          'Open any project and pick "Frida Project" to write and run Frida scripts.',
          vi: 'Mở một dự án bất kỳ và chọn "Dự án Frida" để viết và chạy script Frida.',
        ),
      );
    }

    return items;
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.label,
    required this.value,
    required this.active,
  });

  final String label;
  final String value;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final color = active ? const Color(0xFF34C759) : scheme.outline;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Row(
        children: [
          Container(
            width: 8.w,
            height: 8.w,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          SizedBox(width: 10.w),
          SizedBox(
            width: 72.w,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5.sp,
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(fontSize: 12.5.sp, color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}


/// 已安装模块列表：排查「模块到底装没装」最直接的信息。
class _InstalledModules extends StatefulWidget {
  const _InstalledModules({required this.moduleIds});

  final List<String> moduleIds;

  @override
  State<_InstalledModules> createState() => _InstalledModulesState();
}

class _InstalledModulesState extends State<_InstalledModules> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 6.h),
            child: Row(
              children: [
                Icon(
                  _expanded
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  size: 18.sp,
                  color: scheme.onSurfaceVariant,
                ),
                SizedBox(width: 4.w),
                Text(
                  context.tr(
                    '已安装模块（${widget.moduleIds.length}）',
                    'Installed modules (${widget.moduleIds.length})',
                    vi: 'Module đã cài (${widget.moduleIds.length})',
                  ),
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_expanded)
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Text(
              widget.moduleIds.join('\n'),
              style: TextStyle(
                fontSize: 11.sp,
                fontFamily: 'monospace',
                height: 1.4,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}
