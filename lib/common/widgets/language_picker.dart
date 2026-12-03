import 'package:JsxposedX/common/widgets/custom_dIalog.dart';
import 'package:JsxposedX/core/extensions/context_extensions.dart';
import 'package:JsxposedX/l10n/app_locale.dart';
import 'package:flutter/material.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:JsxposedX/l10n/app_text.dart';

/// 语言选择弹窗，移动端与桌面端共用。
class LanguagePicker {
  LanguagePicker._();

  static Future<void> show(
    BuildContext context, {
    required String currentCode,
    required ValueChanged<String> onSelected,
  }) {
    final scheme = context.colorScheme;
    return CustomDialog.show<void>(
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.translate_rounded, color: scheme.primary),
          SizedBox(width: 8.w),
          Text(context.l10n.language),
        ],
      ),
      hasClose: true,
      width: 0.85.sw,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final code in AppLocale.supportedCodes)
            _LanguageOption(
              code: code,
              selected: code == currentCode,
              onTap: () {
                onSelected(code);
                SmartDialog.dismiss();
              },
            ),
        ],
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.code,
    required this.selected,
    required this.onTap,
  });

  final String code;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10.r),
      child: Container(
        margin: EdgeInsets.symmetric(vertical: 4.h),
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: selected
              ? scheme.primary.withValues(alpha: 0.08)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(
            color: selected ? scheme.primary : scheme.outlineVariant,
          ),
        ),
        child: Row(
          children: [
            Text(
              _flag(code),
              style: TextStyle(fontSize: 20.sp),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocale.nativeNames[code] ?? code,
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      color: selected ? scheme.primary : scheme.onSurface,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    _description(code),
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check_circle_rounded, color: scheme.primary, size: 20.sp),
          ],
        ),
      ),
    );
  }

  static String _flag(String code) => switch (code) {
    AppLocale.chinese => '🇨🇳',
    AppLocale.english => '🇬🇧',
    AppLocale.vietnamese => '🇻🇳',
    _ => '🌐',
  };

  static String _description(String code) => switch (code) {
    AppLocale.chinese => trZh('简体中文'),
    AppLocale.english => 'English',
    AppLocale.vietnamese => 'Tiếng Việt (chuẩn)',
    _ => '',
  };
}
