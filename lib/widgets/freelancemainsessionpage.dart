import 'dart:async';
import 'package:flutter/material.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:fluttertoast/fluttertoast.dart';

/// Freelance Classroom Live Session Page
class FreelanceMainSessionPage extends StatefulWidget {
  final String channelName;
  final String agoraToken;
  final String classroomTitle;
  final bool isTeacher;

  const FreelanceMainSessionPage({
    super.key,
    required this.channelName,
    required this.agoraToken,
    required this.classroomTitle,
    this.isTeacher = false,
  });

  @override
  State<FreelanceMainSessionPage> createState() => _FreelanceMainSessionPageState();
}

class _FreelanceMainSessionPageState extends State<FreelanceMainSessionPage> {
  // Agora Engine
  RtcEngine? _rtcEngine;
  bool _isInitialized = false;
  bool _isInChannel = false;

  // Local user
  int _localUid = 0;
  bool _isLocalVideoEnabled = true;
  bool _isLocalAudioEnabled = true;

  // Remote users
  final Set<int> _remoteUids = {};
  final Map<int, bool> _remoteVideoStatus = {};
  final Map<int, bool> _remoteAudioStatus = {};

  // UI State
  bool _isLoading = true;
  String _statusMessage = 'Initializing...';
  
  // 🆕 Token retry attempts
  int _tokenRetryAttempts = 0;
  final int _maxTokenRetries = 2;

  @override
  void initState() {
    super.initState();
    print('🎥 === FREELANCE SESSION STARTING ===');
    print('📋 Channel: ${widget.channelName}');
    print('🔑 Token Length: ${widget.agoraToken.length}');
    print('🔑 Token: ${widget.agoraToken.substring(0, 20)}...');
    print('📚 Class: ${widget.classroomTitle}');
    print('👤 Role: ${widget.isTeacher ? "Teacher" : "Student"}');
    print('====================================');
    
    _initializeSession();
  }

  Future<void> _initializeSession() async {
    try {
      await _requestPermissions();
      await _initializeAgora();
      await _joinChannel();
    } catch (e) {
      print('❌ Session initialization failed: $e');
      _showError('Failed to start session: $e');
    }
  }

  Future<void> _requestPermissions() async {
    setState(() => _statusMessage = 'Requesting permissions...');
    
    final permissions = await [
      Permission.camera,
      Permission.microphone,
    ].request();
    
    final allGranted = permissions.values.every((status) => status.isGranted);
    
    if (!allGranted) {
      throw Exception('Camera and microphone permissions required');
    }
    
    print('✅ Permissions granted');
  }

  Future<void> _initializeAgora() async {
    setState(() => _statusMessage = 'Setting up video...');
    
    _rtcEngine = createAgoraRtcEngine();
    
    await _rtcEngine!.initialize(
      RtcEngineContext(
        appId: 'f51ece45c18e4d78bc317d201b6bc904',
        channelProfile: ChannelProfileType.channelProfileCommunication,
      ),
    );

    await _rtcEngine!.enableVideo();
    await _rtcEngine!.enableAudio();
    
    await _rtcEngine!.setVideoEncoderConfiguration(
      const VideoEncoderConfiguration(
        dimensions: VideoDimensions(width: 640, height: 480),
        frameRate: 15,
        bitrate: 0,
      ),
    );

    _rtcEngine!.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (RtcConnection connection, int elapsed) {
          print('🎉 === JOINED SUCCESSFULLY ===');
          print('✅ Channel: ${connection.channelId}');
          print('✅ UID: ${connection.localUid}');
          print('=============================');
          
          setState(() {
            _isInChannel = true;
            _localUid = connection.localUid ?? 0;
            _isLoading = false;
            _statusMessage = 'Connected';
          });
          
          _showToast('✅ Connected to live class!');
        },
        
        onUserJoined: (RtcConnection connection, int remoteUid, int elapsed) {
          print('👤 User joined: $remoteUid');
          
          setState(() {
            _remoteUids.add(remoteUid);
            _remoteVideoStatus[remoteUid] = true;
            _remoteAudioStatus[remoteUid] = true;
          });
          
          _showToast('👤 ${widget.isTeacher ? "Student" : "Teacher"} joined');
        },
        
        onUserOffline: (RtcConnection connection, int remoteUid, UserOfflineReasonType reason) {
          print('👋 User left: $remoteUid');
          
          setState(() {
            _remoteUids.remove(remoteUid);
            _remoteVideoStatus.remove(remoteUid);
            _remoteAudioStatus.remove(remoteUid);
          });
          
          _showToast('👋 ${widget.isTeacher ? "Student" : "Teacher"} left');
        },
        
        onRemoteVideoStateChanged: (
          RtcConnection connection,
          int remoteUid,
          RemoteVideoState state,
          RemoteVideoStateReason reason,
          int elapsed,
        ) {
          if (state == RemoteVideoState.remoteVideoStateDecoding) {
            setState(() => _remoteVideoStatus[remoteUid] = true);
          } else if (state == RemoteVideoState.remoteVideoStateStopped) {
            setState(() => _remoteVideoStatus[remoteUid] = false);
          }
        },
        
        onError: (ErrorCodeType err, String msg) {
          print('🚨 Agora Error: $err - $msg');
          
          // 🆕 Handle invalid token error
          if (err == ErrorCodeType.errInvalidToken) {
            print('❌ INVALID TOKEN DETECTED!');
            _handleInvalidToken();
          } else {
            _showToast('⚠️ Connection issue');
          }
        },
        
        onLeaveChannel: (RtcConnection connection, RtcStats stats) {
          print('👋 Left channel');
          setState(() {
            _isInChannel = false;
            _remoteUids.clear();
          });
        },
      ),
    );

    setState(() => _isInitialized = true);
    print('✅ Agora initialized');
  }

  Future<void> _joinChannel() async {
    setState(() => _statusMessage = 'Joining class...');
    
    // 🆕 Try with token first, then fallback to empty token
    String tokenToUse = widget.agoraToken;
    
    print('🔄 Attempting to join with provided token...');
    
    await _rtcEngine!.joinChannel(
      token: tokenToUse,
      channelId: widget.channelName,
      uid: 0, // Auto-assign UID
      options: const ChannelMediaOptions(
        channelProfile: ChannelProfileType.channelProfileCommunication,
        clientRoleType: ClientRoleType.clientRoleBroadcaster,
        autoSubscribeVideo: true,
        autoSubscribeAudio: true,
        publishCameraTrack: true,
        publishMicrophoneTrack: true,
      ),
    );
    
    print('📞 Join channel request sent...');
    
    // Set timeout to detect connection failure
    Timer(const Duration(seconds: 8), () {
      if (!_isInChannel && mounted) {
        print('⚠️ Connection timeout - token might be invalid');
        _handleConnectionTimeout();
      }
    });
  }

  // 🆕 Handle invalid token
  void _handleInvalidToken() {
    if (_tokenRetryAttempts >= _maxTokenRetries) {
      print('❌ Max token retries reached');
      _showError('Invalid token. Please contact support or try again later.');
      return;
    }
    
    _tokenRetryAttempts++;
    print('🔄 Token invalid, attempting fallback ($_tokenRetryAttempts/$_maxTokenRetries)...');
    
    _showToast('⚠️ Token issue, retrying...');
    
    // Try joining with empty token (testing mode)
    _joinWithEmptyToken();
  }

  // 🆕 Handle connection timeout
  void _handleConnectionTimeout() {
    if (!_isInChannel && _tokenRetryAttempts < _maxTokenRetries) {
      print('⚠️ Connection timeout detected, trying fallback...');
      _tokenRetryAttempts++;
      _joinWithEmptyToken();
    } else if (!_isInChannel) {
      _showError('Connection timeout. Please check:\n• Internet connection\n• Class is live\n• Try again later');
    }
  }

  // 🆕 Join with empty token (fallback for testing)
  Future<void> _joinWithEmptyToken() async {
    try {
      print('🔄 Attempting to join with empty token (testing mode)...');
      
      // Leave current channel first
      await _rtcEngine?.leaveChannel();
      await Future.delayed(const Duration(milliseconds: 500));
      
      // Rejoin with empty token
      await _rtcEngine!.joinChannel(
        token: '', // Empty token for testing
        channelId: widget.channelName,
        uid: 0,
        options: const ChannelMediaOptions(
          channelProfile: ChannelProfileType.channelProfileCommunication,
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
          autoSubscribeVideo: true,
          autoSubscribeAudio: true,
          publishCameraTrack: true,
          publishMicrophoneTrack: true,
        ),
      );
      
      print('✅ Fallback join attempt sent');
      _showToast('🔄 Retrying connection...');
      
    } catch (e) {
      print('❌ Fallback join failed: $e');
      _showError('Connection failed. Please try again later.');
    }
  }

  Future<void> _leaveSession() async {
    try {
      await _rtcEngine?.leaveChannel();
      await _rtcEngine?.release();
      print('✅ Session ended');
    } catch (e) {
      print('❌ Error leaving: $e');
    }
  }

  Future<void> _toggleVideo() async {
    setState(() => _isLocalVideoEnabled = !_isLocalVideoEnabled);
    await _rtcEngine?.enableLocalVideo(_isLocalVideoEnabled);
    _showToast(_isLocalVideoEnabled ? '📹 Video ON' : '📹 Video OFF');
  }

  Future<void> _toggleAudio() async {
    setState(() => _isLocalAudioEnabled = !_isLocalAudioEnabled);
    await _rtcEngine?.enableLocalAudio(_isLocalAudioEnabled);
    _showToast(_isLocalAudioEnabled ? '🎤 Audio ON' : '🎤 Audio OFF');
  }

  void _showToast(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
    );
  }

  void _showError(String message) {
    if (!mounted) return;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('❌ Connection Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Close session page
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<bool> _onWillPop() async {
    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave Class?'),
        content: const Text('Are you sure you want to leave the live class?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Leave', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    ) ?? false;

    if (shouldLeave) {
      await _leaveSession();
    }

    return shouldLeave;
  }

  @override
  void dispose() {
    _leaveSession();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.classroomTitle,
                style: const TextStyle(fontSize: 16, color: Colors.white),
              ),
              Text(
                _statusMessage,
                style: const TextStyle(fontSize: 12, color: Colors.white70),
              ),
            ],
          ),
          actions: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.people, size: 16, color: Colors.white),
                  const SizedBox(width: 4),
                  Text(
                    '${_remoteUids.length + 1}',
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          ],
        ),
        body: _isLoading
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(color: Colors.white),
                    const SizedBox(height: 16),
                    Text(
                      _statusMessage,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              )
            : _buildVideoView(),
        bottomNavigationBar: _isInChannel ? _buildControls() : null,
      ),
    );
  }

  Widget _buildVideoView() {
    final totalUsers = _remoteUids.length + 1;

    if (totalUsers == 1) {
      return _buildLocalVideo();
    } else if (totalUsers == 2) {
      return Column(
        children: [
          Expanded(child: _buildRemoteVideo(_remoteUids.first)),
          Expanded(child: _buildLocalVideo()),
        ],
      );
    } else {
      return GridView.builder(
        padding: const EdgeInsets.all(8),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 3 / 4,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
        ),
        itemCount: totalUsers,
        itemBuilder: (context, index) {
          if (index == 0) {
            return _buildLocalVideo();
          } else {
            final remoteUid = _remoteUids.elementAt(index - 1);
            return _buildRemoteVideo(remoteUid);
          }
        },
      );
    }
  }

  Widget _buildLocalVideo() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[900],
        border: Border.all(color: Colors.blue, width: 2),
      ),
      child: Stack(
        children: [
          _rtcEngine != null
              ? AgoraVideoView(
                  controller: VideoViewController(
                    rtcEngine: _rtcEngine!,
                    canvas: const VideoCanvas(uid: 0),
                  ),
                )
              : const Center(
                  child: Icon(Icons.person, size: 64, color: Colors.white54),
                ),
          
          Positioned(
            bottom: 8,
            left: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${widget.isTeacher ? "Teacher" : "Student"} (You)',
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ),
          
          Positioned(
            top: 8,
            right: 8,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!_isLocalVideoEnabled)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.videocam_off, color: Colors.white, size: 16),
                  ),
                const SizedBox(width: 4),
                if (!_isLocalAudioEnabled)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.mic_off, color: Colors.white, size: 16),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRemoteVideo(int uid) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[900],
        border: Border.all(color: Colors.white24, width: 1),
      ),
      child: Stack(
        children: [
          _rtcEngine != null
              ? AgoraVideoView(
                  controller: VideoViewController.remote(
                    rtcEngine: _rtcEngine!,
                    canvas: VideoCanvas(uid: uid),
                    connection: RtcConnection(channelId: widget.channelName),
                  ),
                )
              : const Center(
                  child: Icon(Icons.person, size: 64, color: Colors.white54),
                ),
          
          Positioned(
            bottom: 8,
            left: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                widget.isTeacher ? 'Student' : 'Teacher',
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControls() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.black87,
        border: Border(top: BorderSide(color: Colors.white24)),
      ),
      child: SafeArea(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildControlButton(
              icon: _isLocalVideoEnabled ? Icons.videocam : Icons.videocam_off,
              label: 'Video',
              onTap: _toggleVideo,
              isActive: _isLocalVideoEnabled,
            ),
            
            _buildControlButton(
              icon: _isLocalAudioEnabled ? Icons.mic : Icons.mic_off,
              label: 'Audio',
              onTap: _toggleAudio,
              isActive: _isLocalAudioEnabled,
            ),
            
            _buildControlButton(
              icon: Icons.call_end,
              label: 'Leave',
              onTap: () async {
                final shouldLeave = await _onWillPop();
                if (shouldLeave && mounted) {
                  Navigator.pop(context);
                }
              },
              isActive: false,
              color: Colors.red,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required bool isActive,
    Color? color,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: color ?? (isActive ? Colors.blue : Colors.white24),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 24),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}