import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import '../data/models/whiteboard_stroke.dart';
import '../data/models/shared_file.dart';

/// RTM Message Types
enum RTMMessageType {
  whiteboardStroke,
  whiteboardClear,
  fileShare,
  fileRequest,
  cursorPosition,
  userJoined,
  userLeft,
}

/// RTM Message wrapper
class RTMMessage {
  final RTMMessageType type;
  final Map<String, dynamic> data;
  final String senderId;
  final DateTime timestamp;

  RTMMessage({
    required this.type,
    required this.data,
    required this.senderId,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
    'type': type.name,
    'data': data,
    'senderId': senderId,
    'timestamp': timestamp.millisecondsSinceEpoch,
  };

  factory RTMMessage.fromJson(Map<String, dynamic> json) => RTMMessage(
    type: RTMMessageType.values.firstWhere(
      (t) => t.name == json['type'],
      orElse: () => RTMMessageType.whiteboardStroke,
    ),
    data: json['data'] ?? {},
    senderId: json['senderId'] ?? '',
    timestamp: DateTime.fromMillisecondsSinceEpoch(json['timestamp'] ?? 0),
  );
}

// Mock RTM types for compatibility
class MockRtmMessage {
  final String text;
  MockRtmMessage(this.text);
}

class MockRtmMember {
  final String userId;
  MockRtmMember(this.userId);
}

/// RTM Service for real-time messaging in whiteboard (Mock implementation)
class RTMService {
  static RTMService? _instance;
  static RTMService get instance => _instance ??= RTMService._();
  RTMService._();

  // Mock client and channel
  dynamic _client;
  dynamic _channel;
  String? _currentChannelId;
  String? _currentUserId;
  bool _isConnected = false;

  // Event streams
  final StreamController<WhiteboardStroke> _strokeController =
      StreamController.broadcast();
  final StreamController<SharedFile> _fileController =
      StreamController.broadcast();
  final StreamController<String> _clearController =
      StreamController.broadcast();
  final StreamController<Map<String, dynamic>> _cursorController =
      StreamController.broadcast();
  final StreamController<List<String>> _usersController =
      StreamController.broadcast();

  // Public streams
  Stream<WhiteboardStroke> get onStrokeReceived => _strokeController.stream;
  Stream<SharedFile> get onFileReceived => _fileController.stream;
  Stream<String> get onBoardCleared => _clearController.stream;
  Stream<Map<String, dynamic>> get onCursorMoved => _cursorController.stream;
  Stream<List<String>> get onUsersChanged => _usersController.stream;

  // Connection status
  bool get isConnected => _isConnected;
  String? get currentChannelId => _currentChannelId;
  String? get currentUserId => _currentUserId;

  /// Initialize RTM client (Mock implementation)
  Future<bool> initialize(String appId) async {
    try {
      // Mock initialization
      _client = 'mock_client';
      _isConnected = true;
      developer.log('RTM Mock initialization successful');
      return true;
    } catch (e) {
      developer.log('RTM initialization failed: $e');
      return false;
    }
  }

  /// Login to RTM (Mock implementation)
  Future<bool> login(String userId, {String? token}) async {
    if (_client == null) return false;

    try {
      // Mock login
      _currentUserId = userId;
      developer.log('RTM Mock login successful for user: $userId');
      return true;
    } catch (e) {
      developer.log('RTM login failed: $e');
      return false;
    }
  }

  /// Join channel for whiteboard session (Mock implementation)
  Future<bool> joinChannel(String channelId) async {
    if (_client == null || _currentUserId == null) return false;

    try {
      // Mock channel join
      _channel = 'mock_channel';
      _currentChannelId = channelId;
      developer.log('Joined RTM Mock channel: $channelId');
      return true;
    } catch (e) {
      developer.log('Failed to join RTM channel: $e');
      return false;
    }
  }

  /// Send whiteboard stroke (Mock implementation)
  Future<bool> sendStroke(WhiteboardStroke stroke) async {
    if (_channel == null) return false;

    try {
      final message = RTMMessage(
        type: RTMMessageType.whiteboardStroke,
        data: stroke.toJson(),
        senderId: _currentUserId!,
        timestamp: DateTime.now(),
      );

      // Mock message sending
      developer.log('Mock: Sent stroke message');
      return true;
    } catch (e) {
      developer.log('Failed to send stroke: $e');
      return false;
    }
  }

  /// Send file share message (Mock implementation)
  Future<bool> sendFile(SharedFile file) async {
    if (_channel == null) return false;

    try {
      developer.log('Mock: Sent file message');
      return true;
    } catch (e) {
      developer.log('Failed to send file: $e');
      return false;
    }
  }

  /// Clear whiteboard (Mock implementation)
  Future<bool> clearBoard() async {
    if (_channel == null) return false;

    try {
      developer.log('Mock: Sent clear board message');
      return true;
    } catch (e) {
      developer.log('Failed to clear board: $e');
      return false;
    }
  }

  /// Send cursor position (Mock implementation)
  Future<bool> sendCursorPosition(double x, double y) async {
    if (_channel == null) return false;

    try {
      developer.log('Mock: Sent cursor position');
      return true;
    } catch (e) {
      developer.log('Failed to send cursor position: $e');
      return false;
    }
  }

  /// Get channel members
  Future<List<String>> getChannelMembers() async {
    if (_channel == null) return [];

    try {
      final members = await _channel!.getMembers();
      return members.map((m) => m.userId).toList();
    } catch (e) {
      developer.log('Failed to get members: $e');
      return [];
    }
  }

  /// Handle channel messages (Mock implementation)
  void _handleChannelMessage(MockRtmMessage message, String senderId) {
    try {
      final data = jsonDecode(message.text);
      final rtmMessage = RTMMessage.fromJson(data);

      // Ignore messages from self
      if (rtmMessage.senderId == _currentUserId) return;

      switch (rtmMessage.type) {
        case RTMMessageType.whiteboardStroke:
          final stroke = WhiteboardStroke.fromJson(rtmMessage.data);
          _strokeController.add(stroke);
          break;

        case RTMMessageType.fileShare:
          final file = SharedFile.fromJson(rtmMessage.data);
          _fileController.add(file);
          break;

        case RTMMessageType.whiteboardClear:
          _clearController.add(rtmMessage.data['clearedBy'] ?? '');
          break;

        case RTMMessageType.cursorPosition:
          _cursorController.add(rtmMessage.data);
          break;

        default:
          developer.log('Unknown message type: ${rtmMessage.type}');
      }
    } catch (e) {
      developer.log('Failed to handle channel message: $e');
    }
  }

  /// Handle direct messages (Mock implementation)
  void _handleDirectMessage(MockRtmMessage message, String peerId) {
    try {
      final data = jsonDecode(message.text);
      final rtmMessage = RTMMessage.fromJson(data);

      switch (rtmMessage.type) {
        case RTMMessageType.fileRequest:
          // Handle file requests
          developer.log('File request from $peerId');
          break;

        default:
          developer.log('Direct message from $peerId: ${rtmMessage.type}');
      }
    } catch (e) {
      developer.log('Failed to handle direct message: $e');
    }
  }

  /// Notify user change
  Future<void> _notifyUserChange() async {
    final members = await getChannelMembers();
    _usersController.add(members);
  }

  /// Leave channel
  Future<void> leaveChannel() async {
    if (_channel != null) {
      await _channel!.leave();
      _channel = null;
      _currentChannelId = null;
    }
  }

  /// Logout and cleanup
  Future<void> logout() async {
    await leaveChannel();

    if (_client != null) {
      await _client!.logout();
      _currentUserId = null;
      _isConnected = false;
    }
  }

  /// Dispose resources
  void dispose() {
    _strokeController.close();
    _fileController.close();
    _clearController.close();
    _cursorController.close();
    _usersController.close();
    logout();
  }
}
