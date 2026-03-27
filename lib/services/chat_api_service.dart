import 'dart:convert';
import 'package:http/http.dart' as http;
import '../services/api_service.dart';

class ChatMessage {
  final String id;
  final String role;
  final String content;
  final String type;
  final String? tool;
  final Map<String, dynamic>? data;

  ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.type,
    this.tool,
    this.data,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      role: json['role'] ?? 'model',
      content: json['content'] ?? '',
      type: json['type'] ?? 'text',
      tool: json['tool'],
      data: json['data'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'role': role,
      'content': content,
    };
  }
}

class ChatApiService {
  final String baseUrl = ApiService().baseUrl;
  
  Future<ChatMessage> sendMessage(String text, List<ChatMessage> history) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/chat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'message': text,
          'history': history.map((msg) => msg.toJson()).toList(),
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return ChatMessage.fromJson(jsonDecode(response.body));
      } else {
        throw Exception('Failed to communicate with Agent: ${response.statusCode}');
      }
    } catch (e) {
      return ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        role: 'model',
        content: 'Connection Error: Unable to reach the neural matrix.',
        type: 'error',
      );
    }
  }
}
