import 'package:JsxposedX/core/enums/ai_api_type.dart';
import 'package:JsxposedX/core/providers/pinia_provider.dart';
import 'package:JsxposedX/features/ai/domain/constants/ai_provider_presets.dart';
import 'package:JsxposedX/features/ai/presentation/providers/config/ai_custom_provider_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

void main() {
  ProviderContainer createContainer([_FakePiniaStorage? storage]) {
    final container = ProviderContainer(
      overrides: [
        piniaStorageLocalProvider.overrideWith(
          (ref) => storage ?? _FakePiniaStorage(),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('add appends a custom provider with a namespaced id', () async {
    final container = createContainer();
    final store = container.read(aiCustomProviderStoreProvider.notifier);

    final provider = await store.add(
      label: '  My relay  ',
      apiUrl: ' https://relay.example.com/v1 ',
      apiType: AiApiType.openai,
      models: const ['gpt-5.5', 'gpt-5.5', ' '],
    );

    expect(provider.id, startsWith(AiProviderPreset.customIdPrefix));
    expect(provider.label, 'My relay');
    expect(provider.apiUrl, 'https://relay.example.com/v1');
    expect(provider.models, const ['gpt-5.5']);
    expect(provider.custom, isTrue);
    expect(
      container.read(aiCustomProviderStoreProvider).map((item) => item.id),
      contains(provider.id),
    );
  });

  test('update keeps the id and drops duplicate models', () async {
    final container = createContainer();
    final store = container.read(aiCustomProviderStoreProvider.notifier);
    final provider = await store.add(
      label: 'Relay',
      apiUrl: 'https://relay.example.com/v1',
      apiType: AiApiType.openai,
      models: const ['a'],
    );

    await store.update(
      provider.copyWith(
        label: ' Relay 2 ',
        apiType: AiApiType.anthropic,
        models: const ['b', 'b', 'c'],
      ),
    );

    final updated = container
        .read(aiCustomProviderStoreProvider)
        .firstWhere((item) => item.id == provider.id);
    expect(updated.label, 'Relay 2');
    expect(updated.apiType, AiApiType.anthropic);
    expect(updated.models, const ['b', 'c']);
  });

  test('custom providers survive a fresh container', () async {
    final storage = _FakePiniaStorage();
    final container = createContainer(storage);
    final provider = await container
        .read(aiCustomProviderStoreProvider.notifier)
        .add(
          label: 'Relay',
          apiUrl: 'https://relay.example.com/v1',
          apiType: AiApiType.openaiResponses,
          models: const ['m1'],
          local: false,
        );

    final container2 = createContainer(storage);
    // build() schedules the async load; wait for the state to settle.
    await container2.read(aiCustomProviderStoreProvider.notifier).load();
    final reloaded = container2.read(aiCustomProviderStoreProvider);

    expect(reloaded, hasLength(1));
    expect(reloaded.single.id, provider.id);
    expect(reloaded.single.apiType, AiApiType.openaiResponses);
    expect(reloaded.single.models, const ['m1']);
  });

  test('remove deletes only the requested provider', () async {
    final container = createContainer();
    final store = container.read(aiCustomProviderStoreProvider.notifier);
    final first = await store.add(
      label: 'A',
      apiUrl: 'https://a.example.com/v1',
      apiType: AiApiType.openai,
      models: const [],
    );
    final second = await store.add(
      label: 'B',
      apiUrl: 'https://b.example.com/v1',
      apiType: AiApiType.openai,
      models: const [],
    );

    await store.remove(first.id);

    final remaining = container.read(aiCustomProviderStoreProvider);
    expect(remaining.map((item) => item.id), <String>[second.id]);
  });

  test('custom providers participate in URL matching', () async {
    final container = createContainer();
    final provider = await container
        .read(aiCustomProviderStoreProvider.notifier)
        .add(
          label: 'Relay',
          apiUrl: 'https://relay.example.com/v1',
          apiType: AiApiType.openai,
          models: const ['relay-model'],
        );

    expect(
      matchAiProviderPreset(
        'https://RELAY.example.com/v1/',
        extra: [provider],
      )?.id,
      provider.id,
    );
    expect(
      aiProviderNeedsApiKey('https://relay.example.com/v1', extra: [provider]),
      isTrue,
    );
  });
}

class _FakePiniaStorage implements PiniaStorage {
  final _data = <String, String>{};

  @override
  Future<String> getString(
    String key, {
    String defaultValue = '',
    String space = 'pinia',
  }) async {
    return _data[key] ?? defaultValue;
  }

  @override
  Future<void> setString(
    String key,
    String value, {
    String space = 'pinia',
  }) async {
    _data[key] = value;
  }

  @override
  Future<void> remove(String key, {String space = 'pinia'}) async {
    _data.remove(key);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
