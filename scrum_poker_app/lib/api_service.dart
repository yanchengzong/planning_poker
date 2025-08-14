import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';
import 'config/api_config.dart';

class ApiService {
  static String get baseUrl => ApiConfig.baseUrl;
  static String get wsUrl => '${ApiConfig.wsBaseUrl}/api/v1/ws';
  
  // WebSocket相关
  WebSocketChannel? _channel;
  StreamController<Map<String, dynamic>>? _messageController;
  
  // 创建房间
  static Future<Map<String, dynamic>> createRoom({
    required String roomName,
    required String creatorUsername,
    String? description,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/rooms/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': roomName,
          'description': description ?? '',
          'creator_username': creatorUsername,
        }),
      );
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('创建房间失败: ${response.body}');
      }
    } catch (e) {
      throw Exception('网络错误: $e');
    }
  }
  
  // 加入房间
  static Future<Map<String, dynamic>> joinRoom({
    required String roomCode,
    required String username,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/rooms/$roomCode/join'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'room_code': roomCode,
          'username': username,
        }),
      );
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('加入房间失败: ${response.body}');
      }
    } catch (e) {
      throw Exception('网络错误: $e');
    }
  }
  
  // 获取房间信息
  static Future<Map<String, dynamic>> getRoomInfo(String roomCode) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/rooms/$roomCode'),
      );
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('获取房间信息失败: ${response.body}');
      }
    } catch (e) {
      throw Exception('网络错误: $e');
    }
  }
  
  // 投票
  static Future<Map<String, dynamic>> castVote({
    required String roomCode,
    required String username,
    required String voteValue,
    required String storyDescription,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/rooms/$roomCode/vote?username=$username'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'vote_value': voteValue,
          'story_description': storyDescription,
        }),
      );
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('投票失败: ${response.body}');
      }
    } catch (e) {
      throw Exception('网络错误: $e');
    }
  }
  
  // 显示投票结果
  static Future<Map<String, dynamic>> revealVotes(String roomCode) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/rooms/$roomCode/reveal'),
      );
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('显示结果失败: ${response.body}');
      }
    } catch (e) {
      throw Exception('网络错误: $e');
    }
  }
  
  // 开始新故事
  static Future<Map<String, dynamic>> startNewStory({
    required String roomCode,
    required String story,
    String? ticket,
  }) async {
    try {
      final requestBody = {
        'story': story,
        if (ticket != null && ticket.isNotEmpty) 'ticket': ticket,
      };
      
      final response = await http.post(
        Uri.parse('$baseUrl/rooms/$roomCode/new-story'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('开始新故事失败: ${response.body}');
      }
    } catch (e) {
      throw Exception('网络错误: $e');
    }
  }
  
  // 重置投票
  static Future<Map<String, dynamic>> resetVoting(String roomCode) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/rooms/$roomCode/reset'),
      );
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('重置投票失败: ${response.body}');
      }
    } catch (e) {
      throw Exception('网络错误: $e');
    }
  }

  // 获取票号投票历史
  static Future<Map<String, dynamic>> getTicketHistory(String roomCode) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/rooms/$roomCode/tickets/history'),
      );
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('获取票号历史失败: ${response.body}');
      }
    } catch (e) {
      throw Exception('网络错误: $e');
    }
  }

  // 获取特定票号的投票
  static Future<Map<String, dynamic>> getTicketVotes(String roomCode, String ticketNumber) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/rooms/$roomCode/tickets/$ticketNumber/votes'),
      );
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('获取票号投票失败: ${response.body}');
      }
    } catch (e) {
      throw Exception('网络错误: $e');
    }
  }

  // 获取房间当前投票状态
  static Future<Map<String, dynamic>> getRoomVotes(String roomCode) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/rooms/$roomCode/votes'),
      );
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('获取房间投票失败: ${response.body}');
      }
    } catch (e) {
      throw Exception('网络错误: $e');
    }
  }
  
  // WebSocket连接
  void connectWebSocket(String roomCode, String username) {
    try {
      _messageController = StreamController<Map<String, dynamic>>.broadcast();
      
      final wsUri = Uri.parse('$wsUrl/$roomCode?username=$username');
      _channel = WebSocketChannel.connect(wsUri);
      
      _channel!.stream.listen(
        (message) {
          try {
            final data = jsonDecode(message);
            _messageController?.add(data);
          } catch (e) {
            print('解析WebSocket消息失败: $e');
          }
        },
        onError: (error) {
          print('WebSocket错误: $error');
        },
        onDone: () {
          print('WebSocket连接关闭');
        },
      );
      
      print('WebSocket连接成功: $roomCode');
    } catch (e) {
      print('WebSocket连接失败: $e');
    }
  }
  
  // 获取WebSocket消息流
  Stream<Map<String, dynamic>>? get messageStream => _messageController?.stream;
  
  // 发送WebSocket消息
  void sendMessage(Map<String, dynamic> message) {
    if (_channel != null) {
      _channel!.sink.add(jsonEncode(message));
    }
  }
  
  // 关闭WebSocket连接
  void disconnect() {
    _channel?.sink.close();
    _messageController?.close();
    _channel = null;
    _messageController = null;
  }
}
