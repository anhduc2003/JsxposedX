import 'package:JsxposedX/core/enums/ai_api_type.dart';
import 'package:JsxposedX/core/models/ai_config.dart';
import 'package:JsxposedX/core/utils/ai_endpoint_url.dart';
import 'package:flutter_test/flutter_test.dart';

AiConfig _config(String apiUrl, AiApiType type) => AiConfig(
  id: 'cfg',
  name: 'cfg',
  apiKey: 'key',
  apiUrl: apiUrl,
  moduleName: 'model',
  maxToken: 0,
  temperature: 1,
  memoryRounds: 0,
  apiType: type,
);

void main() {
  group('appendAiEndpoint', () {
    test('appends directly when the base already carries a version', () {
      expect(
        appendAiEndpoint('https://api.deepseek.com/v1', 'chat/completions'),
        'https://api.deepseek.com/v1/chat/completions',
      );
      expect(
        appendAiEndpoint(
          'https://generativelanguage.googleapis.com/v1beta/openai',
          'chat/completions',
        ),
        'https://generativelanguage.googleapis.com/v1beta/openai/chat/completions',
      );
      expect(
        appendAiEndpoint('https://open.bigmodel.cn/api/paas/v4', 'models'),
        'https://open.bigmodel.cn/api/paas/v4/models',
      );
      expect(
        appendAiEndpoint('https://ark.cn-beijing.volces.com/api/v3', 'models'),
        'https://ark.cn-beijing.volces.com/api/v3/models',
      );
    });

    test('adds /v1 for a bare host', () {
      expect(
        appendAiEndpoint('https://api.openai.com', 'models'),
        'https://api.openai.com/v1/models',
      );
      expect(
        appendAiEndpoint('https://api.anthropic.com/', 'messages'),
        'https://api.anthropic.com/v1/messages',
      );
    });

    test('never duplicates an endpoint already present', () {
      expect(
        appendAiEndpoint(
          'https://api.openai.com/v1/chat/completions',
          'chat/completions',
        ),
        'https://api.openai.com/v1/chat/completions',
      );
    });

    test('keeps local runtime ports intact', () {
      expect(
        appendAiEndpoint('http://127.0.0.1:11434/v1', 'models'),
        'http://127.0.0.1:11434/v1/models',
      );
    });
  });

  group('AiConfig.fullApiUrl', () {
    test('openai compatible providers keep their version prefix', () {
      expect(
        _config(
          'https://generativelanguage.googleapis.com/v1beta/openai',
          AiApiType.openai,
        ).fullApiUrl,
        'https://generativelanguage.googleapis.com/v1beta/openai/chat/completions',
      );
      expect(
        _config(
          'https://open.bigmodel.cn/api/paas/v4',
          AiApiType.openai,
        ).fullApiUrl,
        'https://open.bigmodel.cn/api/paas/v4/chat/completions',
      );
      expect(
        _config('https://api.openai.com/v1', AiApiType.openai).fullApiUrl,
        'https://api.openai.com/v1/chat/completions',
      );
    });

    test('anthropic and responses protocols use their own endpoints', () {
      expect(
        _config('https://api.anthropic.com/v1', AiApiType.anthropic).fullApiUrl,
        'https://api.anthropic.com/v1/messages',
      );
      expect(
        _config(
          'https://api.openai.com/v1',
          AiApiType.openaiResponses,
        ).fullApiUrl,
        'https://api.openai.com/v1/responses',
      );
    });
  });
}
