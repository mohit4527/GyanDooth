/// SuperBoard Module public API with Agora SDK
library;

///
/// Import this file in a host application to integrate the SuperBoard feature
/// powered by Agora SDK for enhanced video conferencing and file sharing.
///
/// Example:
/// ```dart
/// import 'package:gyan_dooth/SuperBoard/superboard_module.dart';
///
/// class MyFeatureScreen extends StatelessWidget {
///   @override
///   Widget build(BuildContext context) {
///     return const SuperBoardModule(); // Shows role selection then session
///   }
/// }
/// ```
///
/// Or navigate directly to a role:
/// ```dart
/// Navigator.push(context, MaterialPageRoute(
///   builder: (_) => const MainSessionPage(role: UserRole.host),
/// ));
/// ```
export 'core/enums.dart';
export 'config.dart';
export 'token_helper.dart';
export 'feature/superboard/data/models/connected_user.dart';
export 'feature/superboard/data/models/drawing_stroke.dart';
export 'feature/superboard/data/models/shared_file.dart';
export 'feature/superboard/presentation/pages/role_selection_page.dart';
export 'feature/superboard/presentation/pages/agora_session_page.dart';
export 'feature/superboard/presentation/widgets/file_browser_widget.dart';

import 'package:flutter/material.dart';
import 'feature/superboard/presentation/pages/role_selection_page.dart';

/// High-level entry widget that can be embedded in any existing app.
class SuperBoardModule extends StatelessWidget {
  const SuperBoardModule({super.key});

  @override
  Widget build(BuildContext context) {
    return const RoleSelectionPage();
  }
}
