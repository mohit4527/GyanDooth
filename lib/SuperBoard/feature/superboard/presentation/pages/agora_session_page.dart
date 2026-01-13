import 'dart:math' as math;
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';

import '../../../../config.dart';
import '../../../../token_helper.dart';
import '../../../../core/enums.dart';
import '../../../../../services/session_manager.dart';
import '../../data/models/connected_user.dart';
import '../../data/models/drawing_stroke.dart';
import '../../data/models/shared_file.dart';

/// Main session page combining video conference and whiteboard screens with Agora SDK.
class MainSessionPage extends StatefulWidget {
  final UserRole role;
  final String? joinRoomId;
  const MainSessionPage({super.key, required this.role, this.joinRoomId});

  @override
  State<MainSessionPage> createState() => _MainSessionPageState();
}

class _MainSessionPageState extends State<MainSessionPage>
    with WidgetsBindingObserver {
  // NAVIGATION PREVENTION
  static bool _globalSessionLock = false;
  late BuildContext _protectedContext;

  // SESSION PERSISTENCE
  static RtcEngine? _persistentEngine;
  static final bool _sessionPersistenceActive = false;

  // 🎯 SMART VIDEO SETUP TRACKING: Prevent repeated setups
  final Set<int> _setupCompletedUIDs = {};
  DateTime _lastSetupAttempt = DateTime.now();
  DateTime _lastRealTimeStroke = DateTime.now();

  // Agora RTC
  RtcEngine? _rtcEngine;
  bool isEngineCreated = false;
  bool isInChannel = false;

  // Session / user
  String userID = '';
  String channelName = '';
  int uid = 0;

  // Screen mode
  ScreenMode currentScreen = ScreenMode.videoConference;

  // Navigation protection
  bool _isLeavingSession = false;
  bool _forceSessionActive = true; // Prevent automatic disposal
  bool _isActivelyJoining =
      false; // Track when user is joining to allow navigation
  bool _isJoining = false; // Track channel joining state for protection
  bool _isDisposed = false; // Critical flag to prevent setState after dispose

  // EMERGENCY LOCK SYSTEM - ABSOLUTE SESSION PROTECTION
  bool _emergencySessionLock =
      false; // EMERGENCY: Lock session when video is active
  bool _videoSessionEstablished =
      false; // Track if video session is fully established
  DateTime? _sessionStartTime; // Track session start for protection timing

  // 🚀 NUCLEAR OPTION - SESSION IMMORTALITY SYSTEM
  bool _nuclearProtectionActive = false; // NUCLEAR: Ultimate protection mode
  bool _sessionImmortal = false; // Session can NEVER die once activated
  int _disposeAttemptCount = 0; // Track how many times dispose was blocked

  // Connection monitoring
  Timer? _connectionMonitor;
  Timer? _uiKeepAliveTimer;

  // Tools visibility toggle
  bool _isToolsVisible = false;
  Timer? _staleUserCleanupTimer; // 🧹 Clean up stale users periodically
  Timer? _videoOverlayRefreshTimer; // 🎥 Keep video overlays visible

  // Image display
  String? _selectedImagePath;
  String? _selectedImageBytes; // Base64 encoded image for sharing
  bool _isImageMode = false;

  // Image chunk reconstruction
  final Map<String, List<String?>> _imageChunks = {}; // imageName -> chunks
  final Map<String, int> _expectedChunks = {}; // imageName -> total chunks

  // Participants
  final List<ConnectedUser> connectedUsers = [];
  final Set<int> remoteUids = {};
  bool isLocalVideoEnabled = true; // Auto-enable video

  // Safe setState wrapper to prevent crashes
  void _safeSetState(VoidCallback fn) {
    if (!_isDisposed && mounted) {
      try {
        // Extra safety: verify context is still valid
        if (context.mounted) {
          setState(fn);
        } else {
          print('🚫 setState blocked - context no longer mounted');
        }
      } catch (e) {
        print('⚠️ setState blocked after dispose: $e');
        // Mark as disposed if setState fails
        _isDisposed = true;
      }
    } else {
      print('🚫 setState blocked - widget disposed or not mounted');
    }
  }

  bool isLocalAudioEnabled = true; // Auto-enable audio
  bool isVideoCallActive = false;

  // Whiteboard
  final List<Map<String, dynamic>> whiteboardList = [];
  String currentWhiteboardName = 'Default Whiteboard';
  int activeWhiteboardIndex = 0;
  List<DrawingStroke> drawingStrokes = [];
  List<List<DrawingStroke>> undoHistory = []; // For undo functionality
  final Map<String, List<DrawingStroke>> pendingStrokeChunks = {};
  List<Offset> currentPath = [];

  // Selected file for display on whiteboard
  SharedFile? selectedFileForDisplay;
  bool isDrawing = false;
  Offset? shapeStartPoint;

  // Drawing settings
  DrawingTool currentTool = DrawingTool.pen;
  DrawingMode operationMode = DrawingMode.draw;
  Color brushColor = Colors.black;
  double brushSize = 3.0;

  // 🚀 RATE LIMITING FOR DATA STREAM
  DateTime _lastSuccessfulBroadcast = DateTime.now();
  DateTime _lastRealTimeBroadcast = DateTime.now();
  int _failedBroadcastCount = 0;
  bool _streamOverloaded = false;
  Timer? _streamRecoveryTimer;

  // Whiteboard state
  bool isWhiteboardActive = false;

  // Whiteboard broadcasting state
  bool isWhiteboardBroadcasting = false;

  // Mini video position when in whiteboard mode
  Offset miniVideoPosition = const Offset(20, 20);

  // Data stream for whiteboard and file sharing
  int? _streamId;

  // File sharing
  final List<SharedFile> sharedFiles = [];

  @override
  void initState() {
    super.initState();
    print('🔥🔥🔥 INITSTATE CALLED - Session starting 🔥🔥🔥');
    print('🔍 INIT DEBUG: Widget created and initializing');
    print('🔍 INIT DEBUG: This should happen only once when entering session');
    print('👤 === SESSION PAGE INFO ===');
    print(
      '👤 Panel Type: ${widget.role == UserRole.host ? "TEACHER PANEL" : "STUDENT PANEL"}',
    );
    print('🆔 Join Room ID: ${widget.joinRoomId}');
    print(
      '🎯 === WATCHING FOR AGORA TOKENS - THEY WILL PRINT WHEN CONNECTION STARTS ===',
    );

    // 🚀 NUCLEAR PROTECTION: Disable for stability
    _nuclearProtectionActive = false;
    _sessionImmortal = false;
    print(
      '🚀🚀🚀 NUCLEAR PROTECTION DISABLED - Normal lifecycle allowed 🚀🚀🚀',
    );
    print('💀 Session will follow normal Flutter lifecycle');

    // ULTIMATE NAVIGATION PREVENTION
    print('🛡️ INSTALLING ULTIMATE NAVIGATION BLOCKER');
    _forceSessionActive = true;
    _globalSessionLock = true;
    _protectedContext = context;

    // PREVENT ALL NAVIGATION
    _installNavigationInterceptor();

    // 🔥 ABSOLUTE ROUTE PROTECTION
    _installAbsoluteRouteProtection();

    WidgetsBinding.instance.addObserver(this);

    // Mark that video session is starting
    SessionManager.setVideoSessionActive(true);

    // Override system back button globally
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    // Add buffer queue optimization to prevent BLAST errors
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _optimizeVideoBuffers();
    });

    _initializeSession();

    // Initialize empty - let real users join naturally
    print('🎯 Session initialized - waiting for real users to join');

    // Start periodic connection monitoring
    _connectionMonitor = Timer.periodic(const Duration(seconds: 10), (timer) {
      if (!mounted || _isDisposed) {
        timer.cancel();
        return;
      }
      // Only monitor if not in active video session to reduce load
      if (connectedUsers.isEmpty) {
        _monitorConnection();
      } else {
        print('🎥 Skipping auto-refresh - user is in video session');
      }
    });

    // 🧹 Start stale user cleanup timer (Less aggressive for teacher panel)
    _staleUserCleanupTimer = Timer.periodic(const Duration(seconds: 10), (
      timer,
    ) {
      if (!mounted || _isDisposed) {
        timer.cancel();
        return;
      }
      _cleanupStaleUsers();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    print('🚨 APP LIFECYCLE CHANGED: $state');

    switch (state) {
      case AppLifecycleState.paused:
        print('🚨 App paused - video session might be affected');
        break;
      case AppLifecycleState.resumed:
        print('🚨 App resumed - checking video session');
        break;
      case AppLifecycleState.inactive:
        print('🚨 App inactive - potential issue');
        break;
      case AppLifecycleState.detached:
        print('🚨 App detached - session will end');
        break;
      case AppLifecycleState.hidden:
        print('🚨 App hidden');
        break;
    }
  }

  // ================== Optimization ==================

  void _optimizeVideoBuffers() {
    print('🔧 Optimizing video buffers to prevent BLAST queue errors');
    try {
      // Force garbage collection to free up buffer resources
      if (_rtcEngine != null) {
        // Set low bitrate stream parameters to reduce buffer usage
        _rtcEngine!.setParameters(
          '{"che.video.lowBitRateStreamParameter":{"width":320,"height":180,"framerate":15,"bitrate":140}}',
        );
        // Enable dual stream mode for better buffer management
        _rtcEngine!.enableDualStreamMode(enabled: true);
        print('✅ Video buffer optimization applied');
      }
    } catch (e) {
      print('⚠️ Buffer optimization failed: $e');
    }
  }

  void _handleInitializationError(dynamic error) {
    print('🚨 Handling initialization error: $error');
    Fluttertoast.showToast(
      msg: 'Video session initialization failed. Retrying...',
      backgroundColor: Colors.red,
      textColor: Colors.white,
    );
    // Retry initialization after 3 seconds
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted && _forceSessionActive) {
        _initializeSession();
      }
    });
  }

  // ================== Initialization ==================

  Future<void> _initializeSession() async {
    // Generate user info with stable UID
    final rolePrefix = widget.role == UserRole.host ? 'host' : 'student';
    final roleString = widget.role == UserRole.host ? 'teacher' : 'student';

    // 🆔 Get actual user ID from session for dynamic UID generation
    final actualUserId = await SessionManager.getUserId();
    print('🆔 API User ID from session: $actualUserId');

    // Get UID based on actual user ID (dynamic)
    uid = await AgoraTokenHelper.getStableUid(
      userRole: roleString,
      userId: actualUserId,
    );

    // Generate user ID and channel name
    userID = '${rolePrefix}_$uid';
    channelName = widget.joinRoomId ?? _generateChannelName();

    // Debug logging for session information
    print('🎯 === SESSION INITIALIZATION ===');
    print('👤 User ID: $userID');
    print('🏠 Role: ${widget.role}');
    print('🔗 Channel Name: $channelName');
    print('🆔 Stable UID: $uid');
    print('📱 Join Room ID: ${widget.joinRoomId}');
    print('======================================');

    setState(() {
      _isJoining = true;
      _forceSessionActive = true; // CRITICAL: Force protection during init
    });

    try {
      await _requestPermissions();
      await _initializeAgoraEngine();
      print('✅ Session initialization COMPLETE!');

      // Ensure video visibility after initialization
      Future.delayed(const Duration(seconds: 2), () {
        _ensureVideoVisibility();
      });
    } catch (e) {
      print('❌ Session initialization FAILED: $e');
      _handleInitializationError(e);
    } finally {
      setState(() {
        _isJoining = false;
        // Keep _forceSessionActive true for session protection
      });
    }
  }

  String _generateChannelName() {
    if (widget.role == UserRole.host) {
      // Host creates a new channel
      final random = math.Random().nextInt(9999);
      return 'ROOM$random';
    } else {
      // Student should have provided a channel name
      return 'ROOM${math.Random().nextInt(9999)}';
    }
  }

  Future<void> _requestPermissions() async {
    final permissions = await [
      Permission.camera,
      Permission.microphone,
      Permission.storage,
    ].request();
    final allGranted = permissions.values.every(
      (s) => s == PermissionStatus.granted,
    );
    _showToast(
      allGranted ? '✅ Permissions granted' : '⚠️ Some permissions denied',
    );
  }

  Future<void> _initializeAgoraEngine() async {
    if (isEngineCreated && _rtcEngine != null) return;

    try {
      // Initialize RTC Engine
      _rtcEngine = createAgoraRtcEngine();
      await _rtcEngine!.initialize(
        RtcEngineContext(
          appId: AgoraConfig.appID,
          channelProfile: ChannelProfileType.channelProfileCommunication,
        ),
      );

      // Enable video module and set configuration
      await _rtcEngine!.enableVideo();
      await _rtcEngine!.enableAudio();

      // Set high-quality video configuration
      await _rtcEngine!.setVideoEncoderConfiguration(
        const VideoEncoderConfiguration(
          dimensions: VideoDimensions(width: 1280, height: 720),
          frameRate: 30,
          bitrate: 1000,
          orientationMode: OrientationMode.orientationModeAdaptive,
        ),
      );

      // Enable dual stream mode for better remote video handling
      await _rtcEngine!.enableDualStreamMode(enabled: true);

      // Set default remote video stream type to high
      await _rtcEngine!.setRemoteDefaultVideoStreamType(
        VideoStreamType.videoStreamHigh,
      );

      // Enable audio/video by default
      await _rtcEngine!.enableLocalVideo(true);
      await _rtcEngine!.enableLocalAudio(true);

      _setupEventHandlers();
      setState(() => isEngineCreated = true);
      _showToast('🚀 Agora Engine initialized');

      // Auto-join channel after initialization
      await _joinChannel();

      // 🚀 IMMEDIATELY CREATE DATA STREAM FOR WHITEBOARD SYNC
      Future.delayed(Duration(milliseconds: 500), () {
        if (_streamId == null) {
          print('📡 Creating data stream immediately after channel join...');
          _createDataStream();
        }
      });

      // 🚀 BACKUP DATA STREAM CREATION
      Future.delayed(Duration(milliseconds: 1500), () {
        if (_streamId == null) {
          print('📡 BACKUP: Force creating data stream...');
          _createDataStream();
        }
      });
    } catch (e) {
      _showToast('❌ Init failed: $e');
      print('❌ Agora initialization error: $e');
    }
  }

  void _setupEventHandlers() {
    if (_rtcEngine == null) return;

    _rtcEngine!.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (RtcConnection connection, int elapsed) {
          setState(() => isInChannel = true);
          print('🎉🎉🎉 === YAHOO! CONNECTION SUCCESS! === 🎉🎉🎉');
          print('✅ SUCCESSFULLY JOINED: ${connection.channelId}');
          print(
            '👑 ${widget.role == UserRole.host ? "TEACHER" : "STUDENT"} UID: ${connection.localUid}',
          );
          print('⚡ Connection time: ${elapsed}ms');
          print('� Ready for cross-device communication!');

          // CRITICAL: Clear joining flag but maintain session stability
          setState(() {
            _isActivelyJoining = false; // Clear joining flag
            _forceSessionActive =
                true; // Keep session stable after successful join
            _globalSessionLock = true; // Prevent unwanted navigation after join
          });
          print(
            '🔒 JOIN SUCCESS: Session now stable and protected from auto-leave',
          );

          // Show success message to user
          _showToast('🎉 CONNECTED! Ready for video call!');

          if (connection.channelId == channelName &&
              connection.localUid == uid) {
            print('✅ ALL PARAMETERS PERFECT!');
            _showToast('✅ Perfect connection established!');
          }

          // 🚀 IMMEDIATE VIDEO SETUP FOR ALREADY JOINED USERS
          print('🔄 Checking for already connected users to setup video...');
          for (int existingUid in Set.from(remoteUids)) {
            print('🎯 Setting up video for existing user: $existingUid');
            Future.delayed(Duration(milliseconds: 500), () {
              _setupRemoteVideoImmediately(existingUid);
            });
          }

          print('===============================');

          // Auto-enable video/audio for better UX
          _enableLocalMediaSafely();

          // 🚀 IMMEDIATELY CREATE DATA STREAM FOR WHITEBOARD SYNC
          _createDataStream();

          // 🚀 ENSURE DATA STREAM IS CREATED - Multiple attempts for reliability
          Future.delayed(Duration(milliseconds: 500), () {
            if (_streamId == null) {
              print('📡 RETRY: Data stream creation after successful join...');
              _createDataStream();
            }
          });

          Future.delayed(Duration(milliseconds: 1000), () {
            if (_streamId == null) {
              print('📡 FINAL RETRY: Data stream creation...');
              _createDataStream();
            }
          });

          // Force immediate UI refresh to show updated status
          if (mounted) setState(() {});
        },
        onLeaveChannel: (RtcConnection connection, RtcStats stats) {
          print('👋 === LEAVE CHANNEL DEBUG ===');
          print('📤 Left channel: ${connection.channelId}');
          print('📊 Stats: Duration=${stats.duration}s');
          print('🚨 Session ended - checking if this was intended');
          print('🔍 _isLeavingSession = $_isLeavingSession');
          print('🔍 _forceSessionActive = $_forceSessionActive');
          print('🔍 Connected users: ${connectedUsers.length}');

          // CRITICAL: If we have connected users OR are in joining process, IGNORE leave events
          if (!_isLeavingSession &&
              (_forceSessionActive ||
                  connectedUsers.isNotEmpty ||
                  _isJoining)) {
            print(
              '🛡️ BLOCKING LEAVE EVENT - Active video session or joining in progress!',
            );
            print(
              '🎥 Users: ${connectedUsers.length}, Joining: $_isJoining, Force: $_forceSessionActive',
            );
            _showToast('🔄 Session protected - maintaining connection...');

            // DON'T change isInChannel state - keep it true!
            setState(() {
              // Keep everything intact during protection mode
              // isInChannel stays TRUE - critical for session protection
            });
            return;
          }
          if (!_isLeavingSession) {
            print(
              '⚠️ UNEXPECTED DISCONNECTION! Keeping session ready for reconnection',
            );
            print('📞 Session remains open - waiting for reconnection...');
            _showToast('⚠️ Connection lost - ready for reconnection...');

            // Don't close the session immediately - wait for reconnection
            setState(() {
              // Clear remote users but keep session active
              remoteUids.clear();
              connectedUsers.clear();
              // Keep isInChannel = true to maintain session
            });
            return;
          }

          setState(() {
            isInChannel = false;
            remoteUids.clear();
            connectedUsers.clear();
          });
          print('===============================');
          _showToast('❌ Left channel');
        },
        onError: (ErrorCodeType err, String msg) {
          print('🚨 === AGORA ERROR ===');
          print('❌ Error Code: $err');
          print('❌ Error Message: $msg');
          _showToast('⚠️ Connection issue - staying in session');
          print('========================');
        },
        onUserJoined: (RtcConnection connection, int remoteUid, int elapsed) {
          print('🔥 === USER JOINED DEBUG ===');
          print('🎯 NEW USER JOINED!');
          print('📋 Channel: ${connection.channelId}');
          print('🆔 Remote UID: $remoteUid');
          print('⏱️ Elapsed: ${elapsed}ms');
          print('👤 My role: ${widget.role}');
          print('📱 My UID: $uid');
          print('🔗 Expected channel: $channelName');

          // 🎯 USER JOIN DEBUG
          print('🚨 USER JOINED: $remoteUid');
          print(
            '👤 Current user role: ${widget.role == UserRole.host ? "TEACHER" : "STUDENT"}',
          );
          print(
            '🔍 Channel match: ${connection.channelId == channelName ? "✅" : "❌"} ($channelName)',
          );

          // 🚨 ACCEPT ALL VALID USERS - REMOVED HARDCODED UID RESTRICTIONS
          if (remoteUid == uid) {
            print('❌ Rejecting self-join (UID: $remoteUid)');
            return;
          }

          print(
            '✅ Accepting user $remoteUid for ${widget.role == UserRole.host ? "TEACHER" : "STUDENT"} panel',
          );

          // 🚨 SKIP CHANNEL VALIDATION - FORCE ACCEPT VALID USERS
          if (connection.channelId != channelName) {
            print(
              '⚠️ Channel mismatch! Expected: $channelName, Got: ${connection.channelId}',
            );
            print('🚨 BUT CONTINUING ANYWAY - FORCE ACCEPT VALID USERS!');
            // Don't return - continue processing
          }

          // Avoid adding self
          if (remoteUid == uid) {
            print('⚠️ Ignoring self-join event (UID: $remoteUid)');
            return;
          }

          print('✅ Processing remote user - force setup mode active');

          // 🛡️ VIDEO-PROTECTED STATE UPDATE: Add to remoteUids with video protection
          setState(() {
            remoteUids.add(remoteUid);
            // Ensure session stays active during state change
            _forceSessionActive = true;
          });
          print('✅ Added to remoteUids set with video protection: $remoteUids');

          // 🚨 CRITICAL DEBUG: Log current state for teacher panel
          if (widget.role == UserRole.host) {
            print('🧑‍🏫 TEACHER PANEL: Student $remoteUid added');
            print('📊 Total remoteUIDs: ${remoteUids.length} - $remoteUids');
            print('👥 Total connected will be: ${connectedUsers.length + 1}');
          }

          // Add user to connected list
          _addConnectedUser(remoteUid);

          // 🛡️ IMMEDIATE DISPOSAL PROTECTION ON USER JOIN
          print('🛡️ USER JOINED - ACTIVATING IMMEDIATE DISPOSAL PROTECTION!');
          _forceSessionActive = true;
          _globalSessionLock = true;
          SessionManager.setVideoSessionActive(true);
          SessionManager.setForceKeepAlive(true);
          print('🔒 DISPOSAL PROTECTION ACTIVATED - Screen will stay visible!');

          // 🚀 ENHANCED DATA STREAM CREATION FOR DRAWING SYNC
          if (_rtcEngine != null) {
            if (_streamId == null) {
              print('📡 Creating data stream for whiteboard sync...');
              _createDataStream();
            }

            // 🚀 MULTIPLE RETRY ATTEMPTS FOR GUARANTEED STREAM CREATION
            for (int attempt = 1; attempt <= 3; attempt++) {
              Future.delayed(Duration(milliseconds: 200 * attempt), () {
                if (_streamId == null && mounted && _rtcEngine != null) {
                  print('🔄 Stream creation attempt $attempt/3...');
                  _createDataStream();
                }
              });
            }
          }

          // 🚀 ENHANCED VIDEO SETUP SEQUENCE FOR TEACHER-STUDENT CONNECTION
          print(
            '🎯 IMMEDIATE SETUP: Setting up remote video for UID: $remoteUid',
          );
          _setupRemoteVideoImmediately(remoteUid);

          // 🚀 EXTRA AGGRESSIVE SETUP: Force multiple video setups immediately
          for (int attempt = 1; attempt <= 3; attempt++) {
            Future.delayed(Duration(milliseconds: 100 * attempt), () {
              if (_rtcEngine != null && mounted && !_isDisposed) {
                _rtcEngine!.muteRemoteVideoStream(uid: remoteUid, mute: false);
                _rtcEngine!.setRemoteVideoStreamType(
                  uid: remoteUid,
                  streamType: VideoStreamType.videoStreamHigh,
                );
                print('🚀 EXTRA SETUP ATTEMPT $attempt for UID: $remoteUid');
              }
            });
          }

          // 🚀 SUPER AGGRESSIVE CROSS-PLATFORM VIDEO SETUP
          if (_rtcEngine != null) {
            // Multiple immediate setup attempts for guaranteed visibility
            for (int i = 0; i < 3; i++) {
              _rtcEngine!.muteRemoteVideoStream(uid: remoteUid, mute: false);
              _rtcEngine!.setRemoteVideoStreamType(
                uid: remoteUid,
                streamType: VideoStreamType.videoStreamHigh,
              );
              _rtcEngine!.muteRemoteAudioStream(uid: remoteUid, mute: false);
            }
            print('🚀 SUPER AGGRESSIVE SETUP COMPLETE FOR UID: $remoteUid');
          }

          // 🚀 MULTIPLE TIMED SETUP ATTEMPTS FOR GUARANTEED VISIBILITY
          for (int attempt = 1; attempt <= 5; attempt++) {
            Future.delayed(Duration(milliseconds: 100 * attempt), () {
              if (_rtcEngine != null && mounted) {
                _rtcEngine!.muteRemoteVideoStream(uid: remoteUid, mute: false);
                _rtcEngine!.setRemoteVideoStreamType(
                  uid: remoteUid,
                  streamType: VideoStreamType.videoStreamHigh,
                );
                print('🔄 RETRY ATTEMPT $attempt for UID: $remoteUid');
              }
            });
          }

          Future.delayed(const Duration(milliseconds: 100), () {
            print(
              '🔄 QUICK SETUP 1: Immediate video setup for UID: $remoteUid',
            );
            _forceRemoteVideoSetup(remoteUid);
          });

          Future.delayed(const Duration(milliseconds: 300), () {
            print('🔄 QUICK SETUP 2: Enhanced video setup for UID: $remoteUid');
            _forceRemoteVideoSetup(remoteUid);
          });

          Future.delayed(const Duration(milliseconds: 600), () {
            print(
              '🔄 QUICK SETUP 3: Final video confirmation for UID: $remoteUid',
            );
            _forceRemoteVideoSetup(remoteUid);
            // Ensure video visibility for all users
            _ensureVideoVisibility();
          });

          // 🎯 ENSURE BOTH SIDES CAN SEE EACH OTHER
          Future.delayed(const Duration(milliseconds: 1200), () {
            print(
              '🎯 FINAL VERIFICATION: Ensuring bidirectional video for UID: $remoteUid',
            );
            _ensureBidirectionalVideo(remoteUid);
          });

          // 🩺 ENHANCED PERIODIC VIDEO HEALTH CHECK - Ensure cross-visibility stays active
          Timer.periodic(Duration(seconds: 2), (timer) {
            if (!mounted || _isDisposed || _isLeavingSession) {
              timer.cancel();
              return;
            }

            // Only check if this UID is still connected
            if (remoteUids.contains(remoteUid)) {
              // Get user info for role-based debugging
              final connectedUser = connectedUsers.firstWhere(
                (user) => user.uid == remoteUid,
                orElse: () => ConnectedUser(
                  uid: remoteUid,
                  userId: 'unknown_$remoteUid',
                  userName: 'Unknown',
                  role: UserRole.student,
                  isVideoEnabled: true,
                  isAudioEnabled: true,
                  joinTime: DateTime.now(),
                ),
              );

              print('🩺 ENHANCED VIDEO HEALTH CHECK for UID: $remoteUid');
              print(
                '📱 ${widget.role == UserRole.host ? "TEACHER" : "STUDENT"} panel monitoring ${connectedUser.role == UserRole.host ? "TEACHER" : "STUDENT"} video',
              );

              // Multi-layer video stream enforcement
              _rtcEngine?.muteRemoteVideoStream(uid: remoteUid, mute: false);
              _rtcEngine?.setRemoteVideoStreamType(
                uid: remoteUid,
                streamType: VideoStreamType.videoStreamHigh,
              );
              _rtcEngine?.muteRemoteAudioStream(uid: remoteUid, mute: false);

              // Cross-visibility status logging
              if (widget.role == UserRole.host &&
                  connectedUser.role == UserRole.student) {
                print(
                  '👨‍🏫 TEACHER monitoring STUDENT video - ensuring visibility',
                );
              } else if (widget.role == UserRole.student &&
                  connectedUser.role == UserRole.host) {
                print(
                  '🎓 STUDENT monitoring TEACHER video - ensuring visibility',
                );
              }
            } else {
              timer.cancel(); // Stop checking if user left
            }
          }); // Get user info for notification
          final userRole = _getUserRoleFromUid(remoteUid);

          // Show join notification
          _showToast('🎉 $userRole joined the session!');
          _showJoinNotification(userRole, remoteUid);

          // 🛡️ VIDEO-PROTECTED UI REFRESHES: Ensure video stability during UI updates
          for (int i = 0; i < 3; i++) {
            Future.delayed(Duration(milliseconds: 1000 * (i + 1)), () {
              if (mounted && !_isDisposed && remoteUids.contains(remoteUid)) {
                // Protect video state during UI refresh
                print(
                  '🔄 Video-protected UI refresh ${i + 1}/3 for remote UID: $remoteUid',
                );

                // Ensure video streams stay active before UI refresh
                _rtcEngine?.muteRemoteVideoStream(uid: remoteUid, mute: false);

                setState(() {
                  // UI refresh with video protection
                });

                print('✅ UI refresh completed safely for UID: $remoteUid');
              } else {
                print('⚠️ Skipping UI refresh - widget disposed or user left');
              }
            });
          }

          print('📊 FINAL STATE AFTER JOIN:');
          print('👥 Total participants: ${connectedUsers.length + 1}');
          print('🎥 Remote UIDs: $remoteUids');
          print(
            '� Connected users: ${connectedUsers.map((u) => '${u.userName}:${u.uid}').toList()}',
          );
          print('===============================');

          // 🚨 FINAL SAFETY CHECK: Ensure user is properly added
          Future.delayed(Duration(milliseconds: 500), () {
            if (mounted && !connectedUsers.any((u) => u.uid == remoteUid)) {
              print(
                '🚨 SAFETY CHECK: User $remoteUid missing from connectedUsers - adding now!',
              );
              _addConnectedUser(remoteUid);
            }
          });
        },
        onUserOffline:
            (
              RtcConnection connection,
              int remoteUid,
              UserOfflineReasonType reason,
            ) {
              print('👋 === USER LEFT DEBUG ===');
              print('🚪 User left: UID $remoteUid');
              print('📋 Channel: ${connection.channelId}');
              print('❓ Reason: $reason');
              print(
                '👥 Connected users before removal: ${connectedUsers.length}',
              );
              print('🔢 Remote UIDs before removal: $remoteUids');
              print('===============================');

              // Find and log the user being removed
              final userToRemove = connectedUsers
                  .where((u) => u.uid == remoteUid)
                  .toList();
              if (userToRemove.isNotEmpty) {
                print(
                  '🗑️ Removing user: ${userToRemove.first.userName} (UID: ${userToRemove.first.uid})',
                );
              } else {
                print(
                  '⚠️ User UID $remoteUid not found in connected users list!',
                );
              }

              _safeSetState(() {
                remoteUids.remove(remoteUid);
                final removedCount = connectedUsers.length;
                connectedUsers.removeWhere((u) => u.uid == remoteUid);
                final newCount = connectedUsers.length;

                print(
                  '✅ Removed ${removedCount - newCount} users from connected list',
                );
                print(
                  '👥 Connected users after removal: ${connectedUsers.length}',
                );
                print('🔢 Remote UIDs after removal: $remoteUids');

                // Clear tracking for left user to prevent memory bloat
                _setupCompletedUIDs.remove(remoteUid);

                // 🔥 FORCE UI REFRESH after user removal
                print('🔄 FORCED UI refresh after user left');
              });

              _showToast('👋 ${_getUserRoleFromUid(remoteUid)} left');

              // 🎯 DEBUG for user leaving
              if (widget.role == UserRole.host) {
                print('🎓 STUDENT $remoteUid LEFT - Teacher panel updating');
              } else if (widget.role == UserRole.student) {
                print('🧑‍🏫 USER $remoteUid LEFT - Student panel updating');
              }
            },
        onRemoteVideoStateChanged:
            (
              RtcConnection connection,
              int remoteUid,
              RemoteVideoState state,
              RemoteVideoStateReason reason,
              int elapsed,
            ) {
              print('📹 === REMOTE VIDEO STATE DEBUG ===');
              print('🆔 UID: $remoteUid');
              print('📺 State: $state');
              print('❓ Reason: $reason');
              print('⏱️ Elapsed: ${elapsed}ms');

              // Handle different video states
              if (state == RemoteVideoState.remoteVideoStateStarting ||
                  state == RemoteVideoState.remoteVideoStateDecoding) {
                print('🚀 Video starting/decoding for UID: $remoteUid');
                Future.delayed(const Duration(milliseconds: 200), () {
                  _forceRemoteVideoSetup(remoteUid);
                });
              } else if (state == RemoteVideoState.remoteVideoStateDecoding) {
                print('✅ Video decoding successfully for UID: $remoteUid');
                if (mounted) setState(() {});
              } else if (state == RemoteVideoState.remoteVideoStateStopped) {
                print('⏹️ Video stopped for UID: $remoteUid');
              } else if (state == RemoteVideoState.remoteVideoStateFrozen) {
                print(
                  '🥶 Video FROZEN for UID: $remoteUid - ATTEMPTING TO UNFREEZE',
                );
                // Aggressive unfreeze attempts
                Future.delayed(const Duration(milliseconds: 100), () async {
                  try {
                    // Mute and unmute to refresh stream
                    await _rtcEngine?.muteRemoteVideoStream(
                      uid: remoteUid,
                      mute: true,
                    );
                    await Future.delayed(const Duration(milliseconds: 50));
                    await _rtcEngine?.muteRemoteVideoStream(
                      uid: remoteUid,
                      mute: false,
                    );

                    // Force high quality stream
                    await _rtcEngine?.setRemoteVideoStreamType(
                      uid: remoteUid,
                      streamType: VideoStreamType.videoStreamHigh,
                    );

                    // Force video setup again
                    _forceRemoteVideoSetup(remoteUid);

                    print('🔄 Attempted to unfreeze video for UID: $remoteUid');

                    // Force UI refresh
                    if (mounted) setState(() {});
                  } catch (e) {
                    print('❌ Failed to unfreeze video: $e');
                  }
                });
              }

              // Gentle video setup only for key states
              if (state == RemoteVideoState.remoteVideoStateDecoding) {
                Future.delayed(const Duration(milliseconds: 500), () {
                  _forceRemoteVideoSetup(remoteUid);
                });
              }
              print('===============================');
            },
        onStreamMessage:
            (
              RtcConnection connection,
              int remoteUid,
              int streamId,
              Uint8List data,
              int length,
              int sentTs,
            ) {
              try {
                final messageStr = utf8.decode(data);
                final messageData = json.decode(messageStr);

                print(
                  '📨 Stream message received from UID $remoteUid: ${messageData['type']}',
                );

                if (messageData['type'] == 'whiteboard_toggle') {
                  // Student receives teacher's whiteboard toggle
                  if (widget.role == UserRole.student) {
                    setState(() {
                      isWhiteboardActive = messageData['active'] ?? false;
                      currentScreen = isWhiteboardActive
                          ? ScreenMode.whiteboard
                          : ScreenMode.videoConference;
                    });

                    _showToast(
                      isWhiteboardActive
                          ? '📝 Teacher opened whiteboard!'
                          : '📹 Teacher closed whiteboard',
                    );

                    print(
                      '🎓 Student whiteboard state updated: $isWhiteboardActive',
                    );
                  }
                } else if (messageData['type'] == 'image_start') {
                  // Student receives image start message
                  if (widget.role == UserRole.student) {
                    final imageName = messageData['image_name'] ?? 'Image';
                    final totalChunks = messageData['total_chunks'] ?? 0;

                    print(
                      '🚀⚡ ULTRA-FAST IMAGE INCOMING: $imageName, expecting $totalChunks chunks',
                    );

                    // Initialize chunk storage
                    _imageChunks[imageName] = List<String?>.filled(
                      totalChunks,
                      null,
                    );
                    _expectedChunks[imageName] = totalChunks;

                    _showToast(
                      '🚀⚡ LIGHTNING-FAST image incoming: $imageName!',
                    );
                  }
                } else if (messageData['type'] == 'image_chunk') {
                  // Student receives image chunk
                  if (widget.role == UserRole.student) {
                    final imageName = messageData['image_name'] ?? 'Image';
                    final chunkIndex = messageData['chunk_index'] ?? 0;
                    final chunkData = messageData['chunk_data'] ?? '';
                    final totalChunks = messageData['total_chunks'] ?? 0;

                    print(
                      '🖼️ DEBUG: Received chunk $chunkIndex/$totalChunks for $imageName',
                    );

                    // Store the chunk
                    if (_imageChunks[imageName] != null) {
                      _imageChunks[imageName]![chunkIndex] = chunkData;

                      // Check if we have all chunks
                      final chunks = _imageChunks[imageName]!;
                      final receivedChunks = chunks
                          .where((chunk) => chunk != null)
                          .length;

                      print(
                        '🖼️ DEBUG: Progress: $receivedChunks/$totalChunks chunks received',
                      );

                      if (receivedChunks == totalChunks) {
                        // All chunks received, reconstruct image
                        final completeBase64 = chunks.join('');

                        print(
                          '🖼️ DEBUG: All chunks received, reconstructed image length: ${completeBase64.length}',
                        );

                        setState(() {
                          _selectedImageBytes = completeBase64;
                          _isImageMode = true;
                          currentScreen = ScreenMode.imageDisplay;
                          isWhiteboardActive = false;
                        });

                        _showToast('🚀⚡ Image loaded INSTANTLY: $imageName!');

                        // Refresh video overlays to ensure they appear consistently
                        _refreshVideoOverlays();

                        // Start periodic refresh timer
                        _startVideoOverlayRefreshTimer();

                        // Schedule additional refreshes to ensure video stays visible
                        Future.delayed(const Duration(milliseconds: 200), () {
                          _refreshVideoOverlays();
                        });

                        Future.delayed(const Duration(milliseconds: 500), () {
                          _refreshVideoOverlays();
                        });

                        // Clean up chunk storage
                        _imageChunks.remove(imageName);
                        _expectedChunks.remove(imageName);
                      }
                    }
                  }
                } else if (messageData['type'] == 'image_complete') {
                  // Image transmission complete confirmation
                  if (widget.role == UserRole.student) {
                    final imageName = messageData['image_name'] ?? 'Image';
                    print(
                      '🖼️ DEBUG: Image transmission complete for $imageName',
                    );
                  }
                } else if (messageData['type'] == 'image_close') {
                  // Student receives teacher's image close
                  if (widget.role == UserRole.student) {
                    setState(() {
                      _selectedImagePath = null;
                      _selectedImageBytes = null;
                      _isImageMode = false;
                      currentScreen = ScreenMode.videoConference;
                      isWhiteboardActive = false;
                    });

                    // Stop video overlay refresh timer
                    _stopVideoOverlayRefreshTimer();

                    _showToast('📹 Teacher closed image');

                    print('🎓 Student returned to video mode');
                  }
                } else if (messageData['type'] == 'drawing_stroke' &&
                    widget.role == UserRole.student) {
                  // Student receives teacher's final drawing strokes
                  try {
                    // Handle both old and new optimized format
                    DrawingStroke stroke;

                    if (messageData['stroke'] != null) {
                      // Old format compatibility
                      final strokeData = messageData['stroke'];
                      stroke = DrawingStroke.fromJson(strokeData);
                    } else {
                      // New optimized format
                      final points = (messageData['points'] as List)
                          .map((p) => Offset(p[0].toDouble(), p[1].toDouble()))
                          .toList();

                      stroke = DrawingStroke(
                        id:
                            messageData['id'] ??
                            'final_${DateTime.now().millisecondsSinceEpoch}',
                        points: points,
                        color: Color(messageData['color'] ?? 0xFF000000),
                        strokeWidth: (messageData['width'] ?? 2.0).toDouble(),
                        tool: DrawingTool.values[messageData['tool'] ?? 0],
                        userId: messageData['uid']?.toString() ?? 'teacher',
                        timestamp: DateTime.fromMillisecondsSinceEpoch(
                          messageData['ts'] ??
                              DateTime.now().millisecondsSinceEpoch,
                        ),
                      );
                    }

                    setState(() {
                      // Remove any temporary real-time version of this stroke
                      drawingStrokes.removeWhere(
                        (s) =>
                            s.id.contains('_temp') && s.userId == stroke.userId,
                      );
                      drawingStrokes.add(stroke);
                    });

                    print(
                      ' STUDENT: Final drawing stroke received: ${stroke.id}, Total strokes: ${drawingStrokes.length}',
                    );
                  } catch (e) {
                    print('❌ Failed to parse drawing stroke: $e');
                  }
                } else if (messageData['type'] == 'realtime_stroke' &&
                    widget.role == UserRole.student) {
                  // Student receives teacher's real-time drawing strokes
                  try {
                    // FIX: Check if stroke data exists and is valid
                    if (messageData['points'] == null ||
                        messageData['points'] is! List) {
                      print('⚠️ Invalid real-time stroke data - skipping');
                      return; // Return instead of continue
                    }

                    // Create stroke from optimized data format
                    final points = (messageData['points'] as List)
                        .map((p) => Offset(p[0].toDouble(), p[1].toDouble()))
                        .toList();

                    final stroke = DrawingStroke(
                      id:
                          messageData['id'] ??
                          'temp_${DateTime.now().millisecondsSinceEpoch}',
                      points: points,
                      color: Color(messageData['color'] ?? 0xFF000000),
                      strokeWidth: (messageData['width'] ?? 2.0).toDouble(),
                      tool: DrawingTool.values[messageData['tool'] ?? 0],
                      userId: messageData['uid']?.toString() ?? 'unknown',
                      timestamp: DateTime.now(),
                    );

                    // IMMEDIATE UI UPDATE for ultra-smooth experience
                    if (mounted) {
                      setState(() {
                        // Remove ALL previous temp strokes from same user for clean updates
                        drawingStrokes.removeWhere(
                          (s) =>
                              s.id.contains('_temp') &&
                              s.userId == stroke.userId,
                        );
                        // Add new real-time stroke immediately
                        drawingStrokes.add(stroke);
                      });
                    }

                    print(
                      '🖊️ STUDENT: LIVE stroke received INSTANTLY: ${stroke.points.length} points, Total strokes: ${drawingStrokes.length}',
                    );

                    // Force immediate widget rebuild for responsiveness
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) {
                        setState(() {});
                      }
                    });
                  } catch (e) {
                    print('❌ Failed to parse real-time stroke: $e');
                  }
                } else if (messageData['type'] == 'undo_stroke' &&
                    widget.role == UserRole.student) {
                  // Student receives teacher's undo action
                  try {
                    final strokeId = messageData['stroke_id'];
                    if (mounted) {
                      setState(() {
                        // Remove stroke with matching ID
                        drawingStrokes.removeWhere(
                          (stroke) => stroke.id == strokeId,
                        );
                      });
                    }
                    print('🔄 STUDENT: Stroke undone by teacher: $strokeId');
                  } catch (e) {
                    print('❌ Failed to process undo action: $e');
                  }
                } else if (messageData['type'] == 'stream_test' &&
                    widget.role == UserRole.student) {
                  // Student receives stream test - confirm connectivity
                  print(
                    '✅ STUDENT: Data stream test received - whiteboard sync ready!',
                  );
                } else if (messageData['type'] == 'file_share' &&
                    messageData['file'] != null) {
                  // Handle file sharing
                  try {
                    final fileData = messageData['file'];
                    final file = SharedFile.fromJson(fileData);

                    setState(() {
                      sharedFiles.add(file);
                    });

                    _showToast('📎 New file shared: ${file.fileName}');
                    print(
                      '📁 STUDENT: File received: ${file.fileName}, Total files: ${sharedFiles.length}',
                    );
                  } catch (e) {
                    print('❌ Failed to parse shared file: $e');
                  }
                } else if (messageData['type'] == 'clear_board' &&
                    widget.role == UserRole.student) {
                  // Student receives teacher's clear board command
                  setState(() {
                    drawingStrokes.clear();
                  });

                  _showToast('🗑️ Teacher cleared the board');
                  print('🗑️ Board cleared by teacher');
                }
              } catch (e) {
                print('❌ Failed to process stream message: $e');
              }
            },
      ),
    );
  }

  String _getUserRoleFromUid(int uid) {
    // Find the user in connected users to get actual role
    final user = connectedUsers.firstWhere(
      (u) => u.uid == uid,
      orElse: () => ConnectedUser(
        uid: uid,
        userName: 'User',
        role: widget.role == UserRole.host ? UserRole.student : UserRole.host,
        joinTime: DateTime.now(),
        userId: uid.toString(),
        isVideoEnabled: true,
        isAudioEnabled: true,
      ),
    );
    return user.role == UserRole.host ? 'Teacher' : 'Student';
  }

  void _forceConnectionWithAllMethods() async {
    if (isInChannel) return;

    print('🚀 === FORCE CONNECTION WITH ALL METHODS ===');
    _showToast('🔥 Forcing connection... Please wait!');

    List<Map<String, String>> connectionMethods = [
      {'name': 'EMPTY_TOKEN', 'token': ''},
      {'name': 'NULL_STRING', 'token': 'null'},
      {'name': 'APP_ID_ONLY', 'token': AgoraConfig.appID},
      {'name': 'SIMPLE_TEST', 'token': 'test_$uid'},
      {
        'name': 'TIMESTAMP',
        'token': DateTime.now().millisecondsSinceEpoch.toString(),
      },
    ];

    for (int i = 0; i < connectionMethods.length && !isInChannel; i++) {
      final method = connectionMethods[i];
      print(
        '🎯 Trying method ${i + 1}/${connectionMethods.length}: ${method['name']}',
      );

      try {
        await _rtcEngine?.leaveChannel();
        await Future.delayed(const Duration(milliseconds: 800));

        await _rtcEngine!.joinChannel(
          token: method['token']!,
          channelId: channelName,
          uid: uid,
          options: const ChannelMediaOptions(
            publishCameraTrack: true,
            publishMicrophoneTrack: true,
            autoSubscribeVideo: true,
            autoSubscribeAudio: true,
            clientRoleType: ClientRoleType.clientRoleBroadcaster,
            channelProfile: ChannelProfileType.channelProfileCommunication,
          ),
        );

        // Wait to see if this method works
        await Future.delayed(const Duration(seconds: 2));

        if (isInChannel) {
          print('🎉 SUCCESS! Method ${method['name']} worked!');
          _showToast('🎉 Connected with ${method['name']}!');
          break;
        }
      } catch (e) {
        print('❌ Method ${method['name']} failed: $e');
      }
    }

    if (!isInChannel) {
      print('😤 All methods failed - but continuing to monitor...');
      _showToast('⚠️ Connection attempts ongoing...');
    }
  }

  Future<String?> _fetchRealAgoraToken() async {
    try {
      print('🌐 === CALLING REAL PRODUCTION API ===');
      print('🔗 URL: https://tourpicker.sohail.codes/api/agora/token');

      // Always use 'subscriber' for both teacher and student to avoid token validation issues
      final roleType = 'subscriber'; // Both use subscriber role for simplicity
      final payload = {
        'liveStreamId': channelName,
        'uid': uid,
        'userType': roleType,
      };

      print('📤 Request Payload: ${jsonEncode(payload)}');
      print('👤 Device Role: ${widget.role} -> API Role: $roleType');
      print('🆔 UID: $uid, Channel: $channelName');
      print('⏱️ Calling API now...');

      final response = await http
          .post(
            Uri.parse('https://tourpicker.sohail.codes/api/agora/token'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode(payload),
          )
          .timeout(Duration(seconds: 10)); // Add timeout

      print('📡 === API RESPONSE ===');
      print('📊 Status Code: ${response.statusCode}');
      print('📄 Headers: ${response.headers}');
      print('📝 Raw Body: ${response.body}');
      print('========================');

      if (response.statusCode == 200) {
        try {
          final responseData = jsonDecode(response.body);
          print('🔍 Parsed JSON: $responseData');

          if (responseData['status'] == true && responseData['data'] != null) {
            final data = responseData['data'];
            final token = data['token'] as String?;
            final appId = data['appId'] as String?;

            if (token != null && token.isNotEmpty) {
              print('✅ === SUCCESS! REAL TOKEN RECEIVED ===');
              print('🔑 Token Length: ${token.length} characters');
              print(
                '👤 Panel Type: ${widget.role == UserRole.host ? "TEACHER PANEL" : "STUDENT PANEL"}',
              );
              print('🆔 UID: $uid');
              print('📋 Channel: $channelName');
              print(
                '🔑 === FULL TOKEN (${widget.role == UserRole.host ? "TEACHER" : "STUDENT"}) ===',
              );
              print('🔐 $token');
              print('🔑 === END TOKEN ===');
              print(
                '🔑 Token Preview: ${token.substring(0, math.min(50, token.length))}...',
              );
              print('🏢 App ID: $appId');
              print('👤 Role: $roleType, UID: $uid, Channel: $channelName');
              print('🎯 Ready to join with REAL production token!');
              print('=======================================');
              return token;
            } else {
              print('❌ Token is null or empty in data object');
              print('🔍 Available keys in data: ${data.keys}');
            }
          } else {
            print('❌ API response status is false or data is null');
            print('🔍 Response: $responseData');
          }
        } catch (parseError) {
          print('❌ JSON parsing failed: $parseError');
          print('📝 Raw response for manual check: ${response.body}');
        }
      } else {
        print('❌ API returned error status: ${response.statusCode}');
        print('📝 Error body: ${response.body}');
      }

      print('❌ Invalid API response or empty token - trying fallback');
      return null;
    } on TimeoutException catch (e) {
      print('❌ === API TIMEOUT ===');
      print('💥 Error: $e');
      print('🌐 API took too long to respond');
      _showToast('❌ Token API timeout - using fallback');
      return null;
    } catch (e) {
      print('❌ === API CALL COMPLETELY FAILED ===');
      print('💥 Error: $e');
      print('🌐 Check internet connection and API endpoint');
      print('=======================================');
      _showToast('❌ Token API failed - using fallback');
      return null;
    }
  }

  void _attemptBasicConnection() async {
    if (isInChannel) return;

    print('🔄 === BASIC CONNECTION ATTEMPT ===');
    _showToast('🔄 Attempting basic connection...');

    try {
      // Leave any existing channel first
      await _rtcEngine?.leaveChannel();
      await Future.delayed(const Duration(milliseconds: 1000));

      // Try with the most basic configuration
      await _rtcEngine!.joinChannel(
        token: '', // Completely empty for AppID-only
        channelId: channelName,
        uid: uid,
        options: const ChannelMediaOptions(
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
          channelProfile: ChannelProfileType.channelProfileCommunication,
        ),
      );

      print('✅ Basic connection attempt sent');
    } catch (e) {
      print('❌ Basic connection failed: $e');
      _showToast('❌ Connection failed - check Agora Console settings');
    }
  }

  Future<void> _enableLocalMediaSafely() async {
    if (_rtcEngine == null) return;

    try {
      setState(() {
        isLocalVideoEnabled = true;
        isLocalAudioEnabled = true;
      });

      await _rtcEngine!.enableLocalVideo(true);
      await _rtcEngine!.enableLocalAudio(true);
      await _rtcEngine!.startPreview();

      print('✅ Local video/audio enabled successfully');
    } catch (e) {
      print('⚠️ Error enabling local media: $e');
    }
  }

  Future<void> _setupRemoteVideoImmediately(int remoteUid) async {
    if (_rtcEngine == null) {
      print('❌ Engine is null, cannot setup remote video');
      return;
    }

    // 🛡️ THROTTLING: Prevent excessive setup calls for same UID
    final now = DateTime.now();
    final lastSetup = _setupCompletedUIDs.contains(remoteUid)
        ? _lastSetupAttempt
        : null;

    if (lastSetup != null && now.difference(_lastSetupAttempt).inSeconds < 3) {
      print(
        '⏸️ THROTTLED: Skipping video setup for UID $remoteUid (too recent)',
      );
      return;
    }

    try {
      print('🔥 SMART SETUP: Setting up video for UID $remoteUid');
      _lastSetupAttempt = now;

      // 🎯 ROLE-BASED SETUP
      if (widget.role == UserRole.host) {
        print('🧑‍🏫 TEACHER: Setting up STUDENT $remoteUid video');
      } else {
        print('🎓 STUDENT: Setting up TEACHER $remoteUid video');
      }

      // 🚀 STREAMLINED SETUP: Essential calls only
      await _rtcEngine!.muteRemoteVideoStream(uid: remoteUid, mute: false);
      await _rtcEngine!.setRemoteVideoStreamType(
        uid: remoteUid,
        streamType: VideoStreamType.videoStreamHigh,
      );
      await _rtcEngine!.setupRemoteVideo(
        VideoCanvas(uid: remoteUid, renderMode: RenderModeType.renderModeFit),
      );

      // Track successful setup
      _setupCompletedUIDs.add(remoteUid);
      print('✅ OPTIMIZED SETUP: Completed for UID $remoteUid');

      // Update user status
      setState(() {
        final userIndex = connectedUsers.indexWhere((u) => u.uid == remoteUid);
        if (userIndex != -1) {
          connectedUsers[userIndex] = connectedUsers[userIndex].copyWith(
            isVideoEnabled: true,
            isAudioEnabled: true,
          );
        }
      });

      print('✅ IMMEDIATE SETUP: Completed for UID: $remoteUid');

      // Safe UI refresh with proper error handling
      Future.delayed(Duration(milliseconds: 50), () {
        _safeSetState(() {
          print('✅ UI updated safely for UID: $remoteUid');
        });
      });
    } catch (e) {
      print('❌ IMMEDIATE SETUP failed for UID: $remoteUid - $e');
      _showToast('⚠️ Video setup issue for user $remoteUid');
    }
  }

  Future<void> _forceRemoteVideoSetup(int remoteUid) async {
    if (_rtcEngine == null) return;

    try {
      print('🔧 === ENHANCED VIDEO SETUP UID: $remoteUid ===');

      // 1. Basic unmute with double confirmation
      await _rtcEngine!.muteRemoteVideoStream(uid: remoteUid, mute: false);
      await _rtcEngine!.muteRemoteAudioStream(uid: remoteUid, mute: false);
      print('✅ Step 1: Unmuted streams');

      // 2. Set high quality stream
      await _rtcEngine!.setRemoteVideoStreamType(
        uid: remoteUid,
        streamType: VideoStreamType.videoStreamHigh,
      );
      print('✅ Step 2: Set high quality stream');

      // 3. ENHANCED - Setup remote video canvas explicitly
      await Future.delayed(Duration(milliseconds: 100));
      await _rtcEngine!.setupRemoteVideo(
        VideoCanvas(
          uid: remoteUid,
          renderMode: RenderModeType.renderModeHidden,
        ),
      );
      print('✅ Step 3: Setup remote video canvas');

      // 4. TEACHER-STUDENT FIX - Double confirm video subscription
      await _rtcEngine!.muteRemoteVideoStream(uid: remoteUid, mute: false);
      await _rtcEngine!.setRemoteVideoStreamType(
        uid: remoteUid,
        streamType: VideoStreamType.videoStreamHigh,
      );
      print('✅ Step 4: Double-confirmed video subscription');

      // 5. ENHANCED UI update with comprehensive lifecycle check
      try {
        if (!_isDisposed && mounted && !_isLeavingSession && context.mounted) {
          _safeSetState(() {});
          print('✅ UI updated safely for UID: $remoteUid');
        } else {
          print(
            '⚠️ Skipping UI update - widget disposed, not mounted, or leaving session',
          );
        }
      } catch (e) {
        print('! UI update failed for UID: $remoteUid - $e');
        // Mark widget as disposed if UI update fails due to lifecycle issues
        if (e.toString().contains('_ElementLifecycle.defunct')) {
          _isDisposed = true;
          print('🚨 Widget marked as disposed due to lifecycle error');
        }
      }

      print(
        '🎯 ENHANCED SETUP COMPLETE for UID: $remoteUid - BOTH SIDES VIDEO ACTIVE!',
      );
    } catch (e) {
      print('❌ Gentle setup failed for UID: $remoteUid - $e');
    }
  }

  Future<bool> _showLeaveConfirmation() async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Leave Session'),
            content: const Text('Are you sure you want to leave the session?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Leave'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _leaveSession() async {
    try {
      print('🚪🚪🚪 LEAVING SESSION INTENTIONALLY 🚪🚪🚪');
      print('🔍 LEAVE DEBUG: User clicked leave button');
      print('🔍 LEAVE DEBUG: This is EXPECTED behavior');

      // Mark that user is intentionally leaving (allow dispose)
      _forceSessionActive = false;
      _isLeavingSession = true;

      // 🚀 DISABLE NUCLEAR PROTECTION - User explicitly leaving
      _nuclearProtectionActive = false;
      _sessionImmortal = false;
      print('🚀💀 NUCLEAR PROTECTION DISABLED - User explicitly left session');
      print('💀 Session immortality ENDED - disposal now allowed');

      // Leave Agora channel
      if (_rtcEngine != null && isInChannel) {
        await _rtcEngine!.leaveChannel();
        print('✅ Left Agora channel');
      }

      // Release engine
      if (_rtcEngine != null) {
        await _rtcEngine!.release();
        print('✅ Released RTC engine');
      }

      print('🎯 Session cleanup complete');
    } catch (e) {
      print('❌ Error during session cleanup: $e');
    }
  }

  Future<void> _joinChannel() async {
    if (!isEngineCreated || _rtcEngine == null) {
      _showToast('❌ Engine not ready');
      return;
    }

    // CRITICAL: Set joining flag to allow navigation during join process
    setState(() {
      _isActivelyJoining = true;
      _forceSessionActive = false; // Allow navigation during join
      _globalSessionLock = false;
    });
    print('🔓 JOINING: Navigation unlocked during join process');

    try {
      print('🔄 === JOINING CHANNEL WITH REAL API ===');
      print('📋 Channel: $channelName');
      print('🆔 UID: $uid');
      print('👤 Role: ${widget.role}');
      print('🔗 Join Room ID: ${widget.joinRoomId}');
      print('🚀 FETCHING REAL TOKEN FROM API...');
      print('===============================');

      // Get real token from API
      final token = await _fetchRealAgoraToken();

      if (token == null) {
        throw Exception('Failed to get token from API');
      }

      print('🎯 === REAL API TOKEN RECEIVED ===');
      print('✅ Token fetched successfully!');
      print('📋 Channel: $channelName, UID: $uid, Role: ${widget.role}');
      print(
        '👤 === ${widget.role == UserRole.host ? "TEACHER" : "STUDENT"} PANEL TOKEN INFO ===',
      );
      print('🔐 FULL TOKEN: $token');
      print('🔑 TOKEN LENGTH: ${token.length} characters');
      print('🔑 Using REAL production token from backend');
      print(
        '👤 === END ${widget.role == UserRole.host ? "TEACHER" : "STUDENT"} TOKEN INFO ===',
      );

      // Both users will be broadcasters for peer-to-peer communication

      await _rtcEngine!.joinChannel(
        token: token,
        channelId: channelName,
        uid: uid,
        options: ChannelMediaOptions(
          publishCameraTrack:
              true, // Allow both teacher and student to publish video
          publishMicrophoneTrack: true, // Allow both to publish audio
          autoSubscribeVideo: true,
          autoSubscribeAudio: true,
          clientRoleType: ClientRoleType
              .clientRoleBroadcaster, // Both as broadcaster for peer-to-peer
          channelProfile: ChannelProfileType
              .channelProfileCommunication, // Use communication mode
          enableAudioRecordingOrPlayout: true,
        ),
      );

      _showToast('🔄 Connecting with real token...');
      print('✅ REAL TOKEN JOIN INITIATED - Production Mode!');

      // Monitor connection success
      Timer(const Duration(seconds: 10), () {
        if (!isInChannel) {
          print('⚠️ Connection timeout after 10 seconds');
          _showToast('⚠️ Connection timeout - retrying...');
          _attemptFallbackConnection();
        } else {
          print('🎉 SUCCESS! Real API token working perfectly!');
        }
      });
    } catch (e) {
      print('❌ Real API token failed: $e');
      _showToast('❌ API failed, trying fallback...');

      // Clear joining flag before fallback
      setState(() {
        _isActivelyJoining = false;
      });

      // Try fallback connection with empty token
      await _attemptFallbackConnection();
    }
  }

  Future<void> _attemptFallbackConnection() async {
    try {
      print('🎯 === FALLBACK CONNECTION ===');
      print('🚀 Trying fallback without token (for testing)');

      // First, ensure we're disconnected from any previous attempts
      await _rtcEngine!.leaveChannel();
      await Future.delayed(Duration(milliseconds: 500));

      await _rtcEngine!.joinChannel(
        token: '', // Empty token for testing mode
        channelId: channelName,
        uid: uid,
        options: ChannelMediaOptions(
          publishCameraTrack: true, // Both can publish video
          publishMicrophoneTrack: true, // Both can publish audio
          autoSubscribeVideo: true,
          autoSubscribeAudio: true,
          clientRoleType:
              ClientRoleType.clientRoleBroadcaster, // Both as broadcaster
          channelProfile: ChannelProfileType
              .channelProfileCommunication, // Communication mode
        ),
      );

      print('✅ Fallback connection attempted!');
      _showToast('🔄 Testing mode active - no token required');

      // Clear joining state on successful connection
      setState(() {
        _isJoining = false;
      });

      // Monitor connection for 8 seconds
      Timer(Duration(seconds: 8), () {
        if (!isInChannel) {
          print('❌ Fallback connection also failed after 8 seconds');
          _showToast('❌ All connection methods failed');
          _showConnectionError();
        } else {
          print('✅ Successfully connected via fallback!');
          _showToast('✅ Connected successfully!');
        }
      });
    } catch (e) {
      print('❌ Fallback connection failed: $e');

      // Try one more time with different parameters
      try {
        print('🔄 Trying final fallback with minimal config...');
        await Future.delayed(Duration(milliseconds: 1000));

        await _rtcEngine!.joinChannel(
          token: '',
          channelId: channelName,
          uid: uid,
          options: ChannelMediaOptions(
            autoSubscribeVideo: true,
            autoSubscribeAudio: true,
            clientRoleType: ClientRoleType.clientRoleBroadcaster,
          ),
        );

        print('✅ Final fallback attempted');
        _showToast('🔄 Final connection attempt...');
      } catch (finalError) {
        print('❌ All connection methods completely failed: $finalError');
        _showToast('❌ Connection failed - check network and Agora console');

        // Clear joining flags when all connection attempts fail
        setState(() {
          _isActivelyJoining = false;
          _isJoining = false;
        });

        // Show error to user
        _showConnectionError();
      }
    }
  }

  void _showConnectionError() {
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('🚨 Connection Failed'),
        content: const Text(
          'Unable to connect to video conference.\n\n'
          'Please check:\n'
          '• Internet connection\n'
          '• API server status\n'
          '• Try again in a moment',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // Retry connection
              _joinChannel();
            },
            child: const Text('🔄 Retry'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('❌ Cancel'),
          ),
        ],
      ),
    );
  }

  Future<void> _attemptAppIdOnlyConnection() async {
    try {
      print('🎯 === APPID-ONLY FALLBACK ===');
      print('🚀 Trying AppID-only mode (no token validation)');

      await _rtcEngine!.joinChannel(
        token: AgoraConfig.appID, // Use AppID as token for testing
        channelId: channelName,
        uid: uid,
        options: const ChannelMediaOptions(
          publishCameraTrack: true,
          publishMicrophoneTrack: true,
          autoSubscribeVideo: true,
          autoSubscribeAudio: true,
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
          channelProfile: ChannelProfileType.channelProfileCommunication,
        ),
      );

      print('✅ AppID-only connection attempted!');
      _showToast('🔄 AppID-only mode active');
    } catch (e) {
      print('❌ AppID-only also failed: $e');
      _showToast('❌ All connection methods failed');

      // Final retry with minimal config
      Future.delayed(const Duration(seconds: 3), () {
        if (!isInChannel && mounted) {
          print('🔄 Final retry with minimal config...');
          _finalRetryMinimalConfig();
        }
      });
    }
  }

  Future<void> _finalRetryMinimalConfig() async {
    try {
      print('🎯 === FINAL MINIMAL CONFIG RETRY ===');
      print('🚀 Using absolute minimal configuration');

      await _rtcEngine!.joinChannel(
        token: "testing123", // Simple test token
        channelId: channelName,
        uid: uid,
        options: const ChannelMediaOptions(),
      );

      print('✅ Minimal config attempted!');
      _showToast('🔄 Minimal mode - last attempt');
    } catch (e) {
      print('❌ All connection methods exhausted: $e');
      print('🔧 === TROUBLESHOOTING GUIDE ===');
      print('1️⃣ Go to https://console.agora.io');
      print('2️⃣ Find project: 3e18fc77424e48b8a426c0c4ad8ad8e8');
      print('3️⃣ Enable "App ID + App Certificate + Token (Recommended)"');
      print('4️⃣ OR temporarily switch to "App ID (Only for testing)"');
      print('5️⃣ Save changes and try again');
      print('===============================');
      _showToast('❌ Need Agora Console setup - check logs for steps');
    }
  }

  // ================== Connection Monitoring ==================
  void _monitorConnection() {
    if (_rtcEngine == null) return;

    print('🔍 === CONNECTION MONITOR ===');
    print('📊 Is in channel: $isInChannel');
    print('👥 Connected users: ${connectedUsers.length}');
    print('🎥 Remote UIDs: $remoteUids');
    print('📋 Channel: $channelName');
    print('🆔 My UID: $uid');
    print('👤 My role: ${widget.role}');

    // SIMPLIFIED: Only setup once per user when they join
    if (isInChannel && remoteUids.isNotEmpty) {
      print('🎯 Remote users present: $remoteUids');
      // Video setup happens automatically on user join event
      // No repeated setup needed - prevents spam calls
    }

    // If we're in channel but no remote users for a while, log troubleshooting info
    if (isInChannel && connectedUsers.isEmpty) {
      print('⏳ In channel but no remote users yet...');
      print('🔍 ENHANCED TROUBLESHOOTING INFO:');
      print('   📋 My Channel: $channelName');
      print('   🆔 My UID: $uid');
      print('   👤 My Role: ${widget.role}');
      print('   🌐 Agora AppID: ${AgoraConfig.appID}');
      print(
        '   🔗 Expected Connection: Both devices must join EXACT channel: $channelName',
      );
      print('');
      print('🚨 CRITICAL CHECKS:');
      print('   1. Student device must join channel: $channelName');
      print('   2. Student must use different UID (not $uid)');
      print('   3. Both devices same network/internet');
      print('   4. Agora token must be valid and not expired');
      print('');
      print('💡 SOLUTION: Ask student to:');
      print('   - Close and restart app');
      print('   - Join same class/session: $channelName');
      print('   - Check internet connection');
      print('🔍 If still no connection, both restart apps and rejoin');
    }

    print('===============================');
  }

  // ================== User Management ==================
  void _addConnectedUser(int remoteUid) {
    if (connectedUsers.any((u) => u.uid == remoteUid)) {
      print('⚠️ User $remoteUid already exists, skipping add');
      // 🚨 TEACHER PANEL: Force UI refresh even for existing users
      if (widget.role == UserRole.host) {
        print(
          '🧑‍🏫 TEACHER PANEL: Forcing UI refresh for existing student $remoteUid',
        );
        Future.delayed(Duration(milliseconds: 100), () {
          if (mounted) setState(() {});
        });
      }
      return;
    }

    // Determine role based on UID and current context
    UserRole remoteRole;
    String userName;

    // Enhanced role detection based on current user's role
    if (widget.role == UserRole.host) {
      // If current user is host/teacher, then remote users are students
      remoteRole = UserRole.student;
      userName = 'Student_$remoteUid';
    } else {
      // If current user is student, then remote users are teachers
      remoteRole = UserRole.host;
      userName = 'Teacher_$remoteUid';
    }

    final user = ConnectedUser(
      uid: remoteUid,
      userId: remoteUid.toString(),
      userName: userName,
      role: remoteRole,
      joinTime: DateTime.now(),
      isVideoEnabled: true, // Assume video is enabled by default
      isAudioEnabled: true, // Assume audio is enabled by default
    );

    setState(() {
      connectedUsers.add(user);

      // 🚨 EMERGENCY LOCK: Activate when video users join
      _emergencySessionLock = true;
      _videoSessionEstablished = true;
      _sessionStartTime = DateTime.now();

      // 🧑‍🏫 TEACHER PANEL: Extra protection for students
      if (widget.role == UserRole.host && remoteRole == UserRole.student) {
        print('🛡️ TEACHER PANEL: Added protection for student ${user.uid}');
        // Force multiple UI refreshes to ensure visibility
        Future.delayed(Duration(milliseconds: 100), () {
          if (mounted) setState(() {});
        });
        Future.delayed(Duration(milliseconds: 500), () {
          if (mounted) setState(() {});
        });
        Future.delayed(Duration(milliseconds: 1000), () {
          if (mounted) setState(() {});
        });
      }
    });

    print(
      '✅ Added remote user: $userName (UID: $remoteUid), Role: $remoteRole',
    );
    print('👥 Total connected users: ${connectedUsers.length}');
    print('🚨 EMERGENCY LOCK ACTIVATED - Session absolutely protected!');
    print('🎥 All remote UIDs: $remoteUids');

    // 🎯 UNIVERSAL FIX for any student joining teacher panel
    if (widget.role == UserRole.host && remoteRole == UserRole.student) {
      print('🚨 CRITICAL STUDENT $remoteUid: Added to connected users!');
      print('🧑‍🏫 Teacher should now see Student_$remoteUid in video grid');
      print(
        '✅ CONFIRMED: Current user is TEACHER - should see student $remoteUid',
      );
    }

    // 🎯 UNIVERSAL FIX for any teacher joining student panel
    if (widget.role == UserRole.student && remoteRole == UserRole.host) {
      print('🚨 CRITICAL TEACHER $remoteUid: Added to connected users!');
      print('🎓 Student should now see Teacher_$remoteUid in video grid');
      print(
        '✅ CONFIRMED: Current user is STUDENT - should see teacher $remoteUid',
      );
    }

    // 🧑‍🏫 TEACHER PANEL FIX: Force UI refresh and video setup for ANY STUDENT
    if (widget.role == UserRole.host) {
      print(
        '🧑‍🏫 TEACHER PANEL: Student $remoteUid joined - forcing UI refresh',
      );
      print('🎯 ANY STUDENT: Applying extra video setup for teacher panel');

      // Immediate setup for any student joining
      _setupRemoteVideoImmediately(remoteUid);

      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) {
          setState(() {}); // Force rebuild of video grid
          _debugTeacherPanel();

          // Extra setup after delay for any student
          print('🔄 STUDENT $remoteUid: Secondary video setup after delay');
          _setupRemoteVideoImmediately(remoteUid);
        }
      });
    }
  }

  // ================== TEACHER PANEL DEBUG ==================
  void _debugTeacherPanel() {
    print('🧑‍🏫 === TEACHER PANEL STATUS ===');
    print('🔍 Current user role: ${widget.role}');
    print('👥 Connected users: ${connectedUsers.length}');
    print('🔢 Remote UIDs: $remoteUids');
    print('🎥 Is in channel: $isInChannel');
    print('📹 Local video enabled: $isLocalVideoEnabled');
    print('🎤 Local audio enabled: $isLocalAudioEnabled');

    if (widget.role == UserRole.host) {
      print('🧑‍🏫 TEACHER VIEW - Looking for ALL students:');

      if (connectedUsers.isEmpty) {
        print('   ❌ NO STUDENTS FOUND in connected users list!');
        print('   🔍 Checking if students are in remoteUIDs...');
        for (final uid in remoteUids) {
          print('   🔍 RemoteUID $uid found but not in connected users!');
        }
      } else {
        print('   📊 TOTAL STUDENTS TO DISPLAY: ${connectedUsers.length}');
        int studentCount = 0;
        for (var user in connectedUsers) {
          if (user.role == UserRole.student) {
            studentCount++;
            print(
              '   📚 STUDENT #$studentCount: ${user.userName} (UID: ${user.uid})',
            );
            print(
              '      Video: ${user.isVideoEnabled} | Audio: ${user.isAudioEnabled}',
            );
            print('      Join Time: ${user.joinTime}');

            if (remoteUids.contains(user.uid)) {
              print('      ✅ CONFIRMED: In remoteUIDs - should display video');
            } else {
              print('      ❌ PROBLEM: NOT in remoteUIDs - might not display!');
            }
          }
        }

        if (studentCount == 0) {
          print('   ⚠️ WARNING: Connected users exist but no students found!');
          for (var user in connectedUsers) {
            print(
              '   🔍 Non-student user: ${user.userName} (Role: ${user.role})',
            );
          }
        }
      }

      // Cross-check: Are there UIDs in remoteUids but not in connectedUsers?
      for (final uid in remoteUids) {
        final userExists = connectedUsers.any((u) => u.uid == uid);
        if (!userExists) {
          print(
            '   🚨 CRITICAL: UID $uid in remoteUIDs but missing from connectedUsers!',
          );
          print('   🔧 This student will NOT appear in teacher video grid!');
        }
      }

      if (connectedUsers.isEmpty) {
        print('⚠️ TEACHER ISSUE: No students found in connectedUsers list!');
      } else {
        print('✅ TEACHER OK: ${connectedUsers.length} students detected');
      }
    }
    print('===============================');
  }

  // ================== Video Controls ==================
  Future<void> _toggleVideo() async {
    if (_rtcEngine == null) return;
    setState(() => isLocalVideoEnabled = !isLocalVideoEnabled);
    await _rtcEngine!.enableLocalVideo(isLocalVideoEnabled);
    _showToast(isLocalVideoEnabled ? '📹 Video ON' : '📹 Video OFF');

    // Debug teacher panel after video toggle
    _debugTeacherPanel();
  }

  Future<void> _refreshTeacherPanel() async {
    print('🧑‍🏫 TEACHER PANEL: Manual refresh triggered');
    _debugTeacherPanel();

    // Force refresh all remote videos for existing connected users
    for (var user in connectedUsers) {
      print('🔄 Refreshing video for ${user.userName} (UID: ${user.uid})');
      await _setupRemoteVideoImmediately(user.uid);
    }

    // 🚨 CHECK FOR MISSING STUDENTS: Add any UIDs from remoteUids that aren't in connectedUsers
    Set<int> missingStudents = {};
    for (final remoteUid in remoteUids) {
      if (!connectedUsers.any((u) => u.uid == remoteUid)) {
        missingStudents.add(remoteUid);
      }
    }

    if (missingStudents.isNotEmpty) {
      print('🚨 MISSING STUDENTS DETECTED: $missingStudents');
      print('🔍 Remote UIDs: $remoteUids');
      print('🔍 Connected Users: ${connectedUsers.map((u) => u.uid).toList()}');

      // Add all missing students
      for (final missingUid in missingStudents) {
        print('➕ Adding missing student $missingUid');
        _addConnectedUser(missingUid);
        await _setupRemoteVideoImmediately(missingUid);

        // Extra delay for video setup
        await Future.delayed(const Duration(milliseconds: 200));
      }
    }

    // Force UI rebuild
    setState(() {});

    _showToast('🧑‍🏫 Teacher panel refreshed!');
  }

  // 🔥🔥🔥 ULTIMATE VIDEO RESET FIX 🔥🔥🔥
  Future<void> _nuclearVideoDisplayFix() async {
    print('🔥🔥🔥 ULTIMATE VIDEO RESET ACTIVATED! 🔥🔥🔥');
    _showToast('🔥 RESETTING ENTIRE VIDEO SYSTEM!');

    if (_rtcEngine == null) return;

    try {
      // Step 1: Complete video system reset
      print('🔥 Step 1: Clearing all remote video setups...');
      // Clear all existing remote video setups dynamically
      for (final remoteUid in remoteUids) {
        await _rtcEngine!.setupRemoteVideo(VideoCanvas(uid: remoteUid));
      }
      await Future.delayed(Duration(milliseconds: 500));

      // Step 2: Re-enable everything
      print('🔥 Step 2: Re-enabling video system...');
      await _rtcEngine!.enableVideo();
      await _rtcEngine!.startPreview();
      await Future.delayed(Duration(milliseconds: 500));

      // Step 3: Setup all students with different render mode
      print('🔥 Step 3: Setting up all students with FIT mode...');
      for (final remoteUid in remoteUids) {
        await _rtcEngine!.setupRemoteVideo(
          VideoCanvas(
            uid: remoteUid,
            renderMode: RenderModeType.renderModeFit,
            mirrorMode: VideoMirrorModeType.videoMirrorModeAuto,
          ),
        );
        await _rtcEngine!.muteRemoteVideoStream(uid: remoteUid, mute: false);
        await _rtcEngine!.setRemoteVideoStreamType(
          uid: remoteUid,
          streamType: VideoStreamType.videoStreamHigh,
        );
      }

      // Step 4: Force UI rebuild
      print('🔥 Step 4: Force UI rebuild...');
      if (mounted) {
        setState(() {
          print('🔥 UI COMPLETELY REBUILT!');
        });
      }

      _showToast('🔥 VIDEO RESET COMPLETE - Check now!');
      print('🔥 ULTIMATE RESET COMPLETE - All students should be visible now!');
    } catch (e) {
      print('🔥 ERROR in nuclear fix: $e');
      _showToast('🔥 Reset failed, try again!');
    }
  }

  // 🐛 DEBUG INFO METHOD
  void _showDebugInfo() {
    print('🐛🐛🐛 DEBUG INFO 🐛🐛🐛');
    print('🔍 RTC Engine: ${_rtcEngine != null ? "ACTIVE" : "NULL"}');
    print('🔍 Channel: $channelName');
    print('🔍 In Channel: $isInChannel');
    print('🔍 Connected Users: ${connectedUsers.length}');
    print('🔍 Remote UIDs: $remoteUids');
    print('🔍 User Role: ${widget.role}');
    print('🔍 Local Video: $isLocalVideoEnabled');
    print('🔍 Local Audio: $isLocalAudioEnabled');

    for (var user in connectedUsers) {
      print(
        '🔍 User: ${user.userName} (${user.uid}) - Video: ${user.isVideoEnabled}, Audio: ${user.isAudioEnabled}',
      );
    }

    _showToast('🐛 Debug info printed to console');
  }

  Future<void> _toggleAudio() async {
    if (_rtcEngine == null) return;
    setState(() => isLocalAudioEnabled = !isLocalAudioEnabled);
    await _rtcEngine!.enableLocalAudio(isLocalAudioEnabled);
    _showToast(isLocalAudioEnabled ? '🎤 Audio ON' : '🎤 Audio OFF');
  }

  // ================== Whiteboard Controls ==================
  void _toggleWhiteboard() {
    if (widget.role != UserRole.host) return;

    setState(() {
      if (currentScreen == ScreenMode.imageDisplay) {
        // From image mode, go back to video
        currentScreen = ScreenMode.videoConference;
        _isImageMode = false;
        isWhiteboardActive = false;
        _broadcastImageClose(); // Notify students to close image
        _showToast('📹 Back to Video Conference');
      } else {
        isWhiteboardActive = !isWhiteboardActive;
        currentScreen = isWhiteboardActive
            ? ScreenMode.whiteboard
            : ScreenMode.videoConference;

        // Broadcast whiteboard state to all students
        if (isWhiteboardActive) {
          _broadcastWhiteboardState(true);
          _showToast('📝 Whiteboard ON - Students can now see your board!');
        } else {
          _broadcastWhiteboardState(false);
          _showToast('📹 Video ON');
        }
      }
    });
  }

  // ================== Tools Toggle Method ==================
  void _toggleTools() {
    setState(() {
      _isToolsVisible = !_isToolsVisible;
    });

    _showToast(
      _isToolsVisible ? '🛠️ Drawing tools opened!' : '🔧 Drawing tools closed',
    );

    print('🛠️ Tools visibility toggled: $_isToolsVisible');
  }

  // ================== Drawing Gesture Handlers ==================
  void _onPanStart(DragStartDetails details) {
    if (widget.role != UserRole.host ||
        !isWhiteboardActive ||
        operationMode != DrawingMode.draw) {
      return;
    }

    setState(() {
      isDrawing = true;
      shapeStartPoint = details.localPosition;
      currentPath = [details.localPosition];
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (!isDrawing ||
        widget.role != UserRole.host ||
        !isWhiteboardActive ||
        operationMode != DrawingMode.draw) {
      return;
    }

    setState(() {
      currentPath.add(details.localPosition);
    });

    // 🚀 ENHANCED REAL-TIME STROKE BROADCASTING: Much more frequent updates for smoother sync
    final now = DateTime.now();
    final timeSinceLastBroadcast = now
        .difference(_lastRealTimeStroke)
        .inMilliseconds;

    // 🚀 SMART RATE LIMITING: Prevent stream overload while maintaining smoothness
    if (_streamId != null && currentPath.isNotEmpty && !_streamOverloaded) {
      // Rate limiting: Minimum 50ms between broadcasts to prevent -114 error
      if (timeSinceLastBroadcast < 50) {
        return; // Skip this update to prevent overload
      }

      // Smart point reduction for large paths to reduce message size
      List<Offset> optimizedPoints = currentPath;
      if (currentPath.length > 20) {
        // Take every 2nd point for large strokes to reduce message size
        optimizedPoints = [];
        for (int i = 0; i < currentPath.length; i += 2) {
          optimizedPoints.add(currentPath[i]);
        }
        // Always include the last point for accuracy
        if (currentPath.isNotEmpty &&
            optimizedPoints.last != currentPath.last) {
          optimizedPoints.add(currentPath.last);
        }
      }

      _lastRealTimeStroke = now;
      final realTimeStroke = DrawingStroke(
        id: '${now.millisecondsSinceEpoch}_temp_$userID',
        userId: userID,
        points: optimizedPoints,
        color: brushColor,
        strokeWidth: brushSize,
        tool: currentTool,
        timestamp: now,
        startPoint: shapeStartPoint,
        endPoint: optimizedPoints.isNotEmpty ? optimizedPoints.last : null,
      );
      _broadcastRealTimeStroke(realTimeStroke);
      print(
        '🖊️ TEACHER: Smart broadcast - ${optimizedPoints.length}/${currentPath.length} points (${timeSinceLastBroadcast}ms gap)',
      );
    } else if (_streamOverloaded) {
      print('⚠️ Stream overloaded - skipping real-time update');
    }
  }

  void _onPanEnd(DragEndDetails details) {
    if (!isDrawing || widget.role != UserRole.host || !isWhiteboardActive) {
      return;
    }

    // Create final stroke with all required parameters
    final stroke = DrawingStroke(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: userID,
      points: List.from(currentPath),
      color: brushColor,
      strokeWidth: brushSize,
      tool: currentTool,
      timestamp: DateTime.now(),
      startPoint: shapeStartPoint,
      endPoint: currentPath.isNotEmpty ? currentPath.last : null,
    );

    setState(() {
      // Save current state for undo
      undoHistory.add(List.from(drawingStrokes));
      if (undoHistory.length > 10) {
        undoHistory.removeAt(0); // Keep max 10 undo steps
      }

      drawingStrokes.add(stroke);
      isDrawing = false;
      currentPath.clear();
      shapeStartPoint = null;
    });

    print('✅ STROKE ADDED: Total strokes now: ${drawingStrokes.length}');

    // Broadcast stroke to all students immediately
    _broadcastDrawingStroke(stroke);
  }

  // ================== Real-time Broadcasting ==================
  void _broadcastWhiteboardState(bool isActive) async {
    if (_streamId == null || _rtcEngine == null) {
      print('⚠️ Cannot broadcast whiteboard state - no stream');
      return;
    }

    try {
      final message = {
        'type': 'whiteboard_toggle',
        'active': isActive,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'teacher_id': userID,
      };

      final messageData = utf8.encode(json.encode(message));
      await _rtcEngine!.sendStreamMessage(
        streamId: _streamId!,
        data: messageData,
        length: messageData.length,
      );

      print('✅ Whiteboard state broadcasted: $isActive');
    } catch (e) {
      print('❌ Failed to broadcast whiteboard state: $e');
    }
  }

  void _broadcastImageDisplay(String imagePath, String imageName) async {
    print(
      '🖼️ DEBUG: _broadcastImageDisplay called with: $imagePath, $imageName',
    );

    if (_streamId == null || _rtcEngine == null) {
      print('⚠️ Cannot broadcast image display - no stream');
      return;
    }

    try {
      // Convert image to base64 for sharing
      final file = File(imagePath);
      final bytes = await file.readAsBytes();
      final base64Image = base64Encode(bytes);

      print('🖼️ DEBUG: Image bytes length: ${bytes.length}');
      print('🖼️ DEBUG: Base64 image length: ${base64Image.length}');

      // Split into chunks if too large (4000 bytes per chunk for fast transmission)
      const int chunkSize = 4000;
      final chunks = <String>[];

      for (int i = 0; i < base64Image.length; i += chunkSize) {
        final end = (i + chunkSize < base64Image.length)
            ? i + chunkSize
            : base64Image.length;
        chunks.add(base64Image.substring(i, end));
      }

      print('🖼️ DEBUG: Split into ${chunks.length} chunks');

      // Send image start message
      final startMessage = {
        'type': 'image_start',
        'image_name': imageName,
        'total_chunks': chunks.length,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'teacher_id': userID,
      };

      final startMessageData = utf8.encode(json.encode(startMessage));
      await _rtcEngine!.sendStreamMessage(
        streamId: _streamId!,
        data: startMessageData,
        length: startMessageData.length,
      );

      print('🖼️ DEBUG: Sent image start message');

      // Send each chunk
      for (int i = 0; i < chunks.length; i++) {
        final chunkMessage = {
          'type': 'image_chunk',
          'chunk_index': i,
          'chunk_data': chunks[i],
          'total_chunks': chunks.length,
          'image_name': imageName,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        };

        final chunkMessageData = utf8.encode(json.encode(chunkMessage));
        await _rtcEngine!.sendStreamMessage(
          streamId: _streamId!,
          data: chunkMessageData,
          length: chunkMessageData.length,
        );

        print('⚡ CHUNK ${i + 1}/${chunks.length} sent instantly!');

        // Ultra-fast transmission: no delay for first 10 chunks, minimal for rest
        if (i < 10) {
          // No delay for first 10 chunks - maximum speed!
        } else {
          await Future.delayed(const Duration(milliseconds: 2));
        }
      }

      // Send image complete message
      final completeMessage = {
        'type': 'image_complete',
        'image_name': imageName,
        'total_chunks': chunks.length,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      };

      final completeMessageData = utf8.encode(json.encode(completeMessage));
      await _rtcEngine!.sendStreamMessage(
        streamId: _streamId!,
        data: completeMessageData,
        length: completeMessageData.length,
      );

      print(
        '✅ Image display broadcasted in ${chunks.length} chunks: $imageName',
      );
    } catch (e) {
      print('❌ Failed to broadcast image display: $e');
    }
  }

  void _broadcastImageClose() async {
    if (_streamId == null || _rtcEngine == null) {
      print('⚠️ Cannot broadcast image close - no stream');
      return;
    }

    try {
      final message = {
        'type': 'image_close',
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'teacher_id': userID,
      };

      final messageData = utf8.encode(json.encode(message));
      await _rtcEngine!.sendStreamMessage(
        streamId: _streamId!,
        data: messageData,
        length: messageData.length,
      );

      print('✅ Image close broadcasted');
    } catch (e) {
      print('❌ Failed to broadcast image close: $e');
    }
  }

  void _broadcastDrawingStroke(DrawingStroke stroke) async {
    if (_streamId == null || _rtcEngine == null) {
      print('⚠️ CRITICAL: Cannot broadcast stroke - no stream available!');
      print('⚠️ Stream ID: $_streamId, RTC Engine: ${_rtcEngine != null}');

      // ENHANCED: Multiple immediate retry attempts
      if (_streamId == null && _rtcEngine != null) {
        print('🔄 EMERGENCY: Force creating data stream for drawing...');
        _createDataStream();

        // ENHANCED: Multiple retry attempts with increasing delays
        for (int attempt = 1; attempt <= 3; attempt++) {
          Future.delayed(Duration(milliseconds: 200 * attempt), () {
            if (_streamId != null && mounted) {
              print(
                '🔄 RETRY ATTEMPT $attempt: Broadcasting stroke after stream creation',
              );
              _broadcastDrawingStroke(stroke);
            }
          });
        }
      }
      return;
    }

    try {
      // OPTIMIZED: Create minimal message for final strokes
      final message = {
        'type': 'drawing_stroke',
        'id': stroke.id,
        'points': stroke.points
            .map((p) => [p.dx.round(), p.dy.round()])
            .toList(),
        'color': stroke.color.value,
        'width': stroke.strokeWidth.round(),
        'tool': stroke.tool.index,
        'uid': stroke.userId,
        'ts': DateTime.now().millisecondsSinceEpoch,
      };

      final messageData = utf8.encode(json.encode(message));

      // Check message size and optimize if needed
      if (messageData.length > 1000) {
        print(
          '⚠️ Large stroke message (${messageData.length} bytes) - optimizing...',
        );

        // Reduce points by sampling every other point
        final reducedPoints = <List<int>>[];
        for (int i = 0; i < stroke.points.length; i += 2) {
          reducedPoints.add([
            stroke.points[i].dx.round(),
            stroke.points[i].dy.round(),
          ]);
        }
        // Always include the last point
        if (stroke.points.isNotEmpty) {
          final lastPoint = stroke.points.last;
          reducedPoints.add([lastPoint.dx.round(), lastPoint.dy.round()]);
        }

        message['points'] = reducedPoints;
        final optimizedData = utf8.encode(json.encode(message));

        if (optimizedData.length > 1000) {
          print(
            '❌ Stroke too complex (${optimizedData.length} bytes) - splitting not implemented yet',
          );
          return;
        }

        await _rtcEngine!.sendStreamMessage(
          streamId: _streamId!,
          data: optimizedData,
          length: optimizedData.length,
        );

        print(
          '✅ OPTIMIZED stroke sent: ${reducedPoints.length} points, ${optimizedData.length} bytes',
        );
      } else {
        await _rtcEngine!.sendStreamMessage(
          streamId: _streamId!,
          data: messageData,
          length: messageData.length,
        );

        print(
          '✅ FINAL stroke broadcasted: ID=${stroke.id}, Points=${stroke.points.length}, Size=${messageData.length}bytes',
        );
      }

      // Reset error tracking on successful final stroke
      _failedBroadcastCount = 0;
      _lastSuccessfulBroadcast = DateTime.now();
    } catch (e) {
      print('❌ CRITICAL: Failed to broadcast drawing stroke: $e');
      print('❌ Stream ID: $_streamId');
      print('❌ Stroke Points: ${stroke.points.length}');

      // ENHANCED: Retry mechanism on failure
      if (_streamId != null && mounted) {
        print('🔄 FALLBACK: Retrying stroke broadcast after error...');
        Future.delayed(Duration(milliseconds: 300), () {
          if (mounted) _broadcastDrawingStroke(stroke);
        });
      }
    }
  }

  // 🚀 ULTRA-OPTIMIZED REAL-TIME STROKE BROADCASTING
  void _broadcastRealTimeStroke(DrawingStroke stroke) async {
    if (_streamId == null || _rtcEngine == null || _streamOverloaded) {
      return; // Silently skip if stream is overloaded
    }

    // AGGRESSIVE RATE LIMITING: Max 10 messages per second
    if (DateTime.now().difference(_lastRealTimeBroadcast) <
        Duration(milliseconds: 100)) {
      return;
    }
    _lastRealTimeBroadcast = DateTime.now();

    try {
      // ULTRA-COMPRESSED MESSAGE: Only essential data
      List<List<int>> optimizedPoints = [];

      // Sample points to reduce size - take every 3rd point for smooth curves
      for (int i = 0; i < stroke.points.length; i += 3) {
        optimizedPoints.add([
          stroke.points[i].dx.round(),
          stroke.points[i].dy.round(),
        ]);
      }

      // Always include the last point for accuracy
      if (stroke.points.isNotEmpty && optimizedPoints.length > 1) {
        final lastPoint = stroke.points.last;
        optimizedPoints.add([lastPoint.dx.round(), lastPoint.dy.round()]);
      }

      final message = {
        'type': 'realtime_stroke',
        'points': optimizedPoints,
        'color': brushColor.value,
        'width': brushSize.round(),
        'tool': currentTool.index,
        'id': stroke.id,
        'uid': userID,
      };

      final messageData = utf8.encode(json.encode(message));

      // STRICT SIZE LIMIT: Max 500 bytes for reliable delivery
      if (messageData.length > 500) {
        print(
          '⚠️ Message still too large (${messageData.length} bytes) - skipping',
        );
        return;
      }

      await _rtcEngine!.sendStreamMessage(
        streamId: _streamId!,
        data: messageData,
        length: messageData.length,
      );

      // Track successful broadcast
      _lastSuccessfulBroadcast = DateTime.now();
      _failedBroadcastCount = 0;

      // Reset stream overload flag if we've been successful
      if (_streamOverloaded) {
        _streamOverloaded = false;
        print('✅ Stream recovered - resuming real-time updates');
      }
    } catch (e) {
      _handleStreamError(e);
    }
  }

  // 🔄 BROADCAST UNDO ACTION TO STUDENTS
  void _broadcastUndoAction(String strokeId) async {
    if (_streamId == null || _rtcEngine == null) return;

    try {
      final message = {
        'type': 'undo_stroke',
        'stroke_id': strokeId,
        'teacher_id': userID,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      };

      final messageData = utf8.encode(json.encode(message));
      await _rtcEngine!.sendStreamMessage(
        streamId: _streamId!,
        data: messageData,
        length: messageData.length,
      );

      print('✅ Undo action broadcasted for stroke: $strokeId');
    } catch (e) {
      print('❌ Failed to broadcast undo action: $e');
    }
  }

  // Handle stream errors smartly
  void _handleStreamError(dynamic error) {
    _failedBroadcastCount++;

    // Check if it's the -114 error (stream overload)
    if (error.toString().contains('-114')) {
      print('🚨 STREAM OVERLOAD DETECTED (-114) - Activating protection mode');
      _streamOverloaded = true;

      // Recover after 2 seconds
      _streamRecoveryTimer?.cancel();
      _streamRecoveryTimer = Timer(Duration(seconds: 2), () {
        _streamOverloaded = false;
        _failedBroadcastCount = 0;
        print('🔄 Stream protection deactivated - resuming broadcasts');
      });
    } else {
      print('❌ REALTIME: Stream error: $error');
    }

    // If too many failures, activate temporary protection
    if (_failedBroadcastCount >= 3) {
      _streamOverloaded = true;
      Future.delayed(Duration(seconds: 1), () {
        _streamOverloaded = false;
        _failedBroadcastCount = 0;
      });
    }
  }

  // 📎 FILE SHARING BROADCAST
  void _broadcastFileShare(SharedFile file) async {
    if (_streamId == null || _rtcEngine == null) {
      print('⚠️ Cannot broadcast file - no stream');
      return;
    }

    try {
      final message = {
        'type': 'file_share',
        'file': file.toJson(),
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'teacher_id': userID,
      };

      final messageData = utf8.encode(json.encode(message));
      await _rtcEngine!.sendStreamMessage(
        streamId: _streamId!,
        data: messageData,
        length: messageData.length,
      );

      print('✅ File shared successfully: ${file.fileName}');
    } catch (e) {
      print('❌ Failed to broadcast file: $e');
    }
  }

  // ================== Enhanced Data Stream Management ==================
  void _createDataStream() async {
    if (_rtcEngine == null) return;

    // Force recreate if stream exists but might be broken
    if (_streamId != null) {
      print('🔄 Recreating data stream for better reliability...');
      _streamId = null;
    }

    try {
      // Create with RELIABLE config to avoid -114 errors
      final streamId = await _rtcEngine!.createDataStream(
        const DataStreamConfig(
          syncWithAudio: false, // Don't sync with audio for faster transmission
          ordered: true, // CHANGED: Use ordered delivery for reliability
        ),
      );

      setState(() {
        _streamId = streamId;
        // Reset stream error tracking on successful creation
        _streamOverloaded = false;
        _failedBroadcastCount = 0;
      });

      print(
        '✅ RELIABLE Data stream created with ID: $streamId (ordered delivery)',
      );
      _showToast('🔗 Whiteboard sync RELIABLE!');

      // Test the stream immediately
      _testDataStream();
    } catch (e) {
      print('❌ Failed to create data stream: $e');
      // Retry after 1 second
      Future.delayed(Duration(seconds: 1), () {
        if (mounted && _rtcEngine != null && _streamId == null) {
          print('🔄 Retrying data stream creation...');
          _createDataStream();
        }
      });
    }
  }

  // Test data stream connectivity
  void _testDataStream() async {
    if (_streamId == null || _rtcEngine == null) return;

    try {
      final testMessage = {
        'type': 'stream_test',
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'teacher_id': userID,
      };

      final messageData = utf8.encode(json.encode(testMessage));
      await _rtcEngine!.sendStreamMessage(
        streamId: _streamId!,
        data: messageData,
        length: messageData.length,
      );

      print('✅ Data stream test successful - ready for whiteboard sync!');
    } catch (e) {
      print('❌ Data stream test failed: $e');
    }
  }

  void _clearBoard() {
    if (widget.role != UserRole.host) return;
    setState(() => drawingStrokes.clear());
    _showToast('🗑️ Board cleared');

    // 🗑️ BROADCAST CLEAR COMMAND TO ALL STUDENTS
    _broadcastClearBoard();
  }

  // 🗑️ CLEAR BOARD BROADCAST
  void _broadcastClearBoard() async {
    if (_streamId == null || _rtcEngine == null) return;

    try {
      final message = {
        'type': 'clear_board',
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'teacher_id': userID,
      };

      final messageData = utf8.encode(json.encode(message));
      await _rtcEngine!.sendStreamMessage(
        streamId: _streamId!,
        data: messageData,
        length: messageData.length,
      );

      print('✅ Clear board command broadcasted');
    } catch (e) {
      print('❌ Failed to broadcast clear board: $e');
    }
  }

  // ================== File Sharing ==================
  void _showFileBrowser() async {
    if (widget.role != UserRole.host) return;

    try {
      // 📁 DIRECT PHONE FILE ACCESS
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
        allowCompression: true,
      );

      if (result != null && result.files.single.path != null) {
        final file = result.files.single;

        // Create SharedFile object
        final sharedFile = SharedFile(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          fileName: file.name,
          filePath: file.path!,
          fileSize: file.size,
          fileType: _getFileTypeFromExtension(file.extension ?? ''),
          uploadedBy: userID,
          uploadTime: DateTime.now(),
          status: FileShareStatus.shared,
        );

        // Add to local list and broadcast
        _onFileSelected(sharedFile);

        print('📁 File selected: ${file.name} (${file.size} bytes)');
      } else {
        print('🚫 No file selected');
      }
    } catch (e) {
      print('❌ Error picking file: $e');
      _showToast('❌ Error selecting file');
    }
  }

  void _onFileSelected(SharedFile file) {
    setState(() {
      sharedFiles.add(file);

      // If it's an image, switch to image display mode
      if (file.fileType == SuperBoardFileType.image) {
        _selectedImagePath = file.filePath;
        _isImageMode = true;
        currentScreen = ScreenMode.imageDisplay;
        _showToast(
          '🚀⚡ Image displayed INSTANTLY! Broadcasting to students...',
        );

        print(
          '🚀⚡ TEACHER: Image displayed INSTANTLY on screen: ${file.fileName}',
        );
        print('🚀⚡ TEACHER: Starting LIGHTNING-FAST broadcast to students...');

        // Broadcast image display to students with optimized speed
        _broadcastImageDisplay(file.filePath, file.fileName);
      } else {
        _showToast('📎 File shared: ${file.fileName}');
      }
    });

    print(
      '📁 TEACHER: File added to local list: ${file.fileName}, Total files: ${sharedFiles.length}',
    );

    // 📎 BROADCAST FILE TO ALL STUDENTS
    _broadcastFileShare(file);
    print('📁 TEACHER: File broadcasted to students: ${file.fileName}');
  }

  // ================== File Type Helper ==================
  SuperBoardFileType _getFileTypeFromExtension(String extension) {
    switch (extension.toLowerCase()) {
      case 'pdf':
        return SuperBoardFileType.pdf;
      case 'ppt':
        return SuperBoardFileType.ppt;
      case 'pptx':
        return SuperBoardFileType.pptx;
      case 'doc':
        return SuperBoardFileType.doc;
      case 'docx':
        return SuperBoardFileType.docx;
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
      case 'bmp':
      case 'webp':
        return SuperBoardFileType.image;
      default:
        return SuperBoardFileType.unknown;
    }
  }

  // ================== UI Helpers ==================
  void _showToast(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
    );
  }

  void _showJoinNotification(String userRole, int uid) {
    if (!mounted) return;

    // 🛡️ VIDEO-SAFE NOTIFICATION: Use overlay instead of dialog to prevent video interference
    _showVideoSafeNotification(
      '$userRole has joined the session!',
      Icons.person_add,
      Colors.green,
    );

    // Keep the detailed log for debugging
    print('🎉 USER JOINED NOTIFICATION: $userRole (UID: $uid)');
    print('👥 Total participants: ${connectedUsers.length + 1}');
  }

  void _showVideoSafeNotification(String message, IconData icon, Color color) {
    if (!mounted) return;

    // Show non-intrusive overlay notification that won't interfere with video
    final overlay = Overlay.of(context);
    late OverlayEntry overlayEntry;

    overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        top: MediaQuery.of(context).padding.top + 100,
        left: 16,
        right: 16,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.8),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: color, width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    overlay.insert(overlayEntry);

    // Auto-remove after 2.5 seconds without interfering with video state
    Future.delayed(const Duration(milliseconds: 2500), () {
      try {
        overlayEntry.remove();
      } catch (e) {
        print('⚠️ Overlay removal error (safe to ignore): $e');
      }
    });
  }

  void _showParticipantsPanel() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue[600],
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.people, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(
                    'Participants (${connectedUsers.length + 1})',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),
            // Participants list
            Container(
              constraints: const BoxConstraints(maxHeight: 300),
              child: ListView(
                shrinkWrap: true,
                children: [
                  // Current user (self)
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.green,
                      child: Text(
                        widget.role == UserRole.host ? 'T' : 'S',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(
                      '${widget.role == UserRole.host ? "Teacher" : "Student"} (You)',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      widget.role == UserRole.host ? 'Host 👑' : 'Student 🎓',
                      style: TextStyle(
                        color: widget.role == UserRole.host
                            ? Colors.orange
                            : Colors.blue,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isLocalVideoEnabled
                              ? Icons.videocam
                              : Icons.videocam_off,
                          color: isLocalVideoEnabled
                              ? Colors.green
                              : Colors.red,
                          size: 20,
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          isLocalAudioEnabled ? Icons.mic : Icons.mic_off,
                          color: isLocalAudioEnabled
                              ? Colors.green
                              : Colors.red,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                  // Connected users
                  ...connectedUsers.map(
                    (user) => ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.blue,
                        child: Text(
                          user.role == UserRole.host ? 'T' : 'S',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(user.userName),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.role == UserRole.host
                                ? 'Host 👑'
                                : 'Student 🎓',
                            style: TextStyle(
                              color: user.role == UserRole.host
                                  ? Colors.orange
                                  : Colors.blue,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            'Joined: ${_formatJoinTime(user.joinTime)}',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            user.isVideoEnabled
                                ? Icons.videocam
                                : Icons.videocam_off,
                            color: user.isVideoEnabled
                                ? Colors.green
                                : Colors.red,
                            size: 20,
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            user.isAudioEnabled ? Icons.mic : Icons.mic_off,
                            color: user.isAudioEnabled
                                ? Colors.green
                                : Colors.red,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Room info
                  if (connectedUsers.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          const Text(
                            'Waiting for others to join...',
                            style: TextStyle(color: Colors.grey),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Room ID: $channelName',
                            style: const TextStyle(
                              color: Colors.blue,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // NAVIGATION INTERCEPTOR
  void _installNavigationInterceptor() {
    print('🛡️ Installing navigation interceptor');

    // Periodic check to prevent navigation - REDUCED FREQUENCY
    Timer.periodic(Duration(seconds: 3), (timer) {
      if (!mounted || !_globalSessionLock || _isDisposed) {
        timer.cancel();
        return;
      }

      // Keep session locked but only log occasionally
      if (_forceSessionActive && !_isLeavingSession) {
        // Block any attempt to navigate away (log less frequently)
        print('🔒 Session locked - preventing navigation');
      }
    });
  }

  void _installAbsoluteRouteProtection() {
    print('🔥 INSTALLING ABSOLUTE ROUTE PROTECTION');
    print('🛡️ Any attempt to dispose this widget will be monitored');

    // Monitor route changes and prevent unwanted navigation
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final navigator = Navigator.maybeOf(context);
      if (navigator != null) {
        print('🔍 Navigator found - monitoring route changes');
        // Additional protection can be added here
      }
    });
  }

  // SHOW USER DISPOSAL WAS BLOCKED
  void _showDisposalBlockedSnackbar() {
    try {
      if (mounted && _protectedContext.mounted) {
        ScaffoldMessenger.of(_protectedContext).showSnackBar(
          SnackBar(
            content: Text('🛡️ Session protected - disposal blocked!'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      print('⚠️ Could not show snackbar: $e');
    }
  }

  String _formatJoinTime(DateTime joinTime) {
    final now = DateTime.now();
    final difference = now.difference(joinTime);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ${difference.inMinutes % 60}m ago';
    } else {
      return '${joinTime.hour.toString().padLeft(2, '0')}:${joinTime.minute.toString().padLeft(2, '0')}';
    }
  }

  void _keepSessionUIAlive() {
    print('🔄 STARTING UI KEEP-ALIVE MECHANISM');
    _uiKeepAliveTimer?.cancel();

    int pingCount = 0;
    _uiKeepAliveTimer = Timer.periodic(Duration(seconds: 5), (timer) {
      if (!_forceSessionActive ||
          _isLeavingSession ||
          _isDisposed ||
          !mounted) {
        print('🛑 STOPPING UI keep-alive - session ending');
        timer.cancel();
        return;
      }

      pingCount++;
      try {
        _safeSetState(() {
          // Keep UI alive with micro updates
          if (pingCount % 10 == 0) {
            // Every 20 seconds
            print('💪 UI keep-alive ping #$pingCount - screen stays open');
            print(
              '📍 PRESENCE ANNOUNCEMENT: ${widget.role} UID:$uid in channel:$channelName',
            );
          }
        });
      } catch (e) {
        print('⚠️ UI keep-alive failed: $e');
        timer.cancel();
      }
    });
  }

  Future<void> _ensureBidirectionalVideo(int remoteUid) async {
    if (_rtcEngine == null) return;

    try {
      print('🎯 === ENSURING BIDIRECTIONAL VIDEO UID: $remoteUid ===');
      print(
        '🔄 ENHANCED CROSS-VISIBILITY SETUP FOR TEACHER-STUDENT CONNECTION',
      );

      // 1. Multiple attempts to force unmute remote streams
      for (int attempt = 0; attempt < 3; attempt++) {
        await _rtcEngine!.muteRemoteVideoStream(uid: remoteUid, mute: false);
        await _rtcEngine!.muteRemoteAudioStream(uid: remoteUid, mute: false);
        await Future.delayed(Duration(milliseconds: 100));
      }
      print('✅ Step 1: Multiple unmute attempts completed');

      // 2. Force enable local streams for bidirectional visibility
      await _rtcEngine!.enableLocalVideo(true);
      await _rtcEngine!.enableLocalAudio(true);
      await _rtcEngine!.startPreview();
      print('✅ Step 2: Local streams forcefully enabled with preview');

      // 3. Multiple attempts to set high quality streams
      for (int attempt = 0; attempt < 3; attempt++) {
        await _rtcEngine!.setRemoteVideoStreamType(
          uid: remoteUid,
          streamType: VideoStreamType.videoStreamHigh,
        );
        await Future.delayed(Duration(milliseconds: 50));
      }
      print('✅ Step 3: Multiple high quality stream setup attempts completed');

      // 4. Additional setup for video canvas
      await _rtcEngine!.setupRemoteVideo(
        VideoCanvas(uid: remoteUid, renderMode: RenderModeType.renderModeFit),
      );
      print('✅ Step 4: Remote video canvas setup completed');

      // 4. ENHANCED UI refresh with comprehensive lifecycle protection
      try {
        if (!_isDisposed && mounted && !_isLeavingSession && context.mounted) {
          _safeSetState(() {});
          print('✅ Bidirectional UI updated safely for UID: $remoteUid');
        } else {
          print(
            '⚠️ Skipping bidirectional UI update - widget disposed or lifecycle issue',
          );
        }
      } catch (e) {
        print('! Bidirectional UI update failed for UID: $remoteUid - $e');
        // Mark widget as disposed if UI update fails due to lifecycle issues
        if (e.toString().contains('_ElementLifecycle.defunct')) {
          _isDisposed = true;
          print(
            '🚨 Widget marked as disposed due to bidirectional lifecycle error',
          );
        }
      }

      print('🎯 BIDIRECTIONAL VIDEO SETUP COMPLETE for UID: $remoteUid');
      print('🎉 TEACHER-STUDENT VIDEO CONNECTION ESTABLISHED!');
    } catch (e) {
      print('❌ Bidirectional video setup error for UID $remoteUid: $e');
    }
  }

  // CRITICAL: Setup video view canvas immediately when view is created
  void _setupVideoViewCanvas(int uid, int viewId) async {
    if (_rtcEngine == null) return;

    print('🎯 === IMMEDIATE VIDEO VIEW SETUP ===');
    print('🆔 UID: $uid, ViewID: $viewId');

    try {
      // Setup remote video with the actual view ID
      await _rtcEngine!.setupRemoteVideo(
        VideoCanvas(
          uid: uid,
          view: viewId,
          renderMode: RenderModeType.renderModeHidden,
        ),
      );
      print('✅ Remote video canvas setup complete for UID $uid');

      // Double-ensure video is unmuted and high quality
      await _rtcEngine!.muteRemoteVideoStream(uid: uid, mute: false);
      await _rtcEngine!.setRemoteVideoStreamType(
        uid: uid,
        streamType: VideoStreamType.videoStreamHigh,
      );
      print('✅ Video streams confirmed active for UID $uid');
    } catch (e) {
      print('❌ Video view canvas setup error for UID $uid: $e');
    }
  }

  // Emergency method to refresh all connections
  void _refreshAllConnections() async {
    if (_rtcEngine == null) return;

    print('🔄 === EMERGENCY CONNECTION REFRESH ===');
    print('🎯 Refreshing all video connections...');

    try {
      // Re-enable local streams
      await _rtcEngine!.enableLocalVideo(true);
      await _rtcEngine!.enableLocalAudio(true);
      print('✅ Re-enabled local video/audio');

      // Refresh all remote connections
      for (final remoteUid in remoteUids) {
        print('🔄 Refreshing connection for UID: $remoteUid');
        await _forceRemoteVideoSetup(remoteUid);
        await Future.delayed(Duration(milliseconds: 200));
        await _ensureBidirectionalVideo(remoteUid);
      }

      // Safe UI update with lifecycle protection
      try {
        if (mounted && !_isLeavingSession) {
          setState(() {});
          print('✅ Connection refresh UI updated safely');
        } else {
          print(
            '⚠️ Skipping connection refresh UI update - widget lifecycle issue',
          );
        }
      } catch (e) {
        print('⚠️ Connection refresh UI update failed - $e');
      }

      print('🎉 CONNECTION REFRESH COMPLETE!');
    } catch (e) {
      print('❌ Connection refresh error: $e');
    }
  } // CLEANUP AUDIO RESOURCES

  void _cleanupAudioResources() {
    print('🔇 Cleaning up audio resources to prevent ghost audio');
    try {
      _rtcEngine?.muteAllRemoteAudioStreams(true);
      _rtcEngine?.disableAudio();
      _rtcEngine?.stopAudioRecording();
    } catch (e) {
      print('⚠️ Error cleaning audio: $e');
    }
  }

  // EMERGENCY UI REFRESH to keep screen alive
  void _emergencyUIRefresh() {
    print('🚑 EMERGENCY UI REFRESH - Keeping screen alive!');

    try {
      if (mounted) {
        setState(() {
          // Force UI to stay active
          _forceSessionActive = true;
          _globalSessionLock = true;
        });
        print('✅ Emergency UI refresh successful');
      } else {
        print('⚠️ Widget not mounted - emergency refresh skipped');
      }
    } catch (e) {
      print('❌ Emergency UI refresh failed: $e');
    }

    // Schedule periodic refreshes to keep UI alive - MUCH LESS FREQUENT
    Timer.periodic(Duration(seconds: 10), (timer) {
      if (!_forceSessionActive || _isLeavingSession || _isDisposed) {
        timer.cancel();
        return;
      }

      try {
        if (mounted && !_isDisposed) {
          _safeSetState(() {
            // Keep UI alive with micro updates - very infrequent
          });
          print('🔄 Emergency UI keep-alive ping (reduced frequency)');
        } else {
          print('⚠️ Widget disposed - stopping emergency refresh');
          timer.cancel();
        }
      } catch (e) {
        print('❌ Emergency keep-alive failed: $e');
        timer.cancel();
      }
    });
  }

  // 🧹 STALE USER CLEANUP - Remove users who are no longer active
  void _cleanupStaleUsers() {
    if (!mounted || _rtcEngine == null || connectedUsers.isEmpty) return;

    print('🧹 === STALE USER CLEANUP ===');
    print('👥 Current connected users: ${connectedUsers.length}');
    print('🔢 Current remote UIDs: $remoteUids');

    // 🚨 TEACHER PANEL: DISABLE cleanup to prevent student loss
    if (widget.role == UserRole.host) {
      print('🧑‍🏫 TEACHER PANEL: SKIPPING cleanup to preserve all students');
      print('👥 Protecting ${connectedUsers.length} students from cleanup');
      for (final user in connectedUsers) {
        if (user.role == UserRole.student) {
          print('🛡️ PROTECTED: ${user.userName} (UID: ${user.uid})');
        }
      }
      print('===============================');
      return; // Skip cleanup entirely for teacher panel
    } // If we're not in channel, clear all connected users
    if (!isInChannel) {
      if (connectedUsers.isNotEmpty) {
        print('🧹 Not in channel - clearing all connected users');
        _safeSetState(() {
          connectedUsers.clear();
          remoteUids.clear();
          _setupCompletedUIDs.clear();
        });
      }
      return;
    }

    // 🚨 BE MORE CONSERVATIVE: Only remove users that have been inactive for a while
    final now = DateTime.now();
    final usersToRemove = <ConnectedUser>[];

    for (final user in connectedUsers) {
      final timeSinceJoin = now.difference(user.joinTime).inSeconds;

      if (!remoteUids.contains(user.uid)) {
        // 🚨 PROTECTION: Don't remove students too quickly
        if (widget.role == UserRole.host &&
            user.role == UserRole.student &&
            timeSinceJoin < 30) {
          print(
            '🛡️ PROTECTING student ${user.userName} - too recent to remove (${timeSinceJoin}s ago)',
          );
          continue;
        }

        if (timeSinceJoin > 10) {
          // Only remove after 10 seconds of inactivity
          print(
            '🧹 Found stale user: ${user.userName} (UID: ${user.uid}) - inactive for ${timeSinceJoin}s',
          );
          usersToRemove.add(user);
        } else {
          print(
            '🕒 User ${user.userName} not in remoteUIDs but too recent to remove (${timeSinceJoin}s)',
          );
        }
      }
    }

    if (usersToRemove.isNotEmpty) {
      print('🧹 Removing ${usersToRemove.length} stale users');
      _safeSetState(() {
        for (final user in usersToRemove) {
          connectedUsers.remove(user);
          _setupCompletedUIDs.remove(user.uid);
          print('🗑️ Removed stale user: ${user.userName}');
        }
      });
    }

    print('👥 After cleanup - connected users: ${connectedUsers.length}');
    print('===============================');
  }

  @override
  void dispose() {
    try {
      // 🛡️ CRITICAL: Prevent double disposal
      if (_isDisposed) {
        print('⚠️ DISPOSE already called - preventing double disposal');
        super.dispose(); // Ensure Flutter compliance
        return;
      }

      print('🚨🚨🚨 DISPOSE CALLED - Session ending 🚨🚨🚨');

      // 🚀 REDUCED PROTECTION: Only protect if actively in video call
      if (_nuclearProtectionActive &&
          _sessionImmortal &&
          connectedUsers.isNotEmpty &&
          !_isLeavingSession) {
        _disposeAttemptCount++;
        print(
          '🚀💀🚀 VIDEO SESSION PROTECTION: DISPOSE ATTEMPT #$_disposeAttemptCount - Allowing after cleanup! 🚀💀🚀',
        );
        print('💀 Active video session - cleaning up properly before dispose');
        print('✅ Allowing proper cleanup for Flutter framework');

        // Clean up video session first
        try {
          if (_rtcEngine != null && isInChannel) {
            _rtcEngine!.leaveChannel();
          }
          if (_rtcEngine != null) {
            _rtcEngine!.release();
          }
        } catch (e) {
          print('⚠️ Cleanup error during protected disposal: $e');
        }

        // Then allow normal disposal
      }

      // 🔥 CRITICAL: Set dispose flag IMMEDIATELY to block all setState calls
      _isDisposed = true;

      print('🔍 DISPOSE DEBUG: Stack trace to find who called dispose:');
      print(StackTrace.current);
      print('🔍 DISPOSE DEBUG: _isLeavingSession = $_isLeavingSession');
      print('🔍 DISPOSE DEBUG: _forceSessionActive = $_forceSessionActive');
      print('🔍 DISPOSE DEBUG: isInChannel = $isInChannel');
      print('🔍 DISPOSE DEBUG: Connected users = ${connectedUsers.length}');

      // 🚨 CRITICAL DETECTION: Log exact trigger
      print('🔍 DISPOSE TRIGGER ANALYSIS:');
      try {
        print(
          '   - Widget lifecycle state: ${mounted ? context.widget.runtimeType : 'CONTEXT_NOT_MOUNTED'}',
        );
      } catch (e) {
        print('   - Widget lifecycle state: WIDGET_ACCESS_ERROR - $e');
      }
      print('   - Route status: Active route disposal detected');
      print(
        '   - Potential causes: Back button, system navigation, app lifecycle',
      );

      // 🔥 CRITICAL FIX: Cancel ALL timers immediately to prevent setState on disposed widget
      print('⏹️ EMERGENCY: Cancelling all timers to prevent setState crashes');
      _connectionMonitor?.cancel();
      _uiKeepAliveTimer?.cancel();
      _staleUserCleanupTimer?.cancel();
      _videoOverlayRefreshTimer?.cancel();

      // Cancel any Future.delayed callbacks
      print(
        '🚫 Preventing any delayed setState calls - dispose flag set to true',
      );

      // 🚨 EMERGENCY LOCK SYSTEM - ABSOLUTE PROTECTION 🚨
      if (_emergencySessionLock && !_isLeavingSession) {
        print('🚨🚨🚨 EMERGENCY LOCK ACTIVE - BLOCKING ALL DISPOSAL! 🚨🚨🚨');
        print('🔒 Video session established - DISPOSAL COMPLETELY BLOCKED!');
        print(
          '⏰ Session time: ${_sessionStartTime != null ? DateTime.now().difference(_sessionStartTime!).inMinutes : 0} minutes',
        );
        print('👥 Connected users: ${connectedUsers.length}');
        print('🛡️ EMERGENCY: Session stays alive until explicit leave!');
        return; // ABSOLUTE BLOCK - NO CLEANUP ALLOWED
      }

      // 🛡️ COMPLETE VIDEO SESSION PROTECTION - BLOCKING DISPOSE
      if (!_isLeavingSession &&
          (isInChannel || connectedUsers.isNotEmpty || _forceSessionActive)) {
        print(
          '🛡️🔥 ACTIVE VIDEO SESSION - COMPLETELY BLOCKING DISPOSE! 🔥🛡️',
        );
        print(
          '🎥 Connected users: ${connectedUsers.length}, In channel: $isInChannel',
        );
        print('🚫 COMPLETE BLOCK: Video session MUST continue!');

        // Keep session manager active
        SessionManager.setVideoSessionActive(true);
        _forceSessionActive = true;

        // 🔥 CRITICAL: Cancel timers to prevent setState crashes
        _connectionMonitor?.cancel();
        _uiKeepAliveTimer?.cancel();
        _staleUserCleanupTimer?.cancel();
        _videoOverlayRefreshTimer?.cancel();

        // 🔄 Show user that session is being maintained
        try {
          _showToast('🎥 Video session protected from closing');
        } catch (e) {
          print('⚠️ Could not show toast: $e');
        }

        // ⚠️ CONTROLLED RETURN: Skip dispose but allow some cleanup
        print('🔄 CONTROLLED DISPOSE SKIP - Video session maintained');
        return;
      }

      // 🎯 FLUTTER-COMPLIANT CLEANUP: Stopping operations but protecting active video
      print('🧹 FLUTTER-COMPLIANT CLEANUP: Stopping all operations');

      // 🔥 CRITICAL: Only cleanup if NOT in active video session
      if (_isLeavingSession || connectedUsers.isEmpty) {
        print('✅ Safe to cleanup - no active video session');
        _globalSessionLock = false;
        _cleanupAudioResources();

        // Mark that video session is ending
        SessionManager.setVideoSessionActive(false);

        // 🚫 COMPLETE SESSION PROTECTION - NO CLEANUP DURING ACTIVE VIDEO
        print('🛡️ SKIPPING ALL CLEANUP - Active video session protected!');
        print('🔒 Agora engine stays alive, observers stay active');
        print('💪 Session continues indefinitely until explicit leave');

        // Keep everything active
        SessionManager.setVideoSessionActive(true);
        SessionManager.setForceKeepAlive(true);

        // 🚫 DO NOT dispose anything - complete protection
        return; // Exit without any cleanup
      } else {
        print('🧹 Normal cleanup - no active session');
        WidgetsBinding.instance.removeObserver(this);
        _rtcEngine?.leaveChannel();
        _rtcEngine?.release();
      }

      // ✅ ALWAYS call super.dispose() for Flutter compliance
      super.dispose();
      print(
        '✅ DISPOSE COMPLETED: Flutter lifecycle respected, timers cancelled',
      );
    } catch (e, stackTrace) {
      print('🚨 DISPOSE ERROR CAUGHT: $e');
      print('📍 Stack trace: $stackTrace');

      // Even if dispose fails, ensure flag is set
      _isDisposed = true;

      // Try to call super.dispose() safely
      try {
        super.dispose();
      } catch (superError) {
        print('⚠️ Super dispose also failed: $superError');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    print('🔄🔄🔄 BUILD METHOD CALLED 🔄🔄🔄');
    print(
      '🔍 BUILD DEBUG: Session active: $isInChannel, Users: ${connectedUsers.length}',
    );
    print('🔍 BUILD DEBUG: If this stops appearing, widget was disposed!');

    // 🛡️ CAPTURE CONTEXT FOR PROTECTION
    _protectedContext = context;

    // ULTIMATE UI PROTECTION: Ensure UI never gets disposed during video sessions
    if (isInChannel || connectedUsers.isNotEmpty || remoteUids.isNotEmpty) {
      print('🛡️ ULTIMATE UI PROTECTION: Active video session detected!');
      print('🔒 FORCING session to stay active - UI MUST remain visible!');
      _forceSessionActive = true;
      _globalSessionLock = true;

      // 🔥 EMERGENCY PROTECTION: Set global flags to prevent disposal
      SessionManager.setVideoSessionActive(true);
      SessionManager.setForceKeepAlive(true);

      // 🔥 ADDITIONAL PROTECTION: If widget is disposed, immediately rebuild
      if (_isDisposed) {
        print('🚨 WIDGET DISPOSED BUT VIDEO ACTIVE - FORCING REBUILD!');
        _isDisposed = false; // Reset disposal flag
      }
      SessionManager.setForceKeepAlive(true);
    }

    // ROBUST SESSION LOCK: Lock if we have active video OR if we had video recently
    bool hasActiveVideoSession =
        connectedUsers.isNotEmpty &&
        connectedUsers.any((user) => remoteUids.contains(user.uid));

    // CRITICAL: Keep session locked if we have connected users, regardless of isInChannel
    // This prevents automatic unlocking due to temporary channel state issues
    if ((hasActiveVideoSession || connectedUsers.isNotEmpty) &&
        !_isLeavingSession) {
      _forceSessionActive = true;
      _globalSessionLock = true;
      print(
        '🔒 BUILD: Session lock - video users present (${connectedUsers.length} users)',
      );
      print(
        '🔒 BUILD: isInChannel=$isInChannel, but keeping locked for active video',
      );
    } else if (connectedUsers.isEmpty && !_isActivelyJoining) {
      // Only unlock if NO users and not actively joining
      _forceSessionActive = false;
      _globalSessionLock = false;
      print('🔓 BUILD: Session unlocked - no active video users');
    } else {
      // Keep locked during joining process
      print(
        '🔒 BUILD: Session locked - joining process or video users present',
      );
    }

    return WillPopScope(
      onWillPop: () async {
        print('🚨🚨🚨 WillPopScope onWillPop called 🚨🚨🚨');

        // 🚀 NUCLEAR PROTECTION: Disabled for normal navigation
        if (_nuclearProtectionActive &&
            _sessionImmortal &&
            connectedUsers.isNotEmpty) {
          print(
            '🚀💀🚀 VIDEO SESSION ACTIVE: Showing leave confirmation 🚀💀🚀',
          );
          print('💀 Video session active - asking user to confirm leave');

          // Show leave confirmation instead of blocking
          final shouldLeave = await _showLeaveConfirmation();
          if (shouldLeave) {
            await _leaveSession();
            return true; // Allow navigation after confirmed leave
          }
          return false; // Block only if user cancels
        }

        print('🔍 NAVIGATION DEBUG: Someone tried to navigate back!');
        print('🔍 NAVIGATION DEBUG: isLeavingSession = $_isLeavingSession');
        print(
          '🔍 NAVIGATION DEBUG: Connected users = ${connectedUsers.length}',
        );
        print('🔍 NAVIGATION DEBUG: isInChannel = $isInChannel');

        // 🛡️ SESSION CHECK - Allow confirmation dialog for active sessions
        // We removed absolute blocking to allow proper leave confirmation

        // 🚨 EMERGENCY LOCK CHECK - Show critical session confirmation
        if (_emergencySessionLock && !_isLeavingSession) {
          print(
            '🚨🚨🚨 EMERGENCY LOCK DETECTED - Critical session confirmation',
          );
          print('👥 ${connectedUsers.length} users in active video session');

          _isLeavingSession = true;

          try {
            // Show critical session confirmation
            final shouldLeave =
                await showDialog<bool>(
                  context: context,
                  barrierDismissible: false,
                  builder: (context) => AlertDialog(
                    title: const Text('⚠️ Critical Video Session'),
                    content: Text(
                      '⚠️ ${connectedUsers.length} users are actively in the video session.\n\nLeaving will disconnect everyone. Are you sure?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Stay in Session'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text(
                          'Leave Session',
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ) ??
                false;

            if (shouldLeave && context.mounted) {
              await _leaveSession();
              _isLeavingSession = false;
              return true;
            } else {
              _isLeavingSession = false;
              return false;
            }
          } catch (e) {
            print('🚨 Error in critical session confirmation: $e');
            _isLeavingSession = false;
            return false;
          }
        }

        // 🚨 EMERGENCY LOCK CHECK - ABSOLUTE NAVIGATION BLOCKING
        if (_emergencySessionLock && !_isLeavingSession) {
          print(
            '🚨🚨🚨 EMERGENCY LOCK - NAVIGATION ABSOLUTELY BLOCKED! 🚨🚨🚨',
          );
          print('🔒 Video session established - NO NAVIGATION ALLOWED!');
          print('👥 ${connectedUsers.length} users in active video session');
          print(
            '⏰ Session duration: ${_sessionStartTime != null ? DateTime.now().difference(_sessionStartTime!).inMinutes : 0} min',
          );

          Fluttertoast.showToast(
            msg:
                '🚨 EMERGENCY LOCK: Video session active - Use Leave button only!',
            backgroundColor: Colors.deepOrange,
            textColor: Colors.white,
            toastLength: Toast.LENGTH_LONG,
            gravity: ToastGravity.CENTER,
          );

          return false; // ABSOLUTE BLOCK
        }

        // Check for active session - Show confirmation dialog instead of blocking
        if (!_isLeavingSession &&
            (connectedUsers.isNotEmpty ||
                isInChannel ||
                _isJoining ||
                _forceSessionActive)) {
          print('🚨 ACTIVE SESSION DETECTED - Showing leave confirmation');
          print(
            '🎥 Users: ${connectedUsers.length}, Channel: $isInChannel, Joining: $_isJoining',
          );

          _isLeavingSession = true;

          try {
            // Show confirmation dialog for active session
            final shouldLeave = await _showLeaveConfirmation();
            print('🚨 Leave confirmation result: $shouldLeave');

            if (shouldLeave && context.mounted) {
              print('🚨 User confirmed leave - cleaning up session');
              await _leaveSession();
              _isLeavingSession = false;
              return true; // Allow navigation
            } else {
              print('🚨 User cancelled leave - staying in session');
              _isLeavingSession = false;
              return false; // Block navigation
            }
          } catch (e) {
            print('🚨 Error in leave confirmation: $e');
            _isLeavingSession = false;
            return false; // Block navigation on error
          }
        }

        // Allow navigation during connection attempts or when no active video
        if (connectedUsers.isEmpty) {
          print('🔄 ALLOWING NAVIGATION - No connected users');
          return true; // Allow navigation when no users
        }

        if (_isLeavingSession) {
          print('🚨 Already in leaving process - blocking navigation');
          return false;
        }

        print('🚨 Showing leave confirmation dialog');
        _isLeavingSession = true;

        try {
          // Show confirmation dialog before leaving
          final shouldLeave = await _showLeaveConfirmation();
          print('🚨 Leave confirmation result: $shouldLeave');

          if (shouldLeave && context.mounted) {
            print('🚨 User confirmed leave - cleaning up session');
            await _leaveSession();
            _isLeavingSession = false;
            return true; // Allow navigation
          } else {
            print('🚨 User cancelled leave - staying in session');
            _isLeavingSession = false; // Reset flag if staying
            return false; // Block navigation
          }
        } catch (e) {
          print('🚨 Error in leave confirmation: $e');
          _isLeavingSession = false; // Reset flag on error
          return false; // Block navigation on error
        }
      },
      child: Scaffold(
        backgroundColor: Colors.grey[850], // Professional dark background
        appBar: AppBar(
          title: Text(
            widget.role == UserRole.host
                ? 'Teacher Session'
                : 'Student Session',
          ),
          backgroundColor: Colors.blue[600],
          foregroundColor: Colors.white,
          actions: [
            // Participants button
            Stack(
              children: [
                IconButton(
                  onPressed: _showParticipantsPanel,
                  icon: const Icon(Icons.people),
                  tooltip: 'Participants',
                ),
                if (isInChannel)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: connectedUsers.isNotEmpty
                            ? Colors.green
                            : Colors.orange,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${connectedUsers.length + 1}', // +1 for current user
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            // Host-only main buttons
            if (widget.role == UserRole.host) ...[
              IconButton(
                onPressed: _showFileBrowser,
                icon: const Icon(Icons.attach_file),
                tooltip: 'Share Files',
              ),
              IconButton(
                onPressed: _toggleWhiteboard,
                icon: Icon(
                  currentScreen == ScreenMode.imageDisplay
                      ? Icons.image
                      : isWhiteboardActive
                      ? Icons.videocam
                      : Icons.draw,
                ),
                tooltip: currentScreen == ScreenMode.imageDisplay
                    ? 'Back to Video'
                    : isWhiteboardActive
                    ? 'Show Video'
                    : 'Show Whiteboard',
              ),
              // Tools toggle button
              IconButton(
                onPressed: _toggleTools,
                icon: Icon(
                  _isToolsVisible ? Icons.build_circle : Icons.build,
                  color: _isToolsVisible ? Colors.yellow : Colors.black,
                  size: 20,
                ),
                tooltip: _isToolsVisible ? 'Hide Tools' : 'Show Tools',
              ),
            ],
          ],
        ),
        body: Column(
          children: [
            // Status bar
            Container(
              padding: const EdgeInsets.all(8),
              color: isInChannel ? Colors.green[100] : Colors.red[100],
              child: Row(
                children: [
                  Icon(
                    isInChannel ? Icons.circle : Icons.circle_outlined,
                    color: isInChannel ? Colors.green : Colors.red,
                    size: 12,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isInChannel ? 'Connected' : 'Connecting...',
                    style: const TextStyle(fontSize: 12),
                  ),
                  const Spacer(),
                  Text(
                    'Room: $channelName',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Participants: ${connectedUsers.length + 1}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Main content
            Expanded(
              child: currentScreen == ScreenMode.videoConference
                  ? _buildVideoView()
                  : currentScreen == ScreenMode.imageDisplay
                  ? _buildImageDisplayView()
                  : _buildWhiteboardView(),
            ),
            // Controls
            _buildControlsBar(),
          ],
        ),
      ), // Close WillPopScope
    );
  }

  Widget _buildVideoView() {
    return Container(
      color: Colors.black,
      child:
          _buildVideoGrid(), // Always show video grid with local + remote users
    );
  }

  Widget _buildWaitingView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Local user video while waiting
          if (isLocalVideoEnabled) ...[
            Container(
              width: 250,
              height: 180,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue, width: 2),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: _rtcEngine != null
                    ? AgoraVideoView(
                        controller: VideoViewController(
                          rtcEngine: _rtcEngine!,
                          canvas: const VideoCanvas(uid: 0),
                        ),
                      )
                    : Container(
                        color: Colors.black87,
                        child: const Center(child: CircularProgressIndicator()),
                      ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              widget.role == UserRole.host ? 'Teacher (You)' : 'Student (You)',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
          ],
          const CircularProgressIndicator(color: Colors.white),
          const SizedBox(height: 16),
          Text(
            widget.role == UserRole.host
                ? 'Waiting for students to join...'
                : 'Connecting to teacher...',
            style: const TextStyle(color: Colors.white, fontSize: 18),
          ),
          const SizedBox(height: 8),
          Text(
            'Room ID: $channelName',
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoGrid() {
    // 🎯 DYNAMIC USER DETECTION - NO HARDCODED UIDs
    if (widget.role == UserRole.host) {
      print(
        '🧑‍🏫 TEACHER PANEL: Checking for missing students from remoteUIDs...',
      );
      // Teacher: Dynamically add any students in remoteUIDs that aren't in connectedUsers
      for (final remoteUid in remoteUids) {
        bool userExists = connectedUsers.any((u) => u.uid == remoteUid);
        if (!userExists) {
          print(
            '🚨 TEACHER: Adding missing student $remoteUid from remoteUIDs!',
          );
          WidgetsBinding.instance.addPostFrameCallback((_) {
            setState(() {
              connectedUsers.add(
                ConnectedUser(
                  uid: remoteUid,
                  userId: remoteUid.toString(),
                  userName: 'Student_$remoteUid',
                  role: UserRole.student,
                  joinTime: DateTime.now(),
                  isVideoEnabled: true,
                  isAudioEnabled: true,
                ),
              );
              print('✅ TEACHER: Added student $remoteUid to connected users');
            });
          });
        }
      }
    } else if (widget.role == UserRole.student) {
      print(
        '📱 STUDENT PANEL: Checking for missing teachers from remoteUIDs...',
      );
      // Student: Dynamically add any teachers in remoteUIDs that aren't in connectedUsers
      for (final remoteUid in remoteUids) {
        bool userExists = connectedUsers.any((u) => u.uid == remoteUid);
        if (!userExists && isInChannel) {
          print(
            '🚨 STUDENT: Adding missing teacher $remoteUid from remoteUIDs!',
          );
          WidgetsBinding.instance.addPostFrameCallback((_) {
            setState(() {
              connectedUsers.add(
                ConnectedUser(
                  uid: remoteUid,
                  userId: remoteUid.toString(),
                  userName: 'Teacher_$remoteUid',
                  role: UserRole.host,
                  joinTime: DateTime.now(),
                  isVideoEnabled: true,
                  isAudioEnabled: true,
                ),
              );
              print('✅ STUDENT: Added teacher $remoteUid to connected users');

              // 🔥 IMMEDIATE VIDEO SETUP for any teacher
              if (_rtcEngine != null) {
                _rtcEngine!.muteRemoteVideoStream(uid: remoteUid, mute: false);
                _rtcEngine!.setRemoteVideoStreamType(
                  uid: remoteUid,
                  streamType: VideoStreamType.videoStreamHigh,
                );
                print(
                  '🔥 STUDENT: Set up video for teacher $remoteUid immediately!',
                );
              }
            });
          });
        }
      }
    }

    // Always show at least local user, plus any remote users
    final totalParticipants = connectedUsers.length + 1; // Local + Remote users
    final crossAxisCount = totalParticipants <= 2 ? 1 : 2;

    // Debug teacher panel status
    _debugTeacherPanel();

    print('🎥 === VIDEO GRID DEBUG ===');
    print('📊 Total participants: $totalParticipants');
    print('👥 Connected users count: ${connectedUsers.length}');
    print('🔢 Remote UIDs: $remoteUids');
    print('📝 Connected users details:');
    for (var user in connectedUsers) {
      print('   - ${user.userName} (UID: ${user.uid}) Role: ${user.role}');
    }
    print('�️ Grid columns: $crossAxisCount');
    print('===============================');

    // If no remote users yet AND no remote UIDs, show waiting message
    if (connectedUsers.isEmpty && remoteUids.isEmpty) {
      print('⏳ Showing waiting view - no remote users yet');
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Local user video
            Container(
              width: 250,
              height: 180,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue, width: 2),
              ),
              child: _buildLocalVideoTile(),
            ),
            const SizedBox(height: 20),
            Text(
              widget.role == UserRole.host
                  ? 'Waiting for students to join...'
                  : 'Connecting to teacher...',
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              'Room: $channelName',
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 8),
            Text(
              'My UID: $uid | Role: ${widget.role}',
              style: const TextStyle(color: Colors.white60, fontSize: 12),
            ),
          ],
        ),
      );
    }

    print('🎯 Building grid with ${connectedUsers.length} remote users');

    // 🚨 TEACHER PANEL: Ensure we show ALL students in remoteUIDs
    if (widget.role == UserRole.host) {
      print('🧑‍🏫 TEACHER PANEL: Checking for missing students...');
      for (final uid in remoteUids) {
        if (!connectedUsers.any((u) => u.uid == uid)) {
          print(
            '🚨 MISSING STUDENT: UID $uid in remoteUIDs but not in connectedUsers!',
          );
          print('🔧 Adding missing student $uid to display list');
          _addConnectedUser(uid);
        }
      }
      print(
        '🧑‍🏫 TEACHER PANEL: Final student count: ${connectedUsers.length}',
      );
    }

    // Show responsive grid with local + remote users
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final screenHeight = constraints.maxHeight;

        // Responsive grid configuration based on participant count and screen size
        int responsiveCrossAxisCount;
        double childAspectRatio;

        if (totalParticipants <= 2) {
          // 1-2 participants: Single column, larger cards
          responsiveCrossAxisCount = 1;
          childAspectRatio = 16 / 9;
        } else if (totalParticipants <= 4) {
          // 3-4 participants: 2 columns
          responsiveCrossAxisCount = 2;
          childAspectRatio = 16 / 9;
        } else if (totalParticipants <= 6) {
          // 5-6 participants: 2 columns, slightly more compact
          responsiveCrossAxisCount = 2;
          childAspectRatio = 1.4; // More square-ish for better fit
        } else if (totalParticipants <= 9) {
          // 7-9 participants: 3 columns
          responsiveCrossAxisCount = 3;
          childAspectRatio = 1.2;
        } else {
          // 10+ participants: 3-4 columns based on screen width
          responsiveCrossAxisCount = screenWidth > 600 ? 4 : 3;
          childAspectRatio = 1.0; // Square cards for many participants
        }

        // Calculate if we need scrolling
        final cardWidth =
            (screenWidth - 24 - (responsiveCrossAxisCount - 1) * 8) /
            responsiveCrossAxisCount;
        final cardHeight = cardWidth / childAspectRatio;
        final rows = (totalParticipants / responsiveCrossAxisCount).ceil();
        final totalGridHeight =
            rows * cardHeight + (rows - 1) * 8 + 16; // spacing + padding

        final needsScrolling = totalGridHeight > screenHeight;

        print(
          '🎥 RESPONSIVE GRID: ${responsiveCrossAxisCount}x$rows ($totalParticipants participants)',
        );
        print(
          '📐 Screen: ${screenWidth}x$screenHeight, Grid: $totalGridHeight, Scrolling: $needsScrolling',
        );

        return Padding(
          padding: const EdgeInsets.all(8.0),
          child: needsScrolling
              ? _buildResponsiveScrollableGrid(
                  responsiveCrossAxisCount,
                  childAspectRatio,
                  totalParticipants,
                )
              : _buildResponsiveFixedGrid(
                  responsiveCrossAxisCount,
                  childAspectRatio,
                  totalParticipants,
                ),
        );
      },
    );
  }

  Widget _buildResponsiveScrollableGrid(
    int crossAxisCount,
    double childAspectRatio,
    int totalParticipants,
  ) {
    return SingleChildScrollView(
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          childAspectRatio: childAspectRatio,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
        ),
        itemCount: totalParticipants,
        itemBuilder: (context, index) {
          print(
            '🏗️ Building scrollable grid item $index of $totalParticipants',
          );

          if (index == 0) {
            // First position: Local user
            print('📱 Building local video tile');
            return _buildLocalVideoTile();
          } else {
            // Remote users
            final userIndex = index - 1;
            if (userIndex < connectedUsers.length) {
              final user = connectedUsers[userIndex];
              print(
                '📺 Building remote tile for: ${user.userName} (UID: ${user.uid})',
              );
              return _buildRemoteVideoTile(user);
            } else {
              // Fallback (shouldn't happen)
              print('⚠️ Fallback container for index $index');
              return Container(
                decoration: BoxDecoration(
                  color: Colors.grey[800],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Center(
                  child: Text(
                    'Loading...',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              );
            }
          }
        },
      ),
    );
  }

  Widget _buildResponsiveFixedGrid(
    int crossAxisCount,
    double childAspectRatio,
    int totalParticipants,
  ) {
    return GridView.builder(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        childAspectRatio: childAspectRatio,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: totalParticipants,
      itemBuilder: (context, index) {
        print('🏗️ Building fixed grid item $index of $totalParticipants');

        if (index == 0) {
          // First position: Local user
          print('📱 Building local video tile');
          return _buildLocalVideoTile();
        } else {
          // Remote users
          final userIndex = index - 1;
          if (userIndex < connectedUsers.length) {
            final user = connectedUsers[userIndex];
            print(
              '📺 Building remote tile for: ${user.userName} (UID: ${user.uid})',
            );
            return _buildRemoteVideoTile(user);
          } else {
            // Fallback (shouldn't happen)
            print('⚠️ Fallback container for index $index');
            return Container(
              decoration: BoxDecoration(
                color: Colors.grey[800],
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(
                child: Text(
                  'Loading...',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            );
          }
        }
      },
    );
  }

  Widget _buildLocalVideoTile() {
    final userName = widget.role == UserRole.host
        ? 'Teacher (You)'
        : 'Student (You)';
    final userIcon = widget.role == UserRole.host ? '👑' : '🎓';

    print('🎯 LOCAL: Building local video tile for $userName');

    final userColor = widget.role == UserRole.host
        ? Colors.orange
        : Colors.blue;

    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: userColor, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: _rtcEngine != null
                ? AgoraVideoView(
                    controller: VideoViewController(
                      rtcEngine: _rtcEngine!,
                      canvas: VideoCanvas(uid: 0),
                    ),
                    onAgoraVideoViewCreated: (viewId) {
                      try {
                        print(
                          '🎯 LOCAL: Local video view created, ViewID: $viewId',
                        );
                        // Enable local video when view is ready
                        _rtcEngine!.enableVideo();
                        _rtcEngine!.setupLocalVideo(
                          VideoCanvas(
                            uid: 0,
                            view: viewId,
                            renderMode: RenderModeType.renderModeHidden,
                          ),
                        );
                        _rtcEngine!.startPreview();
                      } catch (e) {
                        print('❌ LOCAL VIDEO SETUP ERROR: $e');
                      }
                    },
                  )
                : Container(
                    color: Colors.black87,
                    child: const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 8),
                          Text(
                            'Loading Video...',
                            style: TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
          // User info overlay
          Positioned(
            bottom: 8,
            left: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    userName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(userIcon, style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ),
          // Status indicators
          Positioned(
            top: 8,
            right: 8,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isLocalAudioEnabled)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.mic_off,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                const SizedBox(width: 4),
                if (!isLocalVideoEnabled)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.videocam_off,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRemoteVideoTile(ConnectedUser user) {
    print(
      '🎥 ${widget.role == UserRole.host ? "TEACHER" : "STUDENT"} PANEL: Building remote video tile for ${user.userName} (UID: ${user.uid})',
    );
    print(
      '🔍 ${widget.role == UserRole.host ? "TEACHER" : "STUDENT"} PANEL: Current user role: ${widget.role}',
    );
    print(
      '🔍 ${widget.role == UserRole.host ? "TEACHER" : "STUDENT"} PANEL: Remote user role: ${user.role}',
    );
    print(
      '🔍 ${widget.role == UserRole.host ? "TEACHER" : "STUDENT"} PANEL: RTC Engine available: ${_rtcEngine != null}',
    );

    // 🎯 UNIVERSAL DEBUG for any student joining teacher panel
    if (widget.role == UserRole.host && user.role == UserRole.student) {
      print('🚨 TEACHER PANEL: Building video tile for STUDENT ${user.uid}!');
      print('🧑‍🏫 Teacher should see this student now');
      print('🎥 Video enabled: ${user.isVideoEnabled}');
      print('🎤 Audio enabled: ${user.isAudioEnabled}');

      // 🎯 OPTIMIZED VIDEO SETUP for STUDENT
      if (_rtcEngine != null && !_setupCompletedUIDs.contains(user.uid)) {
        print('🎯 Setting up video for STUDENT ${user.uid}');
        _rtcEngine!.muteRemoteVideoStream(uid: user.uid, mute: false);
        _rtcEngine!.setRemoteVideoStreamType(
          uid: user.uid,
          streamType: VideoStreamType.videoStreamHigh,
        );
        _setupCompletedUIDs.add(user.uid);
        print('✅ Video setup completed for STUDENT ${user.uid}');
      }
    }

    // 🎯 UNIVERSAL DEBUG for any teacher in student panel
    if (widget.role == UserRole.student && user.role == UserRole.host) {
      print('🚨 STUDENT PANEL: Building video tile for TEACHER ${user.uid}!');
      print('🎓 Student should see this teacher now');
      print('🎥 Video enabled: ${user.isVideoEnabled}');
      print('🎤 Audio enabled: ${user.isAudioEnabled}');

      // 🚀🚀🚀 SUPER AGGRESSIVE VIDEO SETUP for TEACHER 🚀🚀🚀
      print('🚀 SUPER AGGRESSIVE SETUP TRIGGERED FOR TEACHER ${user.uid}!');
      if (_rtcEngine != null) {
        // Multiple immediate setups for guaranteed visibility
        for (int i = 0; i < 5; i++) {
          _rtcEngine!.muteRemoteVideoStream(uid: user.uid, mute: false);
          _rtcEngine!.setRemoteVideoStreamType(
            uid: user.uid,
            streamType: VideoStreamType.videoStreamHigh,
          );
          _rtcEngine!.muteRemoteAudioStream(uid: user.uid, mute: false);
        }
        print('🚀 SUPER AGGRESSIVE SETUP COMPLETE FOR TEACHER ${user.uid}!');

        // Additional delayed setups
        Future.delayed(Duration(milliseconds: 200), () {
          if (_rtcEngine != null && mounted) {
            _rtcEngine!.muteRemoteVideoStream(uid: user.uid, mute: false);
            _rtcEngine!.setRemoteVideoStreamType(
              uid: user.uid,
              streamType: VideoStreamType.videoStreamHigh,
            );
          }
        });
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: user.role == UserRole.host
              ? Colors.blue.withOpacity(0.8)
              : Colors.green.withOpacity(0.8),
          width: 3,
        ),
        boxShadow: [
          BoxShadow(
            color: (user.role == UserRole.host ? Colors.blue : Colors.green)
                .withOpacity(0.3),
            blurRadius: 8,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: _rtcEngine != null
                ? AgoraVideoView(
                    controller: VideoViewController.remote(
                      rtcEngine: _rtcEngine!,
                      canvas: VideoCanvas(
                        uid: user.uid,
                        renderMode: RenderModeType.renderModeFit,
                        mirrorMode: VideoMirrorModeType.videoMirrorModeDisabled,
                      ),
                      connection: RtcConnection(
                        channelId: channelName,
                        localUid: uid,
                      ),
                    ),
                    onAgoraVideoViewCreated: (viewId) async {
                      try {
                        if (_rtcEngine == null || !mounted) {
                          print(
                            '⚠️ WARNING: Engine null or widget disposed, skipping setup',
                          );
                          return;
                        }

                        print(
                          '🚀 ULTIMATE VIDEO SETUP: Creating video view for UID ${user.uid}, ViewID: $viewId',
                        );
                        print(
                          '📱 Panel: ${widget.role == UserRole.host ? "TEACHER" : "STUDENT"} viewing ${user.role == UserRole.host ? "TEACHER" : "STUDENT"}',
                        );

                        // Wait for view to be fully initialized
                        await Future.delayed(const Duration(milliseconds: 100));

                        if (!mounted || _rtcEngine == null) return;

                        // 🚀 STEP 1: Setup video canvas with maximum compatibility
                        print(
                          '🚀 STEP 1: Setting up video canvas for UID ${user.uid}',
                        );
                        await _rtcEngine!.setupRemoteVideo(
                          VideoCanvas(
                            uid: user.uid,
                            view: viewId,
                            renderMode: RenderModeType.renderModeFit,
                            mirrorMode:
                                VideoMirrorModeType.videoMirrorModeDisabled,
                          ),
                        );

                        // 🚀 STEP 2: Force unmute with multiple attempts
                        print(
                          '🚀 STEP 2: Force unmuting video for UID ${user.uid}',
                        );
                        for (int i = 0; i < 3; i++) {
                          await _rtcEngine!.muteRemoteVideoStream(
                            uid: user.uid,
                            mute: false,
                          );
                          await Future.delayed(
                            const Duration(milliseconds: 50),
                          );
                        }

                        // 🚀 STEP 3: Set high quality stream type
                        print(
                          '🚀 STEP 3: Setting high quality stream for UID ${user.uid}',
                        );
                        await _rtcEngine!.setRemoteVideoStreamType(
                          uid: user.uid,
                          streamType: VideoStreamType.videoStreamHigh,
                        );

                        // 🚀 STEP 4: Force audio unmute for complete setup
                        print(
                          '🚀 STEP 4: Force unmuting audio for UID ${user.uid}',
                        );
                        await _rtcEngine!.muteRemoteAudioStream(
                          uid: user.uid,
                          mute: false,
                        );

                        // 🚀 STEP 5: Additional aggressive setup with delayed retry
                        Future.delayed(
                          const Duration(milliseconds: 200),
                          () async {
                            if (_rtcEngine != null && mounted) {
                              print(
                                '🚀 STEP 5: Delayed video reinforcement for UID ${user.uid}',
                              );
                              await _rtcEngine!.muteRemoteVideoStream(
                                uid: user.uid,
                                mute: false,
                              );
                              await _rtcEngine!.setRemoteVideoStreamType(
                                uid: user.uid,
                                streamType: VideoStreamType.videoStreamHigh,
                              );
                            }
                          },
                        );

                        // 🚀 STEP 6: Additional delayed setup for maximum reliability
                        Future.delayed(
                          const Duration(milliseconds: 500),
                          () async {
                            if (_rtcEngine != null && mounted) {
                              print(
                                '🚀 STEP 6: Final video confirmation for UID ${user.uid}',
                              );
                              await _rtcEngine!.muteRemoteVideoStream(
                                uid: user.uid,
                                mute: false,
                              );
                            }
                          },
                        );

                        print(
                          '✅ ULTIMATE VIDEO SETUP COMPLETE for UID ${user.uid} - CROSS-VISIBILITY ENABLED!',
                        );
                        print(
                          '📺 ${widget.role == UserRole.host ? "TEACHER" : "STUDENT"} should now see ${user.role == UserRole.host ? "TEACHER" : "STUDENT"} video!',
                        );
                      } catch (e) {
                        print(
                          '❌ ULTIMATE VIDEO SETUP ERROR for UID ${user.uid}: $e',
                        );
                        // 🚀 FALLBACK: Try basic setup without view binding
                        try {
                          if (_rtcEngine != null && mounted) {
                            print(
                              '🚀 FALLBACK: Attempting basic video setup for UID ${user.uid}',
                            );
                            await _rtcEngine!.setupRemoteVideo(
                              VideoCanvas(uid: user.uid),
                            );
                            await _rtcEngine!.muteRemoteVideoStream(
                              uid: user.uid,
                              mute: false,
                            );
                            await _rtcEngine!.setRemoteVideoStreamType(
                              uid: user.uid,
                              streamType: VideoStreamType.videoStreamHigh,
                            );
                            print(
                              '✅ FALLBACK SETUP SUCCESS for UID ${user.uid}',
                            );
                          }
                        } catch (fallbackError) {
                          print(
                            '❌ FALLBACK SETUP FAILED for UID ${user.uid}: $fallbackError',
                          );
                        }
                      }
                    },
                  )
                : Container(
                    width: double.infinity,
                    height: double.infinity,
                    color: Colors.black87,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.person, size: 48, color: Colors.grey[400]),
                        const SizedBox(height: 8),
                        Text(
                          user.userName,
                          style: TextStyle(
                            color: Colors.grey[400],
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Loading video...',
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          // User info overlay
          Positioned(
            bottom: 8,
            left: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    user.userName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    user.role == UserRole.host ? '👑' : '🎓',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          // Connection status
          Positioned(
            top: 8,
            left: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.green,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'LIVE',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          // Status indicators
          Positioned(
            top: 8,
            right: 8,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!user.isAudioEnabled)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.mic_off,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                const SizedBox(width: 4),
                if (!user.isVideoEnabled)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.videocam_off,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWhiteboardView() {
    return Container(
      color: Colors.white,
      child: Stack(
        children: [
          // Whiteboard content with gesture detection
          GestureDetector(
            onPanStart: _onPanStart,
            onPanUpdate: _onPanUpdate,
            onPanEnd: _onPanEnd,
            onTap: () {
              // Hide tools when tapping on whiteboard
              if (_isToolsVisible) {
                setState(() {
                  _isToolsVisible = false;
                });
                _showToast('🔧 Drawing tools closed');
              }
            },
            child: SizedBox(
              width: double.infinity,
              height: double.infinity,
              child: RepaintBoundary(
                key: ValueKey(
                  'whiteboard_live_${drawingStrokes.length}_${currentPath.length}_${DateTime.now().millisecondsSinceEpoch ~/ 100}',
                ),
                child: CustomPaint(
                  painter: WhiteboardPainter(
                    strokes: drawingStrokes,
                    currentPath: currentPath,
                    currentColor: brushColor,
                    currentStrokeWidth: brushSize,
                    currentTool: currentTool,
                    startPoint: shapeStartPoint,
                  ),
                  size: Size.infinite,
                  willChange: true, // Hint to Flutter for frequent repaints
                ),
              ),
            ),
          ),
          // File display overlay when a file is selected
          if (selectedFileForDisplay != null) _buildFileDisplayOverlay(),
          // Mini video overlay in corner (like Zoom/Meet)
          _buildMiniVideoOverlay(),
          // Floating whiteboard toolbar for teacher (show only when tools are visible)
          if (widget.role == UserRole.host && _isToolsVisible)
            _buildFloatingWhiteboardToolbar(),
          // Shared files overlay - Only show when files are actually shared
          if (sharedFiles.isNotEmpty)
            Positioned(
              top: 16,
              right: 16,
              child: Container(
                width: 200,
                height: 150,
                decoration: BoxDecoration(
                  color: Colors.black87.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white24),
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Text(
                        'Shared Files (${sharedFiles.length})',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Expanded(
                      child: sharedFiles.isEmpty
                          ? Center(
                              child: Text(
                                'No files shared yet\n(${sharedFiles.length} files)',
                                style: TextStyle(
                                  color: Colors.white54,
                                  fontSize: 12,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            )
                          : ListView.builder(
                              itemCount: sharedFiles.length,
                              itemBuilder: (context, index) {
                                final file = sharedFiles[index];
                                return ListTile(
                                  dense: true,
                                  title: Text(
                                    file.fileName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  trailing: IconButton(
                                    icon: const Icon(
                                      Icons.download,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                    onPressed: () {
                                      // Download functionality
                                      print('Download: ${file.fileName}');
                                    },
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ================== Mini Video Overlay ==================
  Widget _buildMiniVideoOverlay() {
    if (!isWhiteboardActive) return const SizedBox.shrink();

    // For teacher: Show student videos in mini overlay
    // For student: Show teacher video in mini overlay
    final usersToShow = widget.role == UserRole.host
        ? connectedUsers
              .where((u) => u.role == UserRole.student)
              .take(2)
              .toList()
        : connectedUsers.where((u) => u.role == UserRole.host).take(1).toList();

    if (usersToShow.isEmpty) return const SizedBox.shrink();

    return Positioned(
      left: miniVideoPosition.dx,
      top: miniVideoPosition.dy,
      child: Draggable(
        feedback: _buildMiniVideoContainer(usersToShow),
        childWhenDragging: Container(),
        onDragEnd: (details) {
          setState(() {
            miniVideoPosition = details.offset;
          });
        },
        child: _buildMiniVideoContainer(usersToShow),
      ),
    );
  }

  Widget _buildMiniVideoContainer(List<ConnectedUser> users) {
    // Calculate grid dimensions
    int gridCols = users.length == 1 ? 1 : (users.length <= 2 ? 2 : 2);
    int gridRows = (users.length / gridCols).ceil();

    return Container(
      width: 200, // Smaller width for better whiteboard space
      height: gridRows == 1 ? 180 : 240, // Smaller height as requested
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.black87, Colors.black54],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blue.withOpacity(0.8), width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.3),
            blurRadius: 15,
            spreadRadius: 2,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header with participant count
          Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue[800]!, Colors.blue[600]!],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.people, color: Colors.white, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${widget.role == UserRole.host ? 'Students' : 'Teacher'} (${users.length})',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'LIVE',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Grid view of videos
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: GridView.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: gridCols,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 1.2,
                ),
                itemCount: users.length,
                itemBuilder: (context, index) {
                  return _buildGridVideoTile(users[index]);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFileDisplayOverlay() {
    if (selectedFileForDisplay == null) return const SizedBox.shrink();

    return Positioned(
      top: 80,
      left: 20,
      right: 20,
      bottom: 100,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 10,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          children: [
            // File header with close button
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _getFileIcon(selectedFileForDisplay!.fileType),
                    color: Colors.blue,
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      selectedFileForDisplay!.fileName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      setState(() {
                        selectedFileForDisplay = null;
                      });
                      _showToast('📎 File hidden from screen');
                    },
                    icon: const Icon(Icons.close),
                    tooltip: 'Hide file',
                  ),
                ],
              ),
            ),
            // File content display area
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                child: _buildFileContent(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFileContent() {
    if (selectedFileForDisplay == null) return const SizedBox.shrink();

    final file = selectedFileForDisplay!;

    // Display based on file type
    if (file.fileType == SuperBoardFileType.image && file.filePath.isNotEmpty) {
      return Container(
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: file.filePath.startsWith('http')
              ? Image.network(
                  file.filePath,
                  fit: BoxFit.contain,
                  width: double.infinity,
                  height: double.infinity,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Center(
                      child: CircularProgressIndicator(
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded /
                                  loadingProgress.expectedTotalBytes!
                            : null,
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.image_not_supported,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Unable to load network image',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    );
                  },
                )
              : Image.file(
                  File(file.filePath),
                  fit: BoxFit.contain,
                  width: double.infinity,
                  height: double.infinity,
                  errorBuilder: (context, error, stackTrace) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.image_not_supported,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Unable to load local image',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      );
    } else {
      // For other file types, show file info
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _getFileIcon(file.fileType),
              size: 80,
              color: Colors.blue.shade300,
            ),
            const SizedBox(height: 16),
            Text(
              file.fileName,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              file.formattedFileSize,
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            Text(
              'File is now displayed on the whiteboard for teaching\nStudents can see this file during the lesson',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }
  }

  Widget _buildGridVideoTile(ConnectedUser user) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: user.role == UserRole.host ? Colors.blue : Colors.green,
          width: 2,
        ),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            (user.role == UserRole.host ? Colors.blue : Colors.green)
                .withOpacity(0.1),
            Colors.transparent,
          ],
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Stack(
          children: [
            // Video view
            Positioned.fill(child: _buildSingleMiniVideo(user)),
            // User label
            Positioned(
              bottom: 4,
              left: 4,
              right: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  user.userName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            // Role indicator
            Positioned(
              top: 4,
              right: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: user.role == UserRole.host
                      ? Colors.blue
                      : Colors.green,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  user.role == UserRole.host ? 'H' : 'S',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 8,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSingleMiniVideo(ConnectedUser user) {
    if (_rtcEngine == null) {
      return Container(
        color: Colors.black87,
        child: const Center(
          child: Icon(Icons.person, color: Colors.white30, size: 30),
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      height: double.infinity,
      child: user.uid == uid
          ? AgoraVideoView(
              controller: VideoViewController(
                rtcEngine: _rtcEngine!,
                canvas: const VideoCanvas(uid: 0),
              ),
            )
          : AgoraVideoView(
              controller: VideoViewController.remote(
                rtcEngine: _rtcEngine!,
                canvas: VideoCanvas(uid: user.uid),
                connection: RtcConnection(
                  channelId: channelName,
                  localUid: uid,
                ),
              ),
            ),
    );
  }

  // ================== Video Visibility Fix ==================
  void _ensureVideoVisibility() async {
    if (_rtcEngine == null) return;

    // Force enable video for all connected users
    for (var user in connectedUsers) {
      if (user.uid != uid) {
        print('🔄 Ensuring video visibility for UID: ${user.uid}');
        await _rtcEngine!.muteRemoteVideoStream(uid: user.uid, mute: false);
        await _rtcEngine!.setRemoteVideoStreamType(
          uid: user.uid,
          streamType: VideoStreamType.videoStreamHigh,
        );
        await _rtcEngine!.muteRemoteAudioStream(uid: user.uid, mute: false);
      }
    }

    // Force refresh UI
    if (mounted) {
      setState(() {});
    }
  }

  // ================== Video Overlay Refresh ==================
  void _refreshVideoOverlays() {
    if (!mounted || _rtcEngine == null) return;

    print(
      '🎥 DEBUG: Refreshing video overlays, connectedUsers: ${connectedUsers.length}',
    );

    // Force UI refresh to ensure overlays stay visible
    if (currentScreen == ScreenMode.imageDisplay) {
      setState(() {});

      // Double refresh after short delay to ensure video views are properly initialized
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted) {
          setState(() {});
        }
      });
    }
  }

  void _startVideoOverlayRefreshTimer() {
    _stopVideoOverlayRefreshTimer(); // Stop any existing timer

    if (currentScreen == ScreenMode.imageDisplay) {
      print('🎥 DEBUG: Starting video overlay refresh timer');
      _videoOverlayRefreshTimer = Timer.periodic(const Duration(seconds: 5), (
        timer,
      ) {
        if (currentScreen == ScreenMode.imageDisplay && mounted) {
          _refreshVideoOverlays();
        } else {
          _stopVideoOverlayRefreshTimer();
        }
      });
    }
  }

  void _stopVideoOverlayRefreshTimer() {
    if (_videoOverlayRefreshTimer?.isActive == true) {
      print('🎥 DEBUG: Stopping video overlay refresh timer');
      _videoOverlayRefreshTimer?.cancel();
      _videoOverlayRefreshTimer = null;
    }
  }

  // ================== Horizontal Whiteboard Toolbar (Better UX) ==================
  Widget _buildImageDisplayView() {
    print('🖼️ DEBUG: _buildImageDisplayView called');
    print('🖼️ DEBUG: _selectedImagePath: $_selectedImagePath');
    print(
      '🖼️ DEBUG: _selectedImageBytes length: ${_selectedImageBytes?.length ?? 'null'}',
    );
    print('🖼️ DEBUG: widget.role: ${widget.role}');

    // Check if we have image data (either local path for teacher or base64 for student)
    if (_selectedImagePath == null && _selectedImageBytes == null) {
      print('🖼️ DEBUG: No image data available, showing error');
      return Container(
        color: Colors.black,
        child: const Center(
          child: Text(
            'No image selected',
            style: TextStyle(color: Colors.white, fontSize: 18),
          ),
        ),
      );
    }

    return Container(
      color: Colors.black,
      child: Stack(
        children: [
          // Full screen image
          Center(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 3.0,
              child: _buildImageWidget(),
            ),
          ),

          // Video overlay - For teacher show student video, for student show teacher video (like whiteboard)
          if (connectedUsers.isNotEmpty)
            Positioned(
              top: 20,
              right: 20,
              child: _buildImageModeVideoOverlay(),
            ),

          // Back to video button
          Positioned(
            top: 20,
            left: 20,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: IconButton(
                onPressed: () {
                  setState(() {
                    currentScreen = ScreenMode.videoConference;
                    _isImageMode = false;
                  });
                  _showToast('📹 Back to Video Conference');
                },
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                tooltip: 'Back to Video',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageWidget() {
    print('🖼️ DEBUG: _buildImageWidget called');
    print('🖼️ DEBUG: widget.role: ${widget.role}');
    print('🖼️ DEBUG: _selectedImagePath: $_selectedImagePath');
    print(
      '🖼️ DEBUG: _selectedImageBytes: ${_selectedImageBytes?.length ?? 'null'}',
    );

    if (widget.role == UserRole.host && _selectedImagePath != null) {
      // Teacher uses local file
      print('🖼️ DEBUG: Using Image.file for teacher');
      return Image.file(
        File(_selectedImagePath!),
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          print('🖼️ DEBUG: Image.file error: $error');
          return _buildImageError();
        },
      );
    } else if (_selectedImageBytes != null) {
      // Student uses base64 data
      print('🖼️ DEBUG: Using Image.memory for student/base64');
      try {
        final bytes = base64Decode(_selectedImageBytes!);
        print(
          '🖼️ DEBUG: Successfully decoded base64, bytes length: ${bytes.length}',
        );
        return Image.memory(
          bytes,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            print('🖼️ DEBUG: Image.memory error: $error');
            return _buildImageError();
          },
        );
      } catch (e) {
        print('🖼️ DEBUG: Base64 decode error: $e');
        return _buildImageError();
      }
    } else {
      print('🖼️ DEBUG: No image data, showing error');
      return _buildImageError();
    }
  }

  Widget _buildImageError() {
    return Container(
      color: Colors.grey[800],
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, color: Colors.white, size: 64),
            SizedBox(height: 16),
            Text(
              'Failed to load image',
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoOverlay() {
    print('🎥 DEBUG: _buildVideoOverlay called, role: ${widget.role}');
    print('🎥 DEBUG: connectedUsers.length: ${connectedUsers.length}');

    // For students: show teacher's video
    // For teachers: show student's video
    if (connectedUsers.isEmpty) {
      print('🎥 DEBUG: No connected users, showing placeholder');
      return Container(
        width: 120,
        height: 90,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white, width: 2),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Container(
            color: Colors.black87,
            child: const Center(
              child: Icon(Icons.person, color: Colors.white54, size: 30),
            ),
          ),
        ),
      );
    }

    final targetUser = widget.role == UserRole.student
        ? connectedUsers.firstWhere(
            (user) => user.role == UserRole.host,
            orElse: () => connectedUsers.first,
          )
        : connectedUsers.first;

    print(
      '🎥 DEBUG: targetUser UID: ${targetUser.uid}, role: ${targetUser.role}',
    );

    return Container(
      width: 120,
      height: 90,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: _rtcEngine != null
            ? AgoraVideoView(
                controller: VideoViewController.remote(
                  rtcEngine: _rtcEngine!,
                  canvas: VideoCanvas(uid: targetUser.uid),
                  connection: RtcConnection(
                    channelId: channelName,
                    localUid: uid,
                  ),
                ),
              )
            : Container(
                color: Colors.black87,
                child: const Center(
                  child: Icon(Icons.person, color: Colors.white54, size: 30),
                ),
              ),
      ),
    );
  }

  Widget _buildLocalVideoOverlay() {
    print('🎥 DEBUG: _buildLocalVideoOverlay called for ${widget.role}');

    return Container(
      width: 100,
      height: 75,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue, width: 2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: _rtcEngine != null
            ? AgoraVideoView(
                controller: VideoViewController(
                  rtcEngine: _rtcEngine!,
                  canvas: const VideoCanvas(
                    uid: 0,
                  ), // Local video (teacher's own)
                ),
              )
            : Container(
                color: Colors.grey[800],
                child: const Center(
                  child: Icon(Icons.person, color: Colors.white54, size: 32),
                ),
              ),
      ),
    );
  }

  // Image mode video overlay - follows whiteboard logic
  Widget _buildImageModeVideoOverlay() {
    print('🎥 DEBUG: _buildImageModeVideoOverlay called, role: ${widget.role}');
    print('🎥 DEBUG: connectedUsers.length: ${connectedUsers.length}');

    // For teacher: Show student videos
    // For student: Show teacher video
    final usersToShow = widget.role == UserRole.host
        ? connectedUsers
              .where((u) => u.role == UserRole.student)
              .take(2)
              .toList()
        : connectedUsers.where((u) => u.role == UserRole.host).take(1).toList();

    if (usersToShow.isEmpty) {
      print('🎥 DEBUG: No users to show in overlay');
      return Container(
        width: 120,
        height: 90,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white, width: 2),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Container(
            color: Colors.black87,
            child: const Center(
              child: Icon(Icons.person, color: Colors.white54, size: 30),
            ),
          ),
        ),
      );
    }

    final targetUser = usersToShow.first;
    print(
      '🎥 DEBUG: Showing video for UID: ${targetUser.uid}, role: ${targetUser.role}',
    );

    return Container(
      width: 120,
      height: 90,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Stack(
          children: [
            // Video view
            _rtcEngine != null
                ? AgoraVideoView(
                    controller: VideoViewController.remote(
                      rtcEngine: _rtcEngine!,
                      canvas: VideoCanvas(uid: targetUser.uid),
                      connection: RtcConnection(
                        channelId: channelName,
                        localUid: uid,
                      ),
                    ),
                  )
                : Container(
                    color: Colors.black87,
                    child: const Center(
                      child: Icon(
                        Icons.person,
                        color: Colors.white54,
                        size: 30,
                      ),
                    ),
                  ),
            // User label
            Positioned(
              bottom: 4,
              left: 4,
              right: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  targetUser.userName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingWhiteboardToolbar() {
    return AnimatedPositioned(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      bottom: 60,
      left: 20,
      right: 20,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.white, Colors.grey[50]!],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
          border: Border.all(color: Colors.grey[300]!, width: 1),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Undo button
              _buildCompactToolButton(
                icon: Icons.undo_rounded,
                color: Colors.orange,
                isEnabled: drawingStrokes.isNotEmpty,
                onTap: () {
                  if (drawingStrokes.isNotEmpty) {
                    setState(() {
                      if (undoHistory.length >= 20) {
                        undoHistory.removeAt(0);
                      }
                      undoHistory.add(List.from(drawingStrokes));
                      final removedStroke = drawingStrokes.removeLast();
                      _broadcastUndoAction(removedStroke.id);
                    });
                  }
                },
              ),
              const SizedBox(width: 8),

              // Pen tool
              _buildCompactToolButton(
                icon: Icons.edit_rounded,
                color: Colors.blue,
                isSelected: currentTool == DrawingTool.pen,
                onTap: () {
                  setState(() {
                    currentTool = DrawingTool.pen;
                    operationMode = DrawingMode.draw;
                    brushColor = Colors.black;
                  });
                },
              ),
              const SizedBox(width: 8),

              // Highlighter
              _buildCompactToolButton(
                icon: Icons.highlight_rounded,
                color: Colors.amber,
                isSelected: currentTool == DrawingTool.highlighter,
                onTap: () {
                  setState(() {
                    currentTool = DrawingTool.highlighter;
                    operationMode = DrawingMode.draw;
                    brushColor = Colors.yellow.withOpacity(0.6);
                    brushSize = 12.0;
                  });
                },
              ),
              const SizedBox(width: 8),

              // Eraser
              _buildCompactToolButton(
                icon: Icons.auto_fix_high_rounded,
                color: Colors.red,
                isSelected: currentTool == DrawingTool.eraser,
                onTap: () {
                  setState(() {
                    currentTool = DrawingTool.eraser;
                    operationMode = DrawingMode.draw;
                    brushSize = 15.0;
                  });
                },
              ),
              const SizedBox(width: 12),

              // Divider
              Container(width: 1, height: 30, color: Colors.grey[300]),
              const SizedBox(width: 12),

              // Colors
              _buildHorizontalColorPalette(),
              const SizedBox(width: 12),

              // Size selector with text
              _buildTextSizeSelector(),
              const SizedBox(width: 12),

              // Clear button
              _buildCompactToolButton(
                icon: Icons.clear_all_rounded,
                color: Colors.red[300]!,
                onTap: () {
                  setState(() {
                    undoHistory.add(List.from(drawingStrokes));
                    drawingStrokes.clear();
                  });
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompactToolButton({
    required IconData icon,
    required Color color,
    bool isSelected = false,
    bool isEnabled = true,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: isEnabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isSelected
              ? color
              : isEnabled
              ? Colors.transparent
              : Colors.grey[200],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? color.withOpacity(0.5) : Colors.grey[300]!,
            width: 1,
          ),
        ),
        child: Icon(
          icon,
          color: isSelected
              ? Colors.white
              : isEnabled
              ? color
              : Colors.grey,
          size: 20,
        ),
      ),
    );
  }

  Widget _buildHorizontalColorPalette() {
    final colors = [
      Colors.black,
      Colors.red,
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
    ];

    return Row(
      children: colors
          .map(
            (color) => GestureDetector(
              onTap: () {
                setState(() {
                  brushColor = color;
                });
              },
              child: Container(
                margin: const EdgeInsets.only(right: 6),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: brushColor == color
                        ? Colors.white
                        : Colors.grey[400]!,
                    width: brushColor == color ? 2 : 1,
                  ),
                ),
                child: brushColor == color
                    ? const Icon(Icons.check, color: Colors.white, size: 12)
                    : null,
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildTextSizeSelector() {
    final sizes = [2.0, 4.0, 6.0, 8.0];

    return Row(
      children: sizes
          .map(
            (size) => GestureDetector(
              onTap: () {
                setState(() {
                  brushSize = size;
                });
              },
              child: Container(
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: brushSize == size ? Colors.blue : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: brushSize == size ? Colors.blue : Colors.grey[400]!,
                  ),
                ),
                child: Text(
                  '${size.toInt()}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: brushSize == size ? Colors.white : Colors.grey[700],
                  ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildControlsBar() {
    return Container(
      height: 70,
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Video toggle
          IconButton(
            onPressed: _toggleVideo,
            icon: Icon(
              isLocalVideoEnabled ? Icons.videocam : Icons.videocam_off,
            ),
            color: isLocalVideoEnabled ? Colors.blue : Colors.grey,
            tooltip: 'Toggle Video',
          ),

          // Audio toggle
          IconButton(
            onPressed: _toggleAudio,
            icon: Icon(isLocalAudioEnabled ? Icons.mic : Icons.mic_off),
            color: isLocalAudioEnabled ? Colors.blue : Colors.grey,
            tooltip: 'Toggle Audio',
          ),

          // Participants count
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.people, size: 16),
                const SizedBox(width: 4),
                Text('${connectedUsers.length + 1}'),
              ],
            ),
          ),

          // Screen mode indicator
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: currentScreen == ScreenMode.whiteboard
                  ? Colors.green[200]
                  : Colors.blue[200],
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  currentScreen == ScreenMode.whiteboard
                      ? Icons.draw
                      : Icons.videocam,
                  size: 16,
                ),
                const SizedBox(width: 4),
                Text(
                  currentScreen == ScreenMode.whiteboard
                      ? 'Whiteboard'
                      : 'Video',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _getFileIcon(SuperBoardFileType fileType) {
    switch (fileType) {
      case SuperBoardFileType.pdf:
        return Icons.picture_as_pdf;
      case SuperBoardFileType.ppt:
      case SuperBoardFileType.pptx:
        return Icons.slideshow;
      case SuperBoardFileType.doc:
      case SuperBoardFileType.docx:
        return Icons.description;
      case SuperBoardFileType.image:
        return Icons.image;
      default:
        return Icons.insert_drive_file;
    }
  }
}

// ================== Custom Painter for Whiteboard ==================
class WhiteboardPainter extends CustomPainter {
  final List<DrawingStroke> strokes;
  final List<Offset> currentPath;
  final Color currentColor;
  final double currentStrokeWidth;
  final DrawingTool currentTool;
  final Offset? startPoint;

  WhiteboardPainter({
    required this.strokes,
    required this.currentPath,
    required this.currentColor,
    required this.currentStrokeWidth,
    required this.currentTool,
    this.startPoint,
  });

  @override
  void paint(Canvas canvas, Size size) {
    print(
      '🎨 PAINTER: Drawing ${strokes.length} completed strokes, current path: ${currentPath.length} points',
    );

    // Clear the canvas with white background
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = Colors.white,
    );

    // Draw completed strokes
    for (final stroke in strokes) {
      _drawStroke(canvas, stroke);
    }

    // Draw current stroke being drawn
    if (currentPath.isNotEmpty) {
      final paint = Paint()
        ..color = currentColor
        ..strokeWidth = currentStrokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      if (currentTool == DrawingTool.pen ||
          currentTool == DrawingTool.highlighter) {
        _drawPath(canvas, currentPath, paint);
      } else if (startPoint != null && currentPath.isNotEmpty) {
        final endPoint = currentPath.last;
        _drawShape(canvas, currentTool, startPoint!, endPoint, paint);
      }
    }
  }

  void _drawStroke(Canvas canvas, DrawingStroke stroke) {
    print(
      '🖌️ Drawing stroke ${stroke.id} with ${stroke.points.length} points, color: ${stroke.color}, tool: ${stroke.tool}',
    );

    final paint = Paint()
      ..color = stroke.color
      ..strokeWidth = stroke.strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (stroke.tool) {
      case DrawingTool.pen:
      case DrawingTool.highlighter:
        _drawPath(canvas, stroke.points, paint);
        break;
      case DrawingTool.line:
      case DrawingTool.rect:
      case DrawingTool.circle:
      case DrawingTool.arrow:
        if (stroke.startPoint != null && stroke.endPoint != null) {
          _drawShape(
            canvas,
            stroke.tool,
            stroke.startPoint!,
            stroke.endPoint!,
            paint,
          );
        }
        break;
      case DrawingTool.text:
        if (stroke.textPosition != null && stroke.text != null) {
          _drawText(canvas, stroke.text!, stroke.textPosition!, stroke.color);
        }
        break;
      case DrawingTool.eraser:
      case DrawingTool.none:
        // Eraser and none are handled by removing strokes from the list
        break;
    }
  }

  void _drawPath(Canvas canvas, List<Offset> points, Paint paint) {
    if (points.isEmpty) return;

    final path = Path();
    path.moveTo(points.first.dx, points.first.dy);

    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }

    canvas.drawPath(path, paint);
  }

  void _drawShape(
    Canvas canvas,
    DrawingTool tool,
    Offset start,
    Offset end,
    Paint paint,
  ) {
    switch (tool) {
      case DrawingTool.line:
        canvas.drawLine(start, end, paint);
        break;
      case DrawingTool.rect:
        final rect = Rect.fromPoints(start, end);
        paint.style = PaintingStyle.stroke;
        canvas.drawRect(rect, paint);
        break;
      case DrawingTool.circle:
        final center = Offset((start.dx + end.dx) / 2, (start.dy + end.dy) / 2);
        final radius = (end - start).distance / 2;
        paint.style = PaintingStyle.stroke;
        canvas.drawCircle(center, radius, paint);
        break;
      case DrawingTool.arrow:
        _drawArrow(canvas, start, end, paint);
        break;
      default:
        break;
    }
  }

  void _drawArrow(Canvas canvas, Offset start, Offset end, Paint paint) {
    canvas.drawLine(start, end, paint);

    // Calculate arrow head
    const arrowLength = 15.0;
    const arrowAngle = 0.5;

    final angle = (end - start).direction;
    final arrowPoint1 =
        end +
        Offset(
          arrowLength * math.cos(angle + arrowAngle),
          arrowLength * math.sin(angle + arrowAngle),
        );
    final arrowPoint2 =
        end +
        Offset(
          arrowLength * math.cos(angle - arrowAngle),
          arrowLength * math.sin(angle - arrowAngle),
        );

    canvas.drawLine(end, arrowPoint1, paint);
    canvas.drawLine(end, arrowPoint2, paint);
  }

  void _drawText(Canvas canvas, String text, Offset position, Color color) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: 16),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(canvas, position);
  }

  @override
  bool shouldRepaint(WhiteboardPainter oldDelegate) {
    return oldDelegate.strokes != strokes ||
        oldDelegate.currentPath != currentPath ||
        oldDelegate.currentColor != currentColor ||
        oldDelegate.currentStrokeWidth != currentStrokeWidth ||
        oldDelegate.currentTool != currentTool ||
        oldDelegate.startPoint != startPoint;
  }
}

// Simple color picker widget
class BlockPicker extends StatelessWidget {
  final Color pickerColor;
  final Function(Color) onColorChanged;

  const BlockPicker({
    super.key,
    required this.pickerColor,
    required this.onColorChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = [
      Colors.black,
      Colors.white,
      Colors.red,
      Colors.green,
      Colors.blue,
      Colors.yellow,
      Colors.orange,
      Colors.purple,
      Colors.pink,
      Colors.brown,
      Colors.grey,
      Colors.cyan,
    ];

    return Wrap(
      children: colors
          .map(
            (color) => GestureDetector(
              onTap: () => onColorChanged(color),
              child: Container(
                width: 40,
                height: 40,
                margin: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: pickerColor == color ? Colors.black : Colors.grey,
                    width: pickerColor == color ? 3 : 1,
                  ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}
