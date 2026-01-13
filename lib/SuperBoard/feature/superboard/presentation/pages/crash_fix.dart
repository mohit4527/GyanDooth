// Crash fix for Image already closed error
// This file contains the minimal fix for the AgoraVideoView crash

/*
CRASH ANALYSIS:
================
Error: java.lang.IllegalStateException: Image is already closed
Location: android.media.ImageReader$SurfaceImage.getHardwareBuffer

CAUSE:
======
AgoraVideoView creates ImageReader resources but doesn't properly clean them up
when the widget is rapidly rebuilt or disposed. The Image objects get closed
but the native code still tries to access them.

SOLUTION:
=========
1. Add proper null checks and mounted checks before video operations
2. Add try-catch around all video view operations
3. Ensure proper disposal of video resources in dispose()
4. Prevent rapid widget rebuilds that cause resource conflicts

IMPLEMENTATION:
===============
The fix needs to be applied to:
- AgoraVideoView onAgoraVideoViewCreated callbacks
- Video setup functions
- Widget dispose method
- Build method to prevent excessive rebuilds
*/

// Minimal patch to apply to existing code:
/*
In onAgoraVideoViewCreated:
---------------------------
onAgoraVideoViewCreated: (viewId) async {
  try {
    if (!mounted || _rtcEngine == null) return;
    
    await Future.delayed(const Duration(milliseconds: 50));
    if (!mounted) return;
    
    await _rtcEngine!.setupRemoteVideo(/* your video canvas */);
    // ... rest of setup
    
  } catch (e) {
    print('Video setup error (safe): $e');
  }
},

In dispose():
-------------
@override
void dispose() {
  _isDisposed = true;
  
  try {
    // Clear all video canvases
    if (_rtcEngine != null) {
      for (var user in connectedUsers) {
        _rtcEngine!.setupRemoteVideo(VideoCanvas(uid: user.uid));
      }
      _rtcEngine!.setupLocalVideo(const VideoCanvas(uid: 0));
    }
  } catch (e) {
    // Ignore cleanup errors
  }
  
  super.dispose();
}

In build():
-----------
Add checks to prevent building when disposed:
if (_isDisposed || !mounted) return Container();
*/
