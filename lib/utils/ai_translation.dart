import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:squawker/utils/secure_prefs.dart';

class AiResult {
  final bool success;
  final String? translation;
  final String? summary;
  final String? errorMessage;

  AiResult({required this.success, this.translation, this.summary, this.errorMessage});
}

/// 调用 OpenAI 兼容的 chat completions 接口，对推文原文进行「翻译 + 总结」。
///
/// 兼容服务：OpenAI、DeepSeek、通义、月之暗面等任意实现了
/// /v1/chat/completions 的服务。配置项（key / base url / model）来自安全存储。
class AITranslation {
  /// [text] 为推文原文（多行字符串）。返回翻译与总结。
  static Future<AiResult> translateAndSummarize(String text) async {
    final apiKey = await SecurePrefs.getApiKey();
    final baseUrl = await SecurePrefs.getBaseUrl();
    final model = await SecurePrefs.getModel();

    if (apiKey == null || apiKey.trim().isEmpty) {
      return AiResult(success: false, errorMessage: '未配置 AI API Key，请在「设置 → AI 翻译 / 总结」中填写');
    }

    final base = (baseUrl?.trim().isNotEmpty == true ? baseUrl!.trim() : 'https://api.openai.com/v1');
    final modelName = (model?.trim().isNotEmpty == true ? model!.trim() : 'gpt-4o-mini');
    final normalizedBase = base.endsWith('/') ? base.substring(0, base.length - 1) : base;
    final uri = Uri.parse('$normalizedBase/chat/completions');

    final prompt = '''
你是一个推文翻译与总结助手。下面是一段推文原文（可能包含多行，也可能包含链接/用户名等实体）。

请完成两件事：
1) 将原文准确、通顺地翻译成中文；
2) 用 2-4 条要点总结原文的核心内容（多条要点之间用换行分隔）。

请严格以 JSON 格式返回，字段为：
- "translation"：字符串，翻译后的中文全文；
- "summary"：字符串，要点总结（多条用换行分隔）。

不要输出 JSON 以外的任何解释性文字。

原文：
$text''';

    try {
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json; charset=utf-8',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode({
          'model': modelName,
          'temperature': 0.3,
          'messages': [
            {
              'role': 'system',
              'content': 'You are a helpful assistant that translates and summarizes tweets into Chinese.'
            },
            {'role': 'user', 'content': prompt},
          ],
        }),
      );

      if (response.statusCode != 200) {
        return AiResult(
            success: false,
            errorMessage: 'API 返回 ${response.statusCode}: ${_truncate(response.body)}');
      }

      final data = jsonDecode(utf8.decode(response.bodyBytes));
      final content = data['choices']?[0]?['message']?['content'] as String?;
      if (content == null || content.trim().isEmpty) {
        return AiResult(success: false, errorMessage: 'API 返回内容为空或格式异常');
      }

      final parsed = _extractJson(content);
      return AiResult(
        success: true,
        translation: parsed['translation']?.toString(),
        summary: parsed['summary']?.toString(),
      );
    } catch (e) {
      return AiResult(success: false, errorMessage: '请求失败: $e');
    }
  }

  static Map<String, dynamic> _extractJson(String content) {
    try {
      return jsonDecode(content) as Map<String, dynamic>;
    } catch (_) {
      // 兼容模型在 JSON 外加 ```json 代码块或解释性文字的情况
      final start = content.indexOf('{');
      final end = content.lastIndexOf('}');
      if (start >= 0 && end > start) {
        try {
          return jsonDecode(content.substring(start, end + 1)) as Map<String, dynamic>;
        } catch (_) {}
      }
      return {};
    }
  }

  static String _truncate(String s, [int max = 300]) => s.length <= max ? s : '${s.substring(0, max)}...';
}
