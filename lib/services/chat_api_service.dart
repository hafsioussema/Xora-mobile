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
  final Map<String, dynamic>? costs;
  final String? pendingConfirmationId;
  final String? buyPctPath;

  ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.type,
    this.tool,
    this.data,
    this.costs,
    this.pendingConfirmationId,
    this.buyPctPath,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
      role: json['role'] ?? 'model',
      content: json['content'] ?? '',
      type: json['type'] ?? 'text',
      tool: json['tool'],
      data: json['data'],
      costs: json['costs'],
      pendingConfirmationId: json['pendingConfirmationId'],
      buyPctPath: json['buyPctPath'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'role': role,
      'content': content,
    };
  }
}

class ChatSession {
  final String sessionId;
  final String title;
  final bool pinned;
  final int messageCount;
  final String? preview;
  final DateTime updatedAt;
  final DateTime createdAt;

  ChatSession({
    required this.sessionId,
    required this.title,
    required this.pinned,
    required this.messageCount,
    this.preview,
    required this.updatedAt,
    required this.createdAt,
  });

  factory ChatSession.fromJson(Map<String, dynamic> json) {
    return ChatSession(
      sessionId: json['session_id'] ?? '',
      title: json['title'] ?? 'New Chat',
      pinned: json['pinned'] ?? false,
      messageCount: json['message_count'] ?? 0,
      preview: json['preview'],
      updatedAt: DateTime.parse(json['updated_at'] ?? DateTime.now().toIso8601String()),
      createdAt: DateTime.parse(json['created_at'] ?? DateTime.now().toIso8601String()),
    );
  }
}

class ChatApiService {
  final ApiService _apiService = ApiService();
  String get baseUrl => _apiService.baseUrl;

  /// Récupère la liste des sessions de chat
  Future<List<ChatSession>> getChatSessions() async {
    try {
      final response = await _apiService.get('/chat/sessions');
      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        final items = data['items'] as List<dynamic>? ?? [];
        return items.map((item) => ChatSession.fromJson(item as Map<String, dynamic>)).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  /// Crée une nouvelle session de chat
  Future<ChatSession?> createChatSession({String? title}) async {
    try {
      final response = await _apiService.post('/chat/sessions', data: {'title': title});
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data as Map<String, dynamic>;
        return ChatSession.fromJson({
          ...data,
          'session_id': data['session_id'],
          'title': data['title'] ?? 'New Chat',
          'pinned': false,
          'message_count': 0,
          'updated_at': DateTime.now().toIso8601String(),
          'created_at': DateTime.now().toIso8601String(),
        });
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Récupère les messages d'une session
  Future<List<ChatMessage>> getSessionMessages(String sessionId) async {
    try {
      final response = await _apiService.get('/chat/sessions/$sessionId');
      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        final messages = data['messages'] as List<dynamic>? ?? [];
        return messages.map((msg) => ChatMessage.fromJson(msg as Map<String, dynamic>)).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  /// Supprime une session
  Future<bool> deleteSession(String sessionId) async {
    try {
      final response = await _apiService.delete('/chat/sessions/$sessionId');
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Renomme une session
  Future<bool> renameSession(String sessionId, String title) async {
    try {
      final response = await _apiService.patch('/chat/sessions/$sessionId', data: {'title': title});
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Épingle/désépingle une session
  Future<bool> pinSession(String sessionId, bool pinned) async {
    try {
      final response = await _apiService.patch('/chat/sessions/$sessionId/pin', data: {'pinned': pinned});
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Envoie un message dans une session
  Future<ChatMessage> sendMessage(
    String text, 
    List<ChatMessage> history, {
    String? sessionId,
    String? contextCode,
  }) async {
    try {
      final body = {
        'message': text,
        'history': history.map((msg) => msg.toJson()).toList(),
        if (sessionId != null) 'sessionId': sessionId,
        if (contextCode != null) 'contextCode': contextCode,
      };

      final response = await http.post(
        Uri.parse('$baseUrl/chat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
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

  /// Confirme une action en attente
  Future<ChatMessage> confirmAction(
    String pendingConfirmationId,
    List<ChatMessage> history, {
    String? sessionId,
  }) async {
    try {
      final body = {
        'pendingConfirmationId': pendingConfirmationId,
        'history': history.map((msg) => msg.toJson()).toList(),
        if (sessionId != null) 'sessionId': sessionId,
      };

      final response = await http.post(
        Uri.parse('$baseUrl/chat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return ChatMessage.fromJson(jsonDecode(response.body));
      } else {
        throw Exception('Failed to confirm: ${response.statusCode}');
      }
    } catch (e) {
      return ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        role: 'model',
        content: 'Connection Error: Unable to confirm action.',
        type: 'error',
      );
    }
  }
}
