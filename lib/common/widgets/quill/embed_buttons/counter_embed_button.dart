import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:JsxposedX/common/widgets/custom_text_field.dart';
import 'package:JsxposedX/common/widgets/quill/embed_buttons/quill_embed.dart';
import 'package:JsxposedX/l10n/app_text.dart';

/// 动画计数器嵌入按钮
class CounterEmbedButton extends QuillEmbed {
  @override
  String get embedKey => 'counter';

  @override
  Widget buttonWidget(BuildContext context) => Text(trZh('计数'));

  @override
  String dialogTitle(BuildContext context) => trZh('配置动画计数器');

  @override
  Widget buildFormContent(
    BuildContext context,
    GlobalKey<FormBuilderState> formKey,
  ) {
    return FormBuilder(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CustomTextField.formBuilder(
            name: 'value',
            labelText: trZh('目标数值'),
            keyboardType: TextInputType.number,
            validator: (value) {
              if (value == null || value.isEmpty) return trZh('请输入数值');
              if (int.tryParse(value) == null) return trZh('请输入有效数字');
              return null;
            },
          ),
          const SizedBox(height: 12),
          CustomTextField.formBuilder(
            name: 'prefix',
            labelText: trZh('前缀 (可选)'),
            hintText: trZh('如: ¥'),
          ),
          const SizedBox(height: 12),
          CustomTextField.formBuilder(
            name: 'suffix',
            labelText: trZh('后缀 (可选)'),
            hintText: trZh('如: 人、次、+'),
          ),
          const SizedBox(height: 12),
          CustomTextField.formBuilder(
            name: 'label',
            labelText: trZh('标签说明 (可选)'),
            hintText: trZh('如: 用户数量'),
          ),
          const SizedBox(height: 12),
          CustomTextField.formBuilder(
            name: 'duration',
            labelText: trZh('动画时长 (毫秒)'),
            hintText: trZh('默认: 2000'),
            keyboardType: TextInputType.number,
          ),
        ],
      ),
    );
  }

  @override
  Map<String, dynamic> buildConfigFromFormData(Map<String, dynamic> formData) {
    return {
      'value': int.tryParse(formData['value']?.toString() ?? '') ?? 0,
      'prefix': formData['prefix'] ?? '',
      'suffix': formData['suffix'] ?? '',
      'label': formData['label'] ?? '',
      'duration': int.tryParse(formData['duration']?.toString() ?? '') ?? 2000,
    };
  }
}
