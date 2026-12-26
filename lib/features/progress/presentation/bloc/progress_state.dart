import 'package:equatable/equatable.dart';

import '../../domain/entities/progress_summary.dart';

enum ProgressStatus { initial, loading, loaded, error }

enum ProgressAction { none, workoutLogged, workoutDeleted, goalUpdated, failed }

class ProgressState extends Equatable {
  const ProgressState({
    this.status = ProgressStatus.initial,
    this.summary,
    this.message,
    this.action = ProgressAction.none,
    this.actionId = 0,
  });

  final ProgressStatus status;
  final ProgressSummary? summary;
  final String? message;

  /// One-off result of the last user action, for snackbars. [actionId]
  /// increases every time so listeners fire even for repeated actions.
  final ProgressAction action;
  final int actionId;

  ProgressState copyWith({
    ProgressStatus? status,
    ProgressSummary? summary,
    String? message,
    ProgressAction? action,
    bool newAction = false,
  }) {
    return ProgressState(
      status: status ?? this.status,
      summary: summary ?? this.summary,
      message: message,
      action: action ?? ProgressAction.none,
      actionId: newAction ? actionId + 1 : actionId,
    );
  }

  @override
  List<Object?> get props => [status, summary, message, action, actionId];
}
