import 'dart:async';

import 'package:JsxposedX/common/widgets/loading.dart';
import 'package:JsxposedX/common/widgets/ref_error.dart';
import 'package:JsxposedX/core/extensions/context_extensions.dart';
import 'package:JsxposedX/core/models/hook_environment.dart';
import 'package:JsxposedX/core/providers/status_management_provider.dart';
import 'package:JsxposedX/core/transport/android_desktop_bridge_server.dart';
import 'package:JsxposedX/core/utils/url_helper.dart';
import 'package:JsxposedX/features/ai/presentation/pages/ai_config_page.dart';
import 'package:JsxposedX/features/ai/presentation/providers/runtime/ai_chat_runtime_provider.dart';
import 'package:JsxposedX/features/frida/presentation/providers/frida_query_provider.dart';
import 'package:JsxposedX/features/home/presentation/widgets/activation_card.dart';
import 'package:JsxposedX/features/home/presentation/widgets/hook_engine_sheet.dart';
import 'package:JsxposedX/features/home/presentation/widgets/info_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:JsxposedX/l10n/app_text.dart';

/// 首页 Tab
class HomeTab extends HookConsumerWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isRootAsync = ref.watch(isRootProvider);
    final hookEnvironmentAsync = ref.watch(hookEnvironmentStatusProvider);
    final isFridaAsync = ref.watch(isFridaProvider);
    final aiStatusAsync = ref.watch(aiChatRuntimeStatusProvider);
    final isZygiskModuleInstalledAsync = ref.watch(
      isZygiskModuleInstalledProvider,
    );
    // LSPosed service is sometimes bound a bit later than app startup.
    // Keep refreshing the environment for a short window until a channel appears.
    useEffect(() {
      Timer? timer;
      var attempts = 0;
      timer = Timer.periodic(const Duration(seconds: 2), (_) {
        final current = ref.read(hookEnvironmentStatusProvider);
        if ((current.value?.hasAnyHook ?? false) || attempts >= 6) {
          timer?.cancel();
          return;
        }
        attempts += 1;
        if (!current.isLoading) {
          ref.invalidate(hookEnvironmentStatusProvider);
        }
      });
      return () => timer?.cancel();
    }, const []);

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(0, 8.h, 0, 24.h),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              _titleArea(context, hasAi: aiStatusAsync.value ?? false),
              SizedBox(height: 8.h),
              // 点 AI 卡片直接进入配置页：这里是添加 API / 切换模型的最短路径。
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => AiConfigPage.show(context),
                child: aiStatusAsync.when(
                  data: (isOnline) =>
                      ActivationCard.ai(isActivated: isOnline, title: 'AI'),
                  error: (e, s) =>
                      ActivationCard.ai(isActivated: false, title: 'AI'),
                  loading: () => const Loading(),
                ),
              ),
              SizedBox(height: 8.h),
              isRootAsync.when(
                data: (isRoot) =>
                    ActivationCard(isActivated: isRoot, title: 'Root'),
                error: (error, stack) =>
                    RefError(onRetry: () => ref.invalidate(isRootProvider)),
                loading: () => const Loading(),
              ),
              SizedBox(height: 8.h),
              hookEnvironmentAsync.when(
                data: (environment) => GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => HookEngineSheet.show(context),
                  child: ActivationCard(
                    isActivated: environment.hasAnyHook,
                    title: 'Hook',
                    subTitle: _hookChannelLabel(environment),
                  ),
                ),
                error: (error, stack) => RefError(
                  onRetry: () =>
                      ref.invalidate(hookEnvironmentStatusProvider),
                ),
                loading: () => const Loading(),
              ),
              SizedBox(height: 8.h),
              isFridaAsync.when(
                data: (isFrida) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      ActivationCard(
                        isActivated: isFrida.status,
                        title: 'Frida',
                        subTitle: switch (isFrida.type) {
                          0 => context.l10n.fridaInitAbnormal,
                          1 => null,
                          -1 => context.l10n.fridaNotInstalledShort,
                          _ => context.l10n.fridaUnknown,
                        },
                      ),

                      isZygiskModuleInstalledAsync.when(
                        data: (isZygiskModuleInstalled) {
                          if (isZygiskModuleInstalled) {
                            return SizedBox();
                          } else {
                            return Padding(
                              padding: EdgeInsets.only(right: 10.w, top: 6.h),
                              child: TextButton(
                                onPressed: () => UrlHelper.openUrlInBrowser(
                                  url:
                                      "https://www.yuque.com/ababa-haoqq/hake3e/ts43ti2b0a0n52cw?singleDoc",
                                ),
                                child: Text(
                                  context.isChinese
                                      ? trZh("下载Magisk模块")
                                      : "Download module for Magisk",
                                ),
                              ),
                            );
                          }
                        },
                        error: (error, stack) => RefError(
                          onRetry: () =>
                              ref.invalidate(isZygiskModuleInstalledProvider),
                        ),
                        loading: () => const Loading(),
                      ),
                    ],
                  );
                },
                error: (error, stack) =>
                    RefError(onRetry: () => ref.invalidate(isFridaProvider)),
                loading: () => const Loading(),
              ),
              SizedBox(height: 8.h),
              ValueListenableBuilder<int>(
                valueListenable:
                    AndroidDesktopBridgeServer.instance.clientCount,
                builder: (context, count, _) {
                  final connected = count > 0;
                  return ActivationCard(
                    isActivated: connected,
                    title: context.l10n.homeDesktopCardTitle,
                    statusText: connected
                        ? context.l10n.desktopConnectionConnected
                        : context.l10n.desktopConnectionDisconnected,
                    statusIcon: Icons.laptop_mac_rounded,
                    accentColor: connected ? const Color(0xFF38B26D) : null,
                    subTitle: connected
                        ? context.l10n.homeDesktopCardDeviceCount(count)
                        : context.l10n.homeDesktopCardDisconnected,
                  );
                },
              ),
              SizedBox(height: 12.h),
              InfoCard(),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _titleArea(BuildContext context, {bool hasAi = false}) {
    return Padding(
      padding: EdgeInsets.fromLTRB(10.w, 8.h, 10.w, 12.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ShaderMask(
            shaderCallback: (bounds) => LinearGradient(
              colors: hasAi
                  ? [Color(0xFF70D7F9), Color(0xFFAD98FF), Color(0xFFFFB385)]
                  : [
                      context.colorScheme.primary,
                      context.colorScheme.secondary,
                    ],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ).createShader(bounds),
            child: Text(
              context.l10n.appName.toUpperCase(),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 31.sp,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 首页 Hook 卡片副标题：显示实际生效的通道与框架，而不是固定写死 Xposed。
String? _hookChannelLabel(HookEnvironment environment) {
  if (environment.hasXposedHooks) {
    return environment.frameworkLabel;
  }
  if (environment.hasFridaHooks) {
    final zygisk = environment.zygiskProviderName.trim();
    return zygisk.isEmpty ? 'Frida (Zygisk)' : 'Frida ($zygisk)';
  }
  return null;
}
