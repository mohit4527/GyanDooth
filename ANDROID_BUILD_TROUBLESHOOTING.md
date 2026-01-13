## Android Build Troubleshooting Guide

### Common Issues and Solutions

#### 1. CMake/NDK Build Errors
**Error**: `FileSystemException: The process cannot access the file`
**Solution**:
```bash
# Stop all Gradle daemons
cd android && ./gradlew --stop

# Clean all build artifacts
flutter clean
Remove-Item -Recurse -Force "build", ".dart_tool", "android/.gradle", "android/app/build"

# Reinstall dependencies
flutter pub get
```

#### 2. Kotlin Cache Corruption
**Error**: `Could not close incremental caches`
**Solution**:
```bash
# Kill all Java/Gradle processes
Stop-Process -Name "java" -Force
Stop-Process -Name "gradle*" -Force

# Remove build directories
Remove-Item -Recurse -Force "build"

# Clean and rebuild
flutter clean && flutter pub get
```

#### 3. Agora RTC Build Issues
**Error**: `Unresolved reference` in Agora plugins
**Solution**:
- Remove problematic dependencies from `pubspec.yaml`
- Use mock implementations for development
- Add NDK configuration in `android/app/build.gradle.kts`:
```kotlin
ndk {
    abiFilters.addAll(listOf("arm64-v8a", "x86_64"))
}
```

#### 4. Quick Fix Commands
```bash
# Nuclear option - clean everything
flutter clean
Remove-Item -Recurse -Force "build", ".dart_tool", "android/.gradle"
cd android && ./gradlew --stop
flutter pub get
flutter run
```

### Android Build Configuration
Make sure your `android/app/build.gradle.kts` has:
- `compileSdk = 36`
- `minSdk = flutter.minSdkVersion`
- NDK version specified
- Proper packaging options for native libraries