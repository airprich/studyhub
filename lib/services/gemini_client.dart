import 'dart:convert';
import 'package:http/http.dart' as http;
import '../src/rust/models.dart';

class ParsedScheduleLesson {
  final String day;
  final int number;
  final String startTime;
  final String endTime;
  final String subject;
  final String room;
  final String homework;
  final String? assessmentType;
  final String? assessmentNote;

  const ParsedScheduleLesson({
    required this.day,
    required this.number,
    required this.startTime,
    required this.endTime,
    required this.subject,
    required this.room,
    required this.homework,
    this.assessmentType,
    this.assessmentNote,
  });

  factory ParsedScheduleLesson.fromJson(Map<String, dynamic> json) {
    return ParsedScheduleLesson(
      day: (json['day'] as String?) ?? 'mon',
      number: (json['number'] as num?)?.toInt() ?? 1,
      startTime: (json['startTime'] as String?) ?? '08:30',
      endTime: (json['endTime'] as String?) ?? '09:15',
      subject: (json['subject'] as String?) ?? '',
      room: (json['room'] as String?) ?? '',
      homework: (json['homework'] as String?) ?? '',
      assessmentType: json['assessmentType'] as String?,
      assessmentNote: json['assessmentNote'] as String?,
    );
  }
}

class ParsedScheduleResult {
  final String weekStart;
  final String weekLabel;
  final List<ParsedScheduleLesson> lessons;
  final List<String> subjects;

  const ParsedScheduleResult({
    required this.weekStart,
    required this.weekLabel,
    required this.lessons,
    required this.subjects,
  });
}

class GeminiApiClient {
  static Map<String, String> _headers(String clientToken) {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (clientToken.trim().isNotEmpty) {
      headers['Authorization'] = 'Bearer ${clientToken.trim()}';
    }
    return headers;
  }

  static Future<String> testConnection(ServerConfig config) async {
    final base = config.baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (base.isEmpty) {
      throw Exception('URL сервера не настроен. Укажите адрес в разделе ИИ в настройках.');
    }
    final resp = await http
        .post(
          Uri.parse('$base/api/gemini/test'),
          headers: _headers(config.clientToken),
          body: '{}',
        )
        .timeout(const Duration(seconds: 20));
    final body = jsonDecode(resp.body) as Map<String, dynamic>;
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      final err = body['error'] as Map<String, dynamic>?;
      throw Exception(err?['message'] ?? 'HTTP ${resp.statusCode}');
    }
    return (body['message'] as String?) ?? 'Connected';
  }

  static Future<ParsedScheduleResult> parseSchedule({
    required ServerConfig config,
    required String text,
    String? imageMimeType,
    String? imageBase64,
    required List<BellSlot> bells,
    required String currentDate,
    required String language,
  }) async {
    final base = config.baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (base.isEmpty) {
      throw Exception('URL сервера не настроен. Укажите адрес в разделе ИИ в настройках.');
    }

    final payload = <String, dynamic>{
      'text': text,
      'currentDate': currentDate,
      'language': language,
      'bells': bells
          .map((b) => {
                'number': b.number,
                'startTime': b.startTime,
                'endTime': b.endTime,
              })
          .toList(),
    };
    if (imageMimeType != null && imageBase64 != null && imageBase64.isNotEmpty) {
      payload['image'] = {
        'mimeType': imageMimeType,
        'data': imageBase64,
      };
    }

    final resp = await http
        .post(
          Uri.parse('$base/api/gemini/parse-schedule'),
          headers: _headers(config.clientToken),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 45));

    final body = jsonDecode(resp.body) as Map<String, dynamic>;
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      final err = body['error'] as Map<String, dynamic>?;
      throw Exception(err?['message'] ?? 'HTTP ${resp.statusCode}');
    }

    final lessonsRaw = (body['lessons'] as List<dynamic>?) ?? const [];
    final subjectsRaw = (body['subjects'] as List<dynamic>?) ?? const [];
    return ParsedScheduleResult(
      weekStart: (body['weekStart'] as String?) ?? '',
      weekLabel: (body['weekLabel'] as String?) ?? '',
      lessons: lessonsRaw
          .whereType<Map<String, dynamic>>()
          .map(ParsedScheduleLesson.fromJson)
          .toList(),
      subjects: subjectsRaw.map((e) => e.toString()).toList(),
    );
  }
}
