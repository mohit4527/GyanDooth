import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/notice_model.dart';
import '../services/notice_api_service.dart';

class NoticeState extends Equatable {
  final bool isLoading;
  final String? error;
  final List<NoticeModel> notices;
  final int count;

  const NoticeState({
    this.isLoading = false,
    this.error,
    this.notices = const [],
    this.count = 0,
  });

  NoticeState copyWith({
    bool? isLoading,
    String? error,
    List<NoticeModel>? notices,
    int? count,
  }) {
    return NoticeState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      notices: notices ?? this.notices,
      count: count ?? this.count,
    );
  }

  @override
  List<Object?> get props => [isLoading, error, notices, count];
}

class NoticeNotifier extends StateNotifier<NoticeState> {
  NoticeNotifier() : super(const NoticeState());

  Future<void> fetchNotices({
    required String boardId,
    required String classId,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await NoticeApiService.getNotices(
        boardId: boardId,
        classId: classId,
      );

      state = state.copyWith(
        isLoading: false,
        notices: response.notices,
        count: response.count,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }

  Future<void> refresh({
    required String boardId,
    required String classId,
  }) async {
    await fetchNotices(boardId: boardId, classId: classId);
  }
}

final noticeProvider = StateNotifierProvider<NoticeNotifier, NoticeState>(
  (ref) => NoticeNotifier(),
);
