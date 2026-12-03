import 'package:JsxposedX/core/enums/ai_api_type.dart';
import 'package:JsxposedX/features/ai/domain/constants/ai_provider_presets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('aiProviderPresets', () {
    test('exposes more than a dozen providers with unique ids and URLs', () {
      expect(aiProviderPresets.length, greaterThanOrEqualTo(12));
      final ids = aiProviderPresets.map((preset) => preset.id).toSet();
      expect(ids.length, aiProviderPresets.length);
      final urls = aiProviderPresets.map((preset) => preset.apiUrl).toSet();
      expect(urls.length, aiProviderPresets.length);
    });

    test('every preset has an absolute base URL and a label', () {
      for (final preset in aiProviderPresets) {
        final uri = Uri.parse(preset.apiUrl);
        expect(uri.hasScheme, isTrue, reason: preset.id);
        expect(uri.host, isNotEmpty, reason: preset.id);
        expect(preset.label.trim(), isNotEmpty, reason: preset.id);
      }
    });

    test('only Anthropic uses the Messages protocol', () {
      final anthropic = aiProviderPresets
          .where((preset) => preset.apiType == AiApiType.anthropic)
          .map((preset) => preset.id)
          .toList();
      expect(anthropic, <String>['anthropic']);
    });

    test('local runtimes point at loopback without an API key', () {
      final local = aiProviderPresets.where((preset) => preset.local);
      expect(
        local.map((preset) => preset.id),
        containsAll(<String>['ollama', 'lmstudio']),
      );
      for (final preset in local) {
        expect(Uri.parse(preset.apiUrl).host, '127.0.0.1');
      }
    });

    test('common providers ship model suggestions', () {
      for (final id in ['openai', 'anthropic', 'gemini', 'deepseek', 'qwen']) {
        final preset = aiProviderPresets.firstWhere((item) => item.id == id);
        expect(preset.models, isNotEmpty, reason: id);
      }
    });
  });

  group('matchAiProviderPreset', () {
    test('matches a known URL ignoring case and trailing slashes', () {
      expect(
        matchAiProviderPreset('https://api.deepseek.com/v1/')?.id,
        'deepseek',
      );
      expect(
        matchAiProviderPreset(' HTTPS://API.OPENAI.COM/V1 ')?.id,
        'openai',
      );
    });

    test('returns null for unknown or empty URLs', () {
      expect(matchAiProviderPreset('https://example.com/v1'), isNull);
      expect(matchAiProviderPreset('   '), isNull);
    });
  });

  group('custom providers', () {
    const custom = AiProviderPreset(
      id: 'custom:abc',
      label: 'My relay',
      apiUrl: 'https://relay.example.com/v1',
      apiType: AiApiType.openai,
      models: <String>['relay-model'],
      custom: true,
    );

    test('matchAiProviderPreset falls back to custom providers', () {
      expect(matchAiProviderPreset(custom.apiUrl, extra: [custom])?.id,
          'custom:abc');
    });

    test('builtin presets win over custom ones with the same URL', () {
      const duplicate = AiProviderPreset(
        id: 'custom:dup',
        label: 'DeepSeek copy',
        apiUrl: 'https://api.deepseek.com/v1',
        apiType: AiApiType.openai,
      );
      expect(
        matchAiProviderPreset('https://api.deepseek.com/v1', extra: [duplicate])
            ?.id,
        'deepseek',
      );
    });

    test('json round-trip keeps protocol, models and local flag', () {
      const provider = AiProviderPreset(
        id: 'custom:xyz',
        label: 'Local relay',
        apiUrl: 'http://127.0.0.1:8080/v1',
        apiType: AiApiType.anthropic,
        models: <String>['m1', 'm2'],
        local: true,
      );
      final restored = AiProviderPreset.fromJson(provider.toJson());

      expect(restored.id, provider.id);
      expect(restored.label, provider.label);
      expect(restored.apiType, AiApiType.anthropic);
      expect(restored.models, provider.models);
      expect(restored.local, isTrue);
      expect(restored.custom, isTrue);
    });

    test('remote custom providers still require an API key', () {
      expect(aiProviderNeedsApiKey(custom.apiUrl, extra: [custom]), isTrue);
    });

    test('local custom providers do not require an API key', () {
      const localCustom = AiProviderPreset(
        id: 'custom:local',
        label: 'Local relay',
        apiUrl: 'http://127.0.0.1:8080/v1',
        apiType: AiApiType.openai,
        local: true,
        custom: true,
      );
      expect(
        aiProviderNeedsApiKey(localCustom.apiUrl, extra: [localCustom]),
        isFalse,
      );
    });
  });

  group('mergeModelSuggestions', () {
    test('keeps discovered order, drops duplicates and blanks', () {
      expect(
        mergeModelSuggestions(
          <String>['gpt-5.5', ' gpt-5.4 ', ''],
          <String>['gpt-5.4', 'gpt-5.4-mini'],
        ),
        <String>['gpt-5.5', 'gpt-5.4', 'gpt-5.4-mini'],
      );
    });

    test('returns suggestions when nothing was discovered', () {
      expect(
        mergeModelSuggestions(const <String>[], const <String>['a', 'b']),
        <String>['a', 'b'],
      );
    });
  });
}
