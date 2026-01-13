import 'dart:math';

import 'package:flutter/material.dart';
// import 'package:zego_uikit_prebuilt_live_streaming/zego_uikit_prebuilt_live_streaming.dart'; // REMOVED - Migrated to Agora

class LiveStreamScreen extends StatefulWidget {
  const LiveStreamScreen({super.key});

  @override
  State<LiveStreamScreen> createState() => _LiveStreamScreenState();
}

class _LiveStreamScreenState extends State<LiveStreamScreen> {
  final TextEditingController _liveIDController = TextEditingController();
  final TextEditingController _userIDController = TextEditingController();
  final TextEditingController _userNameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Generate random user ID and name for demo purposes
    final random = Random();
    final userId = 'user_${random.nextInt(10000)}';
    final userName = 'User${random.nextInt(1000)}';

    _userIDController.text = userId;
    _userNameController.text = userName;
    _liveIDController.text = 'live_${random.nextInt(10000)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('ZeoCloud Live Streaming'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),
            const Text(
              'Welcome to ZeoCloud',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.deepPurple,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            const Text(
              'Start or join a live stream',
              style: TextStyle(fontSize: 16, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),

            // User ID Field
            TextField(
              controller: _userIDController,
              decoration: InputDecoration(
                labelText: 'User ID',
                prefixIcon: const Icon(Icons.person),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 16),

            // User Name Field
            TextField(
              controller: _userNameController,
              decoration: InputDecoration(
                labelText: 'User Name',
                prefixIcon: const Icon(Icons.account_circle),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 16),

            // Live ID Field
            TextField(
              controller: _liveIDController,
              decoration: InputDecoration(
                labelText: 'Live Stream ID',
                prefixIcon: const Icon(Icons.live_tv),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 30),

            // Start Live Stream Button
            ElevatedButton.icon(
              onPressed: () => _joinLiveStream(true),
              icon: const Icon(Icons.videocam, color: Colors.white),
              label: const Text(
                'Start Live Stream',
                style: TextStyle(color: Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Watch Live Stream Button
            ElevatedButton.icon(
              onPressed: () => _joinLiveStream(false),
              icon: const Icon(Icons.play_circle_filled, color: Colors.white),
              label: const Text(
                'Watch Live Stream',
                style: TextStyle(color: Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 30),

            // Info Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue[200]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info, color: Colors.blue[600]),
                      const SizedBox(width: 8),
                      Text(
                        'How it works:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue[800],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• Use the same Live Stream ID to join the same room',
                  ),
                  const Text('• Only one person can be the host per stream'),
                  const Text('• Others will join as audience members'),
                  const Text(
                    '• Fill in your details and tap a button to start!',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _joinLiveStream(bool isHost) {
    if (_liveIDController.text.isEmpty ||
        _userIDController.text.isEmpty ||
        _userNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in all fields'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LiveStreamPage(
          liveID: _liveIDController.text.trim(),
          userID: _userIDController.text.trim(),
          userName: _userNameController.text.trim(),
          isHost: isHost,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _liveIDController.dispose();
    _userIDController.dispose();
    _userNameController.dispose();
    super.dispose();
  }
}

class LiveStreamPage extends StatelessWidget {
  final String liveID;
  final String userID;
  final String userName;
  final bool isHost;

  const LiveStreamPage({
    super.key,
    required this.liveID,
    required this.userID,
    required this.userName,
    required this.isHost,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        child: Center(
          child: Text(
            'ZEGO Live Streaming Deprecated\nPlease use SuperBoard Module with Agora SDK',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
        ),
      ),
    );
  }
}
