import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/notice_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/NoticeCard.dart';

class SeeAllNoticeScreen extends ConsumerStatefulWidget {
  const SeeAllNoticeScreen({super.key});

  @override
  ConsumerState<SeeAllNoticeScreen> createState() => _SeeAllNoticeScreenState();
}

class _SeeAllNoticeScreenState extends ConsumerState<SeeAllNoticeScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref
          .read(noticeProvider.notifier)
          .fetchNotices(
            boardId: "6878f13384242013f84a0ecc",
            classId: "68bff8933bdeed4047854576",
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final noticeState = ref.watch(noticeProvider);

    return Scaffold(
      appBar: AppBar(title: Text("All Notices"), centerTitle: true),
      body: Center(
        child: Column(
          children: [
            if (noticeState.isLoading)
              const Center(child: CircularProgressIndicator())
            else if (noticeState.error != null)
              Text(
                "Error: ${noticeState.error}",
                style: const TextStyle(color: Colors.red),
              )
            else if (noticeState.notices.isEmpty)
              const Text(
                "No notices available",
                style: TextStyle(color: AppColors.textSecondary),
              )
            else
              ...noticeState.notices
                  .map((notice) => NoticeCard(notice: notice))
                  ,
          ],
        ),
      ),
    );
  }
}
