import 'dart:async';
import 'dart:ui';

import 'package:JsxposedX/l10n/app_locale.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// PC 端语言设置
///
/// 默认跟随系统语言，用户手动切换后持久化到 shared_preferences。
final desktopLocaleProvider = NotifierProvider<DesktopLocaleNotifier, Locale>(
  DesktopLocaleNotifier.new,
);

class DesktopLocaleNotifier extends Notifier<Locale> {
  static const _prefsKey = 'desktop_locale';

  final _prefs = SharedPreferencesAsync();

  @override
  Locale build() {
    // 异步恢复已保存的语言，不阻塞初始化
    Future.microtask(_restore);
    // 默认跟随系统语言
    final system = AppLocale.normalize(
      PlatformDispatcher.instance.locale.languageCode,
    );
    AppLocale.set(system);
    return Locale(system);
  }

  Future<void> _restore() async {
    final saved = await _prefs.getString(_prefsKey);
    if (saved == null) return;
    _apply(saved);
  }

  void _apply(String code) {
    final normalized = AppLocale.normalize(code);
    AppLocale.set(normalized);
    state = Locale(normalized);
  }

  /// 切换语言并持久化，[code] 取值见 [AppLocale.supportedCodes]。
  void setLanguage(String code) {
    _apply(code);
    unawaited(_prefs.setString(_prefsKey, state.languageCode));
  }

  /// 按 中文 → English → Tiếng Việt 轮换并持久化
  void toggle() {
    final current = AppLocale.supportedCodes.indexOf(state.languageCode);
    final next = AppLocale.supportedCodes[
        (current + 1) % AppLocale.supportedCodes.length];
    setLanguage(next);
  }
}
