import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:JsxposedX/core/enums/ai_api_type.dart';
import 'package:JsxposedX/core/utils/ai_endpoint_url.dart';

part 'ai_config.freezed.dart';

@freezed
abstract class AiConfig with _$AiConfig {
  const AiConfig._(); // 私有构造函数，用于添加自定义方法

  const factory AiConfig({
    required String id,
    required String name,
    required String apiKey,
    required String apiUrl,
    required String moduleName,
    required int maxToken,
    required double temperature,
    required double memoryRounds,
    required AiApiType apiType,
  }) = _AiConfig;

  /// 获取完整的 API URL（自动拼接路径）
  ///
  /// 基地址视为接口根路径：已带版本段（`/v1`、`/v4`、`/v1beta/openai`…）时直接
  /// 追加端点，只有裸域名才补 `/v1`，避免非 v1 版本的兼容端点被拼错。
  String get fullApiUrl {
    switch (apiType) {
      case AiApiType.openai:
        return appendAiEndpoint(apiUrl, 'chat/completions');
      case AiApiType.openaiResponses:
        return appendAiEndpoint(apiUrl, 'responses');
      case AiApiType.anthropic:
        return appendAiEndpoint(apiUrl, 'messages');
    }
  }
}
