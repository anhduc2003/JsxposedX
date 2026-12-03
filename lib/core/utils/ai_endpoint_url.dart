/// 拼接 AI 接口端点路径。
///
/// 服务商基地址通常已经带有版本段（`/v1`、`/v3`、`/v4`、`/v1beta/openai`），
/// 直接追加端点即可；只有裸域名才需要补 `/v1`。旧实现无条件补 `/v1`，会把
/// Gemini（`/v1beta/openai`）、智谱（`/v4`）、豆包（`/v3`）等地址拼成不存在的
/// 路径，导致这些服务商无法保存配置。
library;

/// 判断基地址是否已包含版本段（`v1`、`v3`、`v1beta`…）。
bool _hasVersionSegment(String path) {
  for (final segment in path.split('/')) {
    if (segment.isEmpty) continue;
    if (RegExp(r'^v\d+[a-z]*$').hasMatch(segment)) return true;
  }
  return false;
}

/// 在 [baseUrl] 后追加 [endpoint]（如 `chat/completions`、`models`）。
///
/// - 基地址已包含该端点时原样返回；
/// - 基地址带版本段时直接追加，如 `https://open.bigmodel.cn/api/paas/v4` +
///   `chat/completions` → `.../v4/chat/completions`；
/// - 裸域名补上 `/v1`，如 `https://api.openai.com` → `.../v1/models`。
String appendAiEndpoint(String baseUrl, String endpoint) {
  final trimmed = baseUrl.trim();
  if (trimmed.isEmpty) return trimmed;
  final withoutTrailingSlash = trimmed.endsWith('/')
      ? trimmed.substring(0, trimmed.length - 1)
      : trimmed;
  final normalizedEndpoint = endpoint.startsWith('/')
      ? endpoint.substring(1)
      : endpoint;
  if (withoutTrailingSlash.endsWith('/$normalizedEndpoint')) {
    return withoutTrailingSlash;
  }
  final path = Uri.tryParse(withoutTrailingSlash)?.path ?? withoutTrailingSlash;
  if (_hasVersionSegment(path)) {
    return '$withoutTrailingSlash/$normalizedEndpoint';
  }
  return '$withoutTrailingSlash/v1/$normalizedEndpoint';
}
