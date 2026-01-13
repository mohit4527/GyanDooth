import 'package:flutter/material.dart';
import 'package:gyan_dooth/SuperBoard/superboard.dart';

/// Example integration of SuperBoard whiteboard into Agora session
class AgoraSessionWithWhiteboard extends StatefulWidget {
  final String userId;
  final String sessionId;
  final String agoraAppId;
  final String? rtmToken;

  const AgoraSessionWithWhiteboard({
    super.key,
    required this.userId,
    required this.sessionId,
    required this.agoraAppId,
    this.rtmToken,
  });

  @override
  State<AgoraSessionWithWhiteboard> createState() =>
      _AgoraSessionWithWhiteboardState();
}

class _AgoraSessionWithWhiteboardState
    extends State<AgoraSessionWithWhiteboard> {
  bool _showWhiteboard = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Class Session'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: () {
              setState(() {
                _showWhiteboard = !_showWhiteboard;
              });
            },
            icon: Icon(_showWhiteboard ? Icons.videocam : Icons.draw),
            tooltip: _showWhiteboard ? 'Show Video' : 'Show Whiteboard',
          ),
        ],
      ),
      body: _showWhiteboard ? _buildWhiteboard() : _buildVideoSession(),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          setState(() {
            _showWhiteboard = !_showWhiteboard;
          });
        },
        tooltip: _showWhiteboard ? 'Switch to Video' : 'Switch to Whiteboard',
        child: Icon(_showWhiteboard ? Icons.videocam : Icons.draw),
      ),
    );
  }

  /// Build whiteboard view
  Widget _buildWhiteboard() {
    return Container(
      color: Colors.grey[100],
      child: WhiteboardWidget( 
        userId: widget.userId,
        sessionId: widget.sessionId,
        agoraAppId: widget.agoraAppId,
        rtmToken: widget.rtmToken,
        width: double.infinity,
        height: double.infinity,
      ),
    );
  }

  /// Build video session view (placeholder - replace with your existing video UI)
  Widget _buildVideoSession() {
    return Container(
      color: Colors.black,
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.videocam, size: 64, color: Colors.white),
            SizedBox(height: 16),
            Text(
              'Video Session View',
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
            SizedBox(height: 8),
            Text(
              'Replace this with your existing Agora video UI',
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}

/// Example usage in your main app
class WhiteboardExampleApp extends StatelessWidget {
  const WhiteboardExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Whiteboard Example',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const AgoraSessionWithWhiteboard(
        userId: 'teacher_001',
        sessionId: 'class_session_001',
        agoraAppId: 'your_agora_app_id_here',
        rtmToken: null, // Add your RTM token if required
      ),
    );
  }
}

/// Quick integration example for existing agora_session_page.dart
/// 
/// Add this to your existing file:
/// 
/// 1. Import the SuperBoard package:
/// import '../SuperBoard/superboard.dart';
/// 
/// 2. Add a whiteboard toggle state:
/// bool _showWhiteboard = false;
/// 
/// 3. Replace your existing body with:
/// body: _showWhiteboard 
///   ? WhiteboardWidget(
///       userId: currentUser.userId,
///       sessionId: widget.sessionId,
///       agoraAppId: 'your_agora_app_id',
///       width: double.infinity,
///       height: double.infinity,
///     )
///   : your_existing_agora_ui_here,
/// 
/// 4. Add a toggle button:
/// FloatingActionButton(
///   onPressed: () => setState(() => _showWhiteboard = !_showWhiteboard),
///   child: Icon(_showWhiteboard ? Icons.videocam : Icons.draw),
/// )
/// 
/// That's it! Your existing video functionality will work alongside 
/// the new whiteboard system with real-time sync and file sharing.