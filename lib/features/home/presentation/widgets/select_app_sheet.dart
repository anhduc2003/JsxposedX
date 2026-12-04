import 'dart:async';

import 'package:JsxposedX/common/widgets/app_bottom_sheet.dart';
import 'package:JsxposedX/common/widgets/custom_text_field.dart';
import 'package:JsxposedX/common/widgets/loading.dart';
import 'package:JsxposedX/core/extensions/context_extensions.dart';
import 'package:JsxposedX/core/models/app_info.dart';
import 'package:JsxposedX/features/app/data/models/app_info_dto.dart';
import 'package:JsxposedX/features/app/presentation/providers/app_query_provider.dart';
import 'package:JsxposedX/features/app/presentation/widgets/app_item.dart';
import 'package:JsxposedX/generated/lsposed.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class SelectAppSheet extends HookConsumerWidget {
  final ValueChanged<AppInfo>? onSelected;
  final bool addToLSPosedScope;

  const SelectAppSheet({
    super.key,
    this.onSelected,
    this.addToLSPosedScope = false,
  });

  static void show(
    BuildContext context, {
    ValueChanged<AppInfo>? onSelected,
    bool addToLSPosedScope = false,
  }) {
    AppBottomSheet.show(
      context: context,
      title: context.l10n.selectApp,
      child: SelectAppSheet(
        onSelected: onSelected,
        addToLSPosedScope: addToLSPosedScope,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final searchQuery = useState("");
    final showSystemApps = useState(false);

    // 聚合显示的应用列表
    final displayedApps = useState<List<AppInfoDto>>([]);
    final totalCount = useState(0);
    final isLoading = useState(false);
    final currentOffset = useState(0);
    final loadError = useState<Object?>(null);
    const pageSize = 15;

    // 定时器用于搜索防抖
    final searchDebounce = useRef<Timer?>(null);

    // 初始化加载与重置
    Future<void> loadNextPage({bool reset = false}) async {
      if (isLoading.value) return;
      if (!reset &&
          displayedApps.value.length >= totalCount.value &&
          totalCount.value > 0) {
        return;
      }

      isLoading.value = true;
      loadError.value = null;
      final repo = ref.read(appQueryRepositoryProvider);
      final currentQuery = searchQuery.value;

      try {
        if (reset) {
          displayedApps.value = [];
          currentOffset.value = 0;
          totalCount.value = await repo.getAppCount(
            includeSystemApps: showSystemApps.value,
            query: currentQuery,
          );
        }

        final newBatch = await repo.getInstalledApps(
          includeSystemApps: showSystemApps.value,
          offset: currentOffset.value,
          limit: pageSize,
          query: currentQuery,
        );

        // 如果请求还没回来搜索词就变了，则丢弃这批结果，防止竞态
        if (currentQuery != searchQuery.value) return;

        displayedApps.value = [...displayedApps.value, ...newBatch];
        currentOffset.value += newBatch.length;
        if (newBatch.isEmpty) totalCount.value = displayedApps.value.length;
      } catch (error, stackTrace) {
        // 原生查询失败时必须把错误抛到界面上，否则加载状态会永远停住
        debugPrint('[SelectApp] 获取应用列表失败: $error');
        debugPrint('[SelectApp] $stackTrace');
        loadError.value = error;
      } finally {
        isLoading.value = false;
      }
    }

    // 监控系统应用开关变化
    useEffect(() {
      loadNextPage(reset: true);
      return null;
    }, [showSystemApps.value]);

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
          child: Column(
            children: [
              CustomTextField(
                name: "search",
                hintText: context.l10n.searchAppsPlaceholder,
                prefixIcon: const Icon(Icons.search),
                onChanged: (value) {
                  final val = value ?? "";
                  searchQuery.value = val;

                  // 防抖逻辑：停止输入 500ms 后才触发原生搜索
                  searchDebounce.value?.cancel();
                  searchDebounce.value = Timer(
                    const Duration(milliseconds: 500),
                    () {
                      loadNextPage(reset: true);
                    },
                  );
                },
              ),
              SizedBox(height: 8.h),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Text(
                      context.l10n.loadedCount(
                        displayedApps.value.length,
                        totalCount.value,
                      ),
                      style: TextStyle(
                        fontSize: 10.sp,
                        color: context.colorScheme.primary,
                      ),
                    ),
                    SizedBox(width: 16.w),
                    Text(
                      context.l10n.showSystemApps,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Transform.scale(
                      scale: 0.8,
                      child: Switch(
                        value: showSystemApps.value,
                        onChanged: (val) => showSystemApps.value = val,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: loadError.value != null
              ? _LoadError(
                  error: loadError.value!,
                  onRetry: () => loadNextPage(reset: true),
                )
              : displayedApps.value.isEmpty && !isLoading.value
              ? _EmptyResult()
              : NotificationListener<ScrollNotification>(
                  onNotification: (scrollInfo) {
                    if (scrollInfo.metrics.pixels >=
                        scrollInfo.metrics.maxScrollExtent - 100) {
                      loadNextPage();
                    }
                    return true;
                  },
                  child: ListView.builder(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    itemCount:
                        displayedApps.value.length + (isLoading.value ? 1 : 0),
                    addAutomaticKeepAlives: false,
                    addRepaintBoundaries: true,
                    cacheExtent: 100,
                    itemBuilder: (context, index) {
                      if (index < displayedApps.value.length) {
                        final appDto = displayedApps.value[index];
                        return AppItem(
                          app: appDto.toEntity(),
                          onSelected: addToLSPosedScope
                              ? (app) => _handleLSPosedScopeAdd(context, app)
                              : onSelected,
                        );
                      }
                      return const Loading();
                    },
                  ),
                ),
        ),
      ],
    );
  }

  /// 添加应用到 LSPosed scope，并在完成后回调 [onSelected]。
  ///
  /// scope 申请只是锦上添花：设备上没有 LSPosed（例如只用 SukiSU Nova 的
  /// Zygisk + Frida）时仍然要创建项目，否则用户会在选应用这一步被卡住。
  Future<void> _handleLSPosedScopeAdd(BuildContext context, AppInfo app) async {
    final lsposedApi = LSPosedNative();
    try {
      final isAvailable = await lsposedApi.isLSPosedAvailable();
      if (!isAvailable) {
        // 没有 Xposed 通道是正常环境，不是错误；项目照常创建。
        debugPrint('[LSPosed] not available, creating project without scope');
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.lsposedAddingScope(app.name))),
          );
        }
        final result = await lsposedApi.addModuleScope(app.packageName, 0);
        if (context.mounted && result) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                context.l10n.lsposedScopeRequestedCheckNotification(app.name),
              ),
              backgroundColor: Colors.orange,
              duration: const Duration(seconds: 3),
            ),
          );
          Navigator.of(context).pop();
        }
      }
    } catch (e) {
      // 服务异常同样不应阻断项目创建。
      debugPrint('[LSPosed] scope request failed: $e');
    }

    onSelected?.call(app);
  }
}

class _LoadError extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;

  const _LoadError({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 48.sp,
              color: context.colorScheme.error,
            ),
            SizedBox(height: 12.h),
            Text(
              context.l10n.loadFailedMessage,
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 4.h),
            Text(
              '$error',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.sp,
                color: context.colorScheme.outline,
              ),
            ),
            SizedBox(height: 12.h),
            OutlinedButton(
              onPressed: onRetry,
              child: Text(context.l10n.retry),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyResult extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.search_off,
            size: 48.sp,
            color: context.colorScheme.outline,
          ),
          SizedBox(height: 16.h),
          Text(context.l10n.noRelatedApps),
        ],
      ),
    );
  }
}
