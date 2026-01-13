import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/notice_model.dart';
import '../theme/app_theme.dart';

class NoticeCard extends StatelessWidget {
  final NoticeModel notice;
  const NoticeCard({super.key, required this.notice});

  Future<void> _openLink(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        title: Text(notice.title),
        subtitle: Text(notice.when),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Chip(
              label: Text(notice.tag),
              backgroundColor: AppColors.accentLight,
            ),
            IconButton(
              icon: const Icon(Icons.open_in_new, color: Colors.blue),
              onPressed: () => _openLink(notice.url),
              tooltip: "Open link",
            ),
          ],
        ),
      ),
    );
  }
}
