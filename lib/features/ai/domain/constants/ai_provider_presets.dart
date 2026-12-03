import 'package:JsxposedX/core/enums/ai_api_type.dart';

/// 服务商预设：选中后自动填充服务地址、接口类型，并给出常用模型建议。
///
/// 模型列表只是离线兜底建议，点击「获取模型」会以服务端返回的目录为准；
/// 用户也可以手动输入任意模型名。
class AiProviderPreset {
  const AiProviderPreset({
    required this.id,
    required this.label,
    required this.apiUrl,
    required this.apiType,
    this.models = const <String>[],
    this.local = false,
    this.custom = false,
  });

  /// 稳定标识，用于图标推断与测试。自定义服务商以 `custom:` 前缀区分。
  final String id;

  /// 展示名称（品牌名，保持原文）。
  final String label;

  final String apiUrl;
  final AiApiType apiType;

  /// 常用模型建议，按推荐顺序排列。
  final List<String> models;

  /// 本地推理服务（Ollama / LM Studio），无需 API Key。
  final bool local;

  /// 用户自行添加的服务商（可编辑、可删除）。
  final bool custom;

  /// 自定义服务商标识前缀。
  static const String customIdPrefix = 'custom:';

  factory AiProviderPreset.fromJson(Map<String, dynamic> json) {
    final rawModels = json['models'];
    return AiProviderPreset(
      id: json['id']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      apiUrl: json['apiUrl']?.toString() ?? '',
      apiType: AiApiType.fromString(json['apiType']?.toString() ?? ''),
      models: rawModels is List
          ? rawModels
                .map((item) => item?.toString().trim() ?? '')
                .where((item) => item.isNotEmpty)
                .toList(growable: false)
          : const <String>[],
      local: json['local'] == true,
      custom: true,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'label': label,
    'apiUrl': apiUrl,
    'apiType': apiType.name,
    'models': models,
    'local': local,
    'custom': custom,
  };

  AiProviderPreset copyWith({
    String? id,
    String? label,
    String? apiUrl,
    AiApiType? apiType,
    List<String>? models,
    bool? local,
    bool? custom,
  }) {
    return AiProviderPreset(
      id: id ?? this.id,
      label: label ?? this.label,
      apiUrl: apiUrl ?? this.apiUrl,
      apiType: apiType ?? this.apiType,
      models: models ?? this.models,
      local: local ?? this.local,
      custom: custom ?? this.custom,
    );
  }
}

/// 内置服务商预设。
///
/// 除 Anthropic 使用 Messages 协议外，其余厂商均提供 OpenAI 兼容端点
/// （Gemini 的 OpenAI 兼容层位于 `/v1beta/openai`，可直接复用同一适配器）。
const List<AiProviderPreset> aiProviderPresets = <AiProviderPreset>[
  AiProviderPreset(
    id: 'openai',
    label: 'OpenAI',
    apiUrl: 'https://api.openai.com/v1',
    apiType: AiApiType.openai,
    models: ['gpt-5.5', 'gpt-5.4', 'gpt-5.4-mini', 'gpt-4o-mini'],
  ),
  AiProviderPreset(
    id: 'anthropic',
    label: 'Anthropic',
    apiUrl: 'https://api.anthropic.com/v1',
    apiType: AiApiType.anthropic,
    models: ['claude-opus-5-5', 'claude-sonnet-5-5', 'claude-haiku-5-5'],
  ),
  AiProviderPreset(
    id: 'gemini',
    label: 'Google Gemini',
    apiUrl: 'https://generativelanguage.googleapis.com/v1beta/openai',
    apiType: AiApiType.openai,
    models: ['gemini-2.5-pro', 'gemini-2.5-flash', 'gemini-2.0-flash'],
  ),
  AiProviderPreset(
    id: 'xai',
    label: 'xAI Grok',
    apiUrl: 'https://api.x.ai/v1',
    apiType: AiApiType.openai,
    models: ['grok-4', 'grok-3', 'grok-3-mini'],
  ),
  AiProviderPreset(
    id: 'deepseek',
    label: 'DeepSeek',
    apiUrl: 'https://api.deepseek.com/v1',
    apiType: AiApiType.openai,
    models: ['deepseek-chat', 'deepseek-reasoner'],
  ),
  AiProviderPreset(
    id: 'moonshot',
    label: 'Moonshot Kimi',
    apiUrl: 'https://api.moonshot.cn/v1',
    apiType: AiApiType.openai,
    models: ['kimi-k2-0905-preview', 'moonshot-v1-128k', 'moonshot-v1-32k'],
  ),
  AiProviderPreset(
    id: 'qwen',
    label: 'Qwen',
    apiUrl: 'https://dashscope.aliyuncs.com/compatible-mode/v1',
    apiType: AiApiType.openai,
    models: ['qwen3-max', 'qwen3-coder-plus', 'qwen-plus'],
  ),
  AiProviderPreset(
    id: 'glm',
    label: 'Zhipu GLM',
    apiUrl: 'https://open.bigmodel.cn/api/paas/v4',
    apiType: AiApiType.openai,
    models: ['glm-4.6', 'glm-4.5', 'glm-4.5-air'],
  ),
  AiProviderPreset(
    id: 'minimax',
    label: 'MiniMax',
    apiUrl: 'https://api.minimaxi.com/v1',
    apiType: AiApiType.openai,
    models: ['MiniMax-M2', 'abab6.5s-chat'],
  ),
  AiProviderPreset(
    id: 'mistral',
    label: 'Mistral',
    apiUrl: 'https://api.mistral.ai/v1',
    apiType: AiApiType.openai,
    models: ['mistral-large-latest', 'mistral-medium-latest', 'codestral-latest'],
  ),
  AiProviderPreset(
    id: 'groq',
    label: 'Groq',
    apiUrl: 'https://api.groq.com/openai/v1',
    apiType: AiApiType.openai,
    models: ['llama-3.3-70b-versatile', 'qwen/qwen3-32b', 'moonshotai/kimi-k2-instruct'],
  ),
  AiProviderPreset(
    id: 'openrouter',
    label: 'OpenRouter',
    apiUrl: 'https://openrouter.ai/api/v1',
    apiType: AiApiType.openai,
    models: ['openrouter/auto', 'anthropic/claude-sonnet-4.5', 'google/gemini-2.5-pro'],
  ),
  AiProviderPreset(
    id: 'nvidia',
    label: 'NVIDIA NIM',
    apiUrl: 'https://integrate.api.nvidia.com/v1',
    apiType: AiApiType.openai,
    models: ['meta/llama-3.3-70b-instruct', 'deepseek-ai/deepseek-r1', 'qwen/qwen2.5-coder-32b-instruct'],
  ),
  AiProviderPreset(
    id: 'doubao',
    label: 'Doubao',
    apiUrl: 'https://ark.cn-beijing.volces.com/api/v3',
    apiType: AiApiType.openai,
    models: ['doubao-seed-1-6-250615', 'doubao-1-5-pro-32k-250115'],
  ),
  AiProviderPreset(
    id: 'tencent',
    label: 'Tencent Hunyuan',
    apiUrl: 'https://api.hunyuan.cloud.tencent.com/v1',
    apiType: AiApiType.openai,
    models: ['hunyuan-turbos-latest', 'hunyuan-large'],
  ),
  AiProviderPreset(
    id: 'ollama',
    label: 'Ollama',
    apiUrl: 'http://127.0.0.1:11434/v1',
    apiType: AiApiType.openai,
    models: ['qwen3:8b', 'llama3.2:3b', 'deepseek-r1:7b'],
    local: true,
  ),
  AiProviderPreset(
    id: 'lmstudio',
    label: 'LM Studio',
    apiUrl: 'http://127.0.0.1:1234/v1',
    apiType: AiApiType.openai,
    models: ['local-model'],
    local: true,
  ),
];

/// 根据服务地址推断命中的预设，未命中返回 null。
///
/// [extra] 传入用户自定义的服务商，使匹配与「是否需要 API Key」判断同样
/// 覆盖用户新加的端点。
AiProviderPreset? matchAiProviderPreset(
  String apiUrl, {
  Iterable<AiProviderPreset> extra = const <AiProviderPreset>[],
}) {
  final normalized = _normalizeUrl(apiUrl);
  if (normalized.isEmpty) return null;
  for (final preset in aiProviderPresets) {
    if (_normalizeUrl(preset.apiUrl) == normalized) return preset;
  }
  for (final preset in extra) {
    if (_normalizeUrl(preset.apiUrl) == normalized) return preset;
  }
  return null;
}

/// 该服务地址是否需要 API Key。
///
/// 本地推理服务（Ollama / LM Studio）以及回环地址默认无鉴权，不应强制填写
/// Key；云端服务商仍需凭证。
bool aiProviderNeedsApiKey(
  String apiUrl, {
  Iterable<AiProviderPreset> extra = const <AiProviderPreset>[],
}) {
  final preset = matchAiProviderPreset(apiUrl, extra: extra);
  if (preset != null) return !preset.local;
  final host = Uri.tryParse(apiUrl.trim())?.host.toLowerCase();
  return !(host == '127.0.0.1' || host == 'localhost' || host == '::1');
}

String _normalizeUrl(String url) {
  var value = url.trim().toLowerCase();
  while (value.endsWith('/')) {
    value = value.substring(0, value.length - 1);
  }
  return value;
}

/// 合并「服务端目录」与「预设建议」，去重且保留目录顺序。
List<String> mergeModelSuggestions(
  Iterable<String> discovered,
  Iterable<String> suggested,
) {
  final seen = <String>{};
  final merged = <String>[];
  for (final id in [...discovered, ...suggested]) {
    final trimmed = id.trim();
    if (trimmed.isEmpty || !seen.add(trimmed)) continue;
    merged.add(trimmed);
  }
  return merged;
}
