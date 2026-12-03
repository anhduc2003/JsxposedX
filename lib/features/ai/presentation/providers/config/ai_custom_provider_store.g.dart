// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ai_custom_provider_store.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 用户自行添加的 AI 服务商（端点 + 协议 + 常用模型）。
///
/// 内置的 17 家预设是常量；这里保存的条目会持久化到 Pinia 存储，并合并进
/// 「快速开始」的服务商列表，让用户可以添加任意 OpenAI / Anthropic 兼容端点。

@ProviderFor(AiCustomProviderStore)
const aiCustomProviderStoreProvider = AiCustomProviderStoreProvider._();

/// 用户自行添加的 AI 服务商（端点 + 协议 + 常用模型）。
///
/// 内置的 17 家预设是常量；这里保存的条目会持久化到 Pinia 存储，并合并进
/// 「快速开始」的服务商列表，让用户可以添加任意 OpenAI / Anthropic 兼容端点。
final class AiCustomProviderStoreProvider
    extends $NotifierProvider<AiCustomProviderStore, List<AiProviderPreset>> {
  /// 用户自行添加的 AI 服务商（端点 + 协议 + 常用模型）。
  ///
  /// 内置的 17 家预设是常量；这里保存的条目会持久化到 Pinia 存储，并合并进
  /// 「快速开始」的服务商列表，让用户可以添加任意 OpenAI / Anthropic 兼容端点。
  const AiCustomProviderStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'aiCustomProviderStoreProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$aiCustomProviderStoreHash();

  @$internal
  @override
  AiCustomProviderStore create() => AiCustomProviderStore();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<AiProviderPreset> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<AiProviderPreset>>(value),
    );
  }
}

String _$aiCustomProviderStoreHash() =>
    r'8c4fcc08de112b273513a76f309d70668ac4ef36';

/// 用户自行添加的 AI 服务商（端点 + 协议 + 常用模型）。
///
/// 内置的 17 家预设是常量；这里保存的条目会持久化到 Pinia 存储，并合并进
/// 「快速开始」的服务商列表，让用户可以添加任意 OpenAI / Anthropic 兼容端点。

abstract class _$AiCustomProviderStore
    extends $Notifier<List<AiProviderPreset>> {
  List<AiProviderPreset> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final created = build();
    final ref =
        this.ref as $Ref<List<AiProviderPreset>, List<AiProviderPreset>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<AiProviderPreset>, List<AiProviderPreset>>,
              List<AiProviderPreset>,
              Object?,
              Object?
            >;
    element.handleValue(ref, created);
  }
}
