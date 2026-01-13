class AgoraConfig {
  // 🔑 Your Agora credentials
  static const String appID = 'f51ece45c18e4d78bc317d201b6bc904';
  static const String appCertificate = '84e917aaf141435fb7f1814ec18ae50e';
  
  // Token server URL (if you have one)
  static const String tokenServerUrl = 'https://tourpicker.sohail.codes/api/agora/token';
  
  // Default settings
  static const bool enableVideo = true;
  static const bool enableAudio = true;
  static const int maxUsers = 10;
  
  // Video quality settings
  static const int videoWidth = 1280;
  static const int videoHeight = 720;
  static const int videoFrameRate = 30;
  static const int videoBitrate = 1000;
}
