import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// 将 AI 翻译相关的敏感配置（API Key / Base URL / 模型名）保存在系统安全存储中，
/// 而不是明文写入 SharedPreferences，避免密钥被轻易提取。
class SecurePrefs {
  static const _storage = FlutterSecureStorage(
    // Android 上使用加密的 SharedPreferences，进一步保护密钥
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static const _kApiKey = 'ai_api_key';
  static const _kBaseUrl = 'ai_base_url';
  static const _kModel = 'ai_model';

  static Future<String?> getApiKey() => _storage.read(key: _kApiKey);
  static Future<void> setApiKey(String v) => _storage.write(key: _kApiKey, value: v);

  static Future<String?> getBaseUrl() => _storage.read(key: _kBaseUrl);
  static Future<void> setBaseUrl(String v) => _storage.write(key: _kBaseUrl, value: v);

  static Future<String?> getModel() => _storage.read(key: _kModel);
  static Future<void> setModel(String v) => _storage.write(key: _kModel, value: v);
}
