import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/material.dart';
import 'package:gyan_dooth/SuperBoard/superboard_module.dart';

RtcEngine? _rtcEngine;

Widget _buildRemoteVideoTile(ConnectedUser user) {
  return Container(
    decoration: BoxDecoration(
      color: Colors.black,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.white24, width: 1),
    ),
    child: Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: _rtcEngine != null
              ? AgoraVideoView(
                  controller: VideoViewController.remote(
                    rtcEngine: _rtcEngine!,
                    canvas: VideoCanvas(
                      uid: user.uid,
                      renderMode: RenderModeType.renderModeHidden,
                      mirrorMode: VideoMirrorModeType.videoMirrorModeDisabled,
                    ),
                    connection: const RtcConnection(channelId: ''),
                  ),
                  onAgoraVideoViewCreated: (viewId) async {
                    // CRASH PREVENTION: Safe setup with proper error handling
                    try {
                      if (_rtcEngine == null) return;
                      await Future.delayed(const Duration(milliseconds: 100));
                      if (_rtcEngine == null) return;
                      await _rtcEngine!.setupRemoteVideo(
                        VideoCanvas(
                          uid: user.uid,
                          view: viewId,
                          renderMode: RenderModeType.renderModeHidden,
                        ),
                      );
                      await _rtcEngine!.muteRemoteVideoStream(
                        uid: user.uid,
                        mute: false,
                      );
                      await _rtcEngine!.setRemoteVideoStreamType(
                        uid: user.uid,
                        streamType: VideoStreamType.videoStreamHigh,
                      );
                      print('✅ SAFE: Video setup completed for UID ${user.uid}');
                    } catch (e) {
                      print('⚠️ Video setup error (safe): $e');
                    }
                  },
                )
              : Container(
                  color: Colors.black87,
                  child: const Center(
                    child: Text(
                      'Loading...',
                      style: TextStyle(color: Colors.white),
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
            child: Text(
              user.userName,
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
        ),
      ],
    ),
  );
}