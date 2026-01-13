/// Agora configuration constants for the SuperBoard module
class AgoraConfig {
  // Agora App Configuration - SWITCHED TO WORKING APP ID
  static const String appID = 'f51ece45c18e4d78bc317d201b6bc904';
  static const String appCertificate = '84e917aaf141435fb7f1814ec18ae50e';

  // Channel configuration
  static const String defaultChannelName = 'superboard_channel';

  // Token server configuration (optional)
  static const String? tokenServerUrl =
      null; // Set to null to use temporary token generation

  // UI configuration
  static const double minBrushSize = 1.0;
  static const double maxBrushSize = 20.0;
  static const double defaultBrushSize = 3.0;

  // UIDs are now dynamically generated based on user API IDs
  // No more hardcoded default UIDs needed

  // Session configuration
  static const int maxParticipants = 10;
  static const bool enableVideoByDefault = true;
  static const bool enableAudioByDefault = true;

  // Logging
  static const bool enableVerboseLogging = true;
}
