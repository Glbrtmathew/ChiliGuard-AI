import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/prediction_result.dart';
import '../config/app_config.dart';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

class ServerStatus {
  final bool online;
  final bool modelsLoaded;
  final String device;
  final String? error;
  const ServerStatus({
    required this.online,
    this.modelsLoaded = false,
    this.device = '-',
    this.error,
  });
}

class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  static const _prefKey = 'server_base_url';
  String _baseUrl = AppConfig.defaultBaseUrl;
  String get baseUrl => _baseUrl;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _baseUrl = prefs.getString(_prefKey) ?? AppConfig.defaultBaseUrl;
  }

  Future<void> setBaseUrl(String url) async {
    var u = url.trim();
    if (u.isEmpty) return;
    if (!u.startsWith('http')) u = 'http://$u';
    while (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    _baseUrl = u;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, u);
  }

  Future<ServerStatus> checkHealth() async {
    try {
      final res = await http
          .get(Uri.parse('$_baseUrl${AppConfig.healthPath}'))
          .timeout(AppConfig.healthTimeout);
      if (res.statusCode != 200) {
        return const ServerStatus(online: false, error: 'Server error');
      }
      final j = jsonDecode(res.body) as Map<String, dynamic>;
      return ServerStatus(
        online: true,
        modelsLoaded: j['models_loaded'] == true,
        device: j['device']?.toString() ?? '-',
        error: j['error']?.toString(),
      );
    } catch (_) {
      return const ServerStatus(online: false, error: 'Tidak dapat terhubung');
    }
  }

  Future<PredictionResult> predict(File image, {bool realtime = false}) async {
    final uri = Uri.parse('$_baseUrl${AppConfig.predictPath}')
        .replace(queryParameters: {'realtime': realtime.toString()});
    try {
      final req = http.MultipartRequest('POST', uri)
        ..files.add(await http.MultipartFile.fromPath('file', image.path));
      final streamed = await req.send().timeout(AppConfig.requestTimeout);
      final res = await http.Response.fromStream(streamed);
      final body = utf8.decode(res.bodyBytes);

      if (res.statusCode != 200) {
        String detail = 'Gagal (${res.statusCode})';
        try {
          final j = jsonDecode(body);
          if (j is Map && j['detail'] != null) detail = j['detail'].toString();
        } catch (_) {}
        throw ApiException(detail);
      }
      return PredictionResult.fromJson(jsonDecode(body) as Map<String, dynamic>);
    } on SocketException {
      throw ApiException('Tidak dapat terhubung ke server ($_baseUrl). Periksa jaringan & alamat server.');
    } on TimeoutException {
      throw ApiException('Server terlalu lama merespons. Coba lagi.');
    } on FormatException {
      throw ApiException('Respons server tidak valid.');
    }
  }
}
