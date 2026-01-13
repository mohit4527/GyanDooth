import 'package:flutter/material.dart';
import '../../../../core/enums.dart';
import 'agora_session_page.dart';

class RoleSelectionPage extends StatelessWidget {
  const RoleSelectionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Your Role'),
        backgroundColor: Colors.blue[600],
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Choose Your Role',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 50),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        const MainSessionPage(role: UserRole.host),
                  ),
                );
              },
              icon: const Icon(Icons.person),
              label: const Text('Join as Host'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(200, 60),
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                textStyle: const TextStyle(fontSize: 20),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () async {
                final result = await showDialog<String>(
                  context: context,
                  builder: (context) => const _RoomJoinDialog(),
                );
                if (result != null && result.isNotEmpty && context.mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MainSessionPage(
                        role: UserRole.student,
                        joinRoomId: result,
                      ),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.school),
              label: const Text('Join as Student'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(200, 60),
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                textStyle: const TextStyle(fontSize: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoomJoinDialog extends StatefulWidget {
  const _RoomJoinDialog();
  @override
  State<_RoomJoinDialog> createState() => _RoomJoinDialogState();
}

class _RoomJoinDialogState extends State<_RoomJoinDialog> {
  final TextEditingController _roomController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Join Room'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Enter Room ID to join:'),
          const SizedBox(height: 16),
          TextField(
            controller: _roomController,
            decoration: const InputDecoration(
              labelText: 'Room ID',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.meeting_room),
            ),
            autofocus: true,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_roomController.text.isNotEmpty) {
              Navigator.pop(context, _roomController.text.trim());
            }
          },
          child: const Text('Join'),
        ),
      ],
    );
  }
}
