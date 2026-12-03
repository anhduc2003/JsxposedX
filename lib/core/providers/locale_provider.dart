import 'dart:ui' show PlatformDispatcher;

import 'package:JsxposedX/core/providers/pinia_provider.dart';
import 'package:JsxposedX/l10n/app_locale.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'locale_provider.g.dart';

/// 语言设置 Provider
/// 管理应用的当前语言，支持本地存储
@riverpod
class LocaleNotifier extends _$LocaleNotifier {
  late final storage = ref.read(piniaStorageLocalProvider);

  static const String _languageCodeKey = 'language_code';

  @override
  Locale build() {
    // 异步加载保存的语言设置，不阻塞初始化
    // 使用 Future.microtask 延迟执行，避免在 build 期间修改状态
    Future.microtask(() => loadLocale());
    return _localeOf(AppLocale.chinese); // 默认中文
  }

  static Locale _localeOf(String code) {
    switch (code) {
      case AppLocale.english:
        return const Locale('en', 'US');
      case AppLocale.vietnamese:
        return const Locale('vi', 'VN');
      default:
        return const Locale('zh', 'CN');
    }
  }

  Future<void> loadLocale() async {
    final code = await _loadLanguageCode();
    _apply(code);
    debugPrint('Loaded locale: $code');
  }

  /// 从本地存储读取语言代码。
  ///
  /// 旧版本只保存 `zh` 布尔值，这里做一次性兼容读取，避免升级后语言被重置。
  Future<String> _loadLanguageCode() async {
    final stored = await storage.getString(_languageCodeKey);
    if (stored.isNotEmpty) {
      return AppLocale.normalize(stored);
    }
    if (await storage.contains('zh')) {
      final legacyIsChinese = await storage.getBool('zh', defaultValue: true);
      return legacyIsChinese ? AppLocale.chinese : AppLocale.english;
    }
    // 首次启动跟随系统语言，系统语言不在支持列表时回落中文。
    return AppLocale.normalize(PlatformDispatcher.instance.locale.languageCode);
  }

  /// 同步全局语言（供无 BuildContext 的领域层使用）并持久化。
  void _apply(String code) {
    final normalized = AppLocale.normalize(code);
    AppLocale.set(normalized);
    state = _localeOf(normalized);
  }

  /// 切换语言，[code] 取值见 [AppLocale.supportedCodes]。
  Future<void> setLanguage(String code) async {
    _apply(code); // 先立即更新 UI
    await storage.setString(_languageCodeKey, AppLocale.code); // 异步保存
  }

  /// 切换到中文
  Future<void> setZh() => setLanguage(AppLocale.chinese);

  /// 切换到英文
  Future<void> setEn() => setLanguage(AppLocale.english);

  /// 切换到越南语
  Future<void> setVi() => setLanguage(AppLocale.vietnamese);

  /// 按 中文 → English → Tiếng Việt 的顺序轮换语言。
  void toggleLanguage() {
    // 立即返回，不阻塞当前帧
    SchedulerBinding.instance.addPostFrameCallback((_) {
      final current = AppLocale.supportedCodes.indexOf(state.languageCode);
      final next =
          AppLocale.supportedCodes[(current + 1) % AppLocale.supportedCodes.length];
      setLanguage(next);
    });
  }

  /// 获取当前语言代码
  String get languageCode => state.languageCode;

  /// 检查是否为中文
  bool get isChinese => state.languageCode == AppLocale.chinese;

  /// 检查是否为英文
  bool get isEnglish => state.languageCode == AppLocale.english;

  /// 检查是否为越南语
  bool get isVietnamese => state.languageCode == AppLocale.vietnamese;
}
