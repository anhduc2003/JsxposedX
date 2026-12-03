import 'dart:async';
import 'dart:convert';

import 'package:JsxposedX/core/enums/ai_api_type.dart';
import 'package:JsxposedX/core/providers/pinia_provider.dart';
import 'package:JsxposedX/features/ai/domain/constants/ai_provider_presets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

part 'ai_custom_provider_store.g.dart';

/// 用户自行添加的 AI 服务商（端点 + 协议 + 常用模型）。
///
/// 内置的 17 家预设是常量；这里保存的条目会持久化到 Pinia 存储，并合并进
/// 「快速开始」的服务商列表，让用户可以添加任意 OpenAI / Anthropic 兼容端点。
@riverpod
class AiCustomProviderStore extends _$AiCustomProviderStore {
  static const String storageKey = 'ai_custom_providers_v1';

  @override
  List<AiProviderPreset> build() {
    unawaited(load());
    return const <AiProviderPreset>[];
  }

  Future<void> load() async {
    final storage = ref.read(piniaStorageLocalProvider);
    final raw = await storage.getString(storageKey);
    if (raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      final providers = decoded
          .whereType<Map>()
          .map((item) => AiProviderPreset.fromJson(Map<String, dynamic>.from(item)))
          .where((item) => item.label.trim().isNotEmpty)
          .toList(growable: false);
      state = providers;
    } catch (_) {
      // 损坏的存储内容按空列表处理，避免阻塞配置页。
      state = const <AiProviderPreset>[];
    }
  }

  Future<AiProviderPreset> add({
    required String label,
    required String apiUrl,
    required AiApiType apiType,
    required List<String> models,
    bool local = false,
  }) async {
    final provider = AiProviderPreset(
      id: '${AiProviderPreset.customIdPrefix}${const Uuid().v4()}',
      label: label.trim(),
      apiUrl: apiUrl.trim(),
      apiType: apiType,
      models: _normalizeModels(models),
      local: local,
      custom: true,
    );
    final next = [...state, provider];
    state = next;
    await _persist(next);
    return provider;
  }

  Future<void> update(AiProviderPreset provider) async {
    final index = state.indexWhere((item) => item.id == provider.id);
    if (index == -1) return;
    final next = [...state];
    next[index] = provider.copyWith(
      label: provider.label.trim(),
      apiUrl: provider.apiUrl.trim(),
      models: _normalizeModels(provider.models),
      custom: true,
    );
    state = next;
    await _persist(next);
  }

  Future<void> remove(String id) async {
    final next = state.where((item) => item.id != id).toList(growable: false);
    if (next.length == state.length) return;
    state = next;
    await _persist(next);
  }

  Future<void> _persist(List<AiProviderPreset> providers) async {
    final storage = ref.read(piniaStorageLocalProvider);
    await storage.setString(
      storageKey,
      jsonEncode(providers.map((item) => item.toJson()).toList()),
    );
  }

  static List<String> _normalizeModels(Iterable<String> models) {
    final seen = <String>{};
    final result = <String>[];
    for (final model in models) {
      final trimmed = model.trim();
      if (trimmed.isEmpty || !seen.add(trimmed)) continue;
      result.add(trimmed);
    }
    return result;
  }
}
