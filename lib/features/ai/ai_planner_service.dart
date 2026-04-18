import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/app_config.dart';

enum AiMode { dailyPlanning, nightReview, priorityAdjustment }

class AiPlannerService {
  const AiPlannerService(this._config);
  final AppConfig _config;

  bool get isConfigured => _config.aiBaseUrl.isNotEmpty;

  Future<String> run({
    required AiMode mode,
    required String context,
  }) async {
    if (!isConfigured) {
      return 'AI is not configured. Provide AI_BASE_URL (and optionally AI_API_KEY) via --dart-define.';
    }

    final uri = Uri.parse('${_config.aiBaseUrl}/falah/planner');
    final res = await http.post(
      uri,
      headers: {
        'content-type': 'application/json',
        if (_config.aiApiKey.isNotEmpty) 'authorization': 'Bearer ${_config.aiApiKey}',
      },
      body: jsonEncode({
        'mode': mode.name,
        'context': context,
        'response_style': 'short',
        'constraints': {
          'tasks_count': 5,
          'calendar_first': true,
          'deen_first': true,
        },
      }),
    );

    if (res.statusCode < 200 || res.statusCode >= 300) {
      return 'AI request failed (${res.statusCode}). ${res.body}';
    }

    final decoded = jsonDecode(res.body);
    if (decoded is Map<String, dynamic>) {
      final text = decoded['text'];
      if (text is String && text.trim().isNotEmpty) return text.trim();
    }
    if (decoded is String) return decoded.trim();
    return res.body.trim();
  }
}

