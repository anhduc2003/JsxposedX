import 'package:JsxposedX/common/pages/toast.dart';
import 'package:JsxposedX/common/widgets/custom_text_field.dart';
import 'package:JsxposedX/core/enums/ai_api_type.dart';
import 'package:JsxposedX/core/extensions/context_extensions.dart';
import 'package:JsxposedX/features/ai/domain/constants/ai_provider_presets.dart';
import 'package:JsxposedX/features/ai/presentation/providers/config/ai_custom_provider_store.dart';
import 'package:JsxposedX/features/ai/presentation/widgets/ai_brand_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// AI 服务商管理页：内置预设只读，用户自定义的端点可新增、编辑、删除。
///
/// 这是「添加 API」的入口：任何 OpenAI / Anthropic 兼容端点都能保存下来，
/// 之后在配置页一键填入地址、协议与常用模型。
class AiProviderPage extends ConsumerWidget {
  const AiProviderPage({super.key});

  static Future<void> show(BuildContext context) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const AiProviderPage()),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customProviders = ref.watch(aiCustomProviderStoreProvider);
    final scheme = context.colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr('AI 服务商', 'AI providers', vi: 'Nhà cung cấp AI'),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => AiProviderEditPage.show(context),
        icon: const Icon(Icons.add_rounded),
        label: Text(context.tr('添加 API', 'Add API', vi: 'Thêm API')),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 96.h),
        children: [
          _sectionHeader(
            context,
            context.tr('我的服务商', 'My providers', vi: 'Nhà cung cấp của tôi'),
            subtitle: customProviders.isEmpty
                ? context.tr(
                    '还没有自定义端点，点右下角添加',
                    'No custom endpoint yet. Use the button below.',
                    vi: 'Chưa có endpoint tự thêm. Dùng nút bên dưới.',
                  )
                : context.tr(
                    '可编辑端点、协议与模型建议',
                    'Endpoint, protocol and model suggestions are editable',
                    vi: 'Có thể sửa endpoint, giao thức và gợi ý model',
                  ),
          ),
          if (customProviders.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 12.h),
              child: Text(
                context.tr(
                  '支持任意 OpenAI Chat Completions、OpenAI Responses 或 Anthropic Messages 兼容端点。',
                  'Works with any OpenAI Chat Completions, OpenAI Responses or Anthropic Messages compatible endpoint.',
                  vi:
                      'Hỗ trợ mọi endpoint tương thích OpenAI Chat Completions, OpenAI Responses hoặc Anthropic Messages.',
                ),
                style: TextStyle(fontSize: 12.sp, color: scheme.onSurfaceVariant),
              ),
            )
          else
            ...customProviders.map(
              (provider) => _ProviderTile(
                provider: provider,
                onEdit: () =>
                    AiProviderEditPage.show(context, provider: provider),
                onDelete: () => _confirmDelete(context, ref, provider),
              ),
            ),
          SizedBox(height: 20.h),
          _sectionHeader(
            context,
            context.tr('内置预设', 'Built-in presets', vi: 'Bộ cài sẵn'),
            subtitle: context.tr(
              '点一下复制为自定义服务商，可改地址或模型',
              'Tap to copy as a custom provider',
              vi: 'Chạm để sao chép thành nhà cung cấp tự thêm',
            ),
          ),
          ...aiProviderPresets.map(
            (preset) => _PresetTile(
              preset: preset,
              onTap: () => AiProviderEditPage.show(
                context,
                initial: preset.copyWith(id: '', custom: true),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(
    BuildContext context,
    String title, {
    required String subtitle,
  }) {
    final scheme = context.colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: 6.h, top: 4.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
              letterSpacing: 1,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            subtitle,
            style: TextStyle(fontSize: 11.sp, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    AiProviderPreset provider,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.confirmDelete),
        content: Text(
          context.tr(
            '删除 ${provider.label}？已使用该端点的配置不会被删除。',
            'Delete ${provider.label}? Configs that already use it keep working.',
            vi:
                'Xóa ${provider.label}? Các cấu hình đã dùng endpoint này vẫn giữ nguyên.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              context.l10n.delete,
              style: TextStyle(color: context.colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(aiCustomProviderStoreProvider.notifier).remove(provider.id);
  }
}

class _ProviderTile extends StatelessWidget {
  const _ProviderTile({
    required this.provider,
    required this.onEdit,
    required this.onDelete,
  });

  final AiProviderPreset provider;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.only(bottom: 8.h),
      elevation: 0,
      child: ListTile(
        onTap: onEdit,
        leading: AiBrandIcon(
          brand: AiBrand.resolve(
            apiUrl: provider.apiUrl,
            modelName: provider.models.isEmpty ? null : provider.models.first,
            name: provider.label,
          ),
          size: 22,
        ),
        title: Text(provider.label),
        subtitle: Text(
          provider.models.isEmpty
              ? provider.apiUrl
              : '${provider.apiUrl} · ${provider.models.length} model',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: IconButton(
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline_rounded),
        ),
      ),
    );
  }
}

class _PresetTile extends StatelessWidget {
  const _PresetTile({required this.preset, required this.onTap});

  final AiProviderPreset preset;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return ListTile(
      onTap: onTap,
      dense: true,
      leading: AiBrandIcon(
        brand: AiBrand.resolve(
          apiUrl: preset.apiUrl,
          modelName: preset.models.isEmpty ? null : preset.models.first,
          name: preset.label,
        ),
        size: 20,
      ),
      title: Text(preset.label, style: TextStyle(fontSize: 13.sp)),
      subtitle: Text(
        preset.apiUrl,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 11.sp, color: scheme.onSurfaceVariant),
      ),
      trailing: Icon(
        Icons.content_copy_rounded,
        size: 16.sp,
        color: scheme.onSurfaceVariant,
      ),
    );
  }
}

/// 新增 / 编辑自定义服务商。
class AiProviderEditPage extends HookConsumerWidget {
  const AiProviderEditPage({super.key, this.provider, this.initial});

  /// 编辑已有自定义服务商。
  final AiProviderPreset? provider;

  /// 从内置预设复制出的初始值（新建时使用）。
  final AiProviderPreset? initial;

  static Future<void> show(
    BuildContext context, {
    AiProviderPreset? provider,
    AiProviderPreset? initial,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => AiProviderEditPage(provider: provider, initial: initial),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final source = provider ?? initial;
    final formKey = useMemoized(GlobalKey<FormBuilderState>.new);
    final saving = useState(false);

    final initialValue = <String, dynamic>{
      'label': source?.label ?? '',
      'api': source?.apiUrl ?? '',
      'api_type': (source?.apiType ?? AiApiType.openai).name,
      'models': source?.models.join('\n') ?? '',
      'local': source?.local ?? false,
    };

    Future<void> save() async {
      final formState = formKey.currentState;
      if (formState == null || !formState.saveAndValidate()) return;
      final values = formState.value;
      final models = (values['models']?.toString() ?? '')
          .split(RegExp(r'[\n,]'))
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList(growable: false);
      final store = ref.read(aiCustomProviderStoreProvider.notifier);
      saving.value = true;
      try {
        if (provider == null) {
          await store.add(
            label: values['label']?.toString() ?? '',
            apiUrl: values['api']?.toString() ?? '',
            apiType: AiApiType.fromString(
              values['api_type']?.toString() ?? '',
            ),
            models: models,
            local: values['local'] == true,
          );
        } else {
          await store.update(
            provider!.copyWith(
              label: values['label']?.toString() ?? '',
              apiUrl: values['api']?.toString() ?? '',
              apiType: AiApiType.fromString(
                values['api_type']?.toString() ?? '',
              ),
              models: models,
              local: values['local'] == true,
            ),
          );
        }
        if (!context.mounted) return;
        Navigator.of(context).pop();
      } catch (error) {
        if (context.mounted) {
          ToastMessage.show('${context.l10n.error}: $error');
        }
      } finally {
        saving.value = false;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          provider == null
              ? context.tr('添加 AI API', 'Add AI API', vi: 'Thêm API AI')
              : context.tr('编辑服务商', 'Edit provider', vi: 'Sửa nhà cung cấp'),
        ),
        actions: [
          TextButton(
            onPressed: saving.value ? null : save,
            child: Text(context.l10n.save),
          ),
        ],
      ),
      body: FormBuilder(
        key: formKey,
        initialValue: initialValue,
        child: ListView(
          padding: EdgeInsets.all(16.w),
          children: [
            CustomTextField.formBuilder(
              name: 'label',
              labelText: context.tr('名称', 'Name', vi: 'Tên'),
              hintText: context.tr('例如 我的中转', 'e.g. My relay', vi: 'Ví dụ: relay của tôi'),
              validator: FormBuilderValidators.required(
                errorText: context.l10n.cannotBeEmpty(
                  context.tr('名称', 'Name', vi: 'Tên'),
                ),
              ),
            ),
            SizedBox(height: 14.h),
            CustomTextField.formBuilder(
              name: 'api',
              labelText: context.tr('服务地址', 'Base URL', vi: 'Địa chỉ API'),
              hintText: 'https://api.example.com/v1',
              keyboardType: TextInputType.url,
              validator: FormBuilderValidators.compose([
                FormBuilderValidators.required(
                  errorText: context.l10n.cannotBeEmpty(
                    context.tr('服务地址', 'Base URL', vi: 'Địa chỉ API'),
                  ),
                ),
                FormBuilderValidators.url(
                  errorText: context.l10n.loadFailedMessage,
                ),
              ]),
            ),
            SizedBox(height: 14.h),
            FormBuilderDropdown<String>(
              name: 'api_type',
              decoration: InputDecoration(
                labelText: context.tr('接口类型', 'Protocol', vi: 'Giao thức'),
                border: const OutlineInputBorder(),
              ),
              items: AiApiType.values
                  .map(
                    (type) => DropdownMenuItem(
                      value: type.name,
                      child: Text(type.displayName),
                    ),
                  )
                  .toList(growable: false),
            ),
            SizedBox(height: 14.h),
            CustomTextField.formBuilder(
              name: 'models',
              labelText: context.tr('模型建议', 'Suggested models', vi: 'Model gợi ý'),
              hintText: context.tr(
                '每行一个，例如 gpt-5.5',
                'One per line, e.g. gpt-5.5',
                vi: 'Mỗi dòng một model, ví dụ gpt-5.5',
              ),
              maxLines: 4,
            ),
            SizedBox(height: 8.h),
            FormBuilderSwitch(
              name: 'local',
              title: Text(
                context.tr(
                  '本地端点（无需 API Key）',
                  'Local endpoint (no API key)',
                  vi: 'Endpoint cục bộ (không cần API key)',
                ),
              ),
              subtitle: Text(
                context.tr(
                  'Ollama、LM Studio 等回环地址可开启',
                  'Enable for Ollama, LM Studio and other loopback servers',
                  vi: 'Bật cho Ollama, LM Studio và các server loopback',
                ),
                style: TextStyle(fontSize: 11.sp),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
