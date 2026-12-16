import 'dart:async';

import '../domain/parent_models.dart';

/// Inputs understood by [ParentBloc].
sealed class ParentEvent {
  const ParentEvent();
}

class ParentLoadRequested extends ParentEvent {
  const ParentLoadRequested(this.completer);

  final Completer<void> completer;
}

class ParentApprovalSubmitted extends ParentEvent {
  const ParentApprovalSubmitted({
    required this.contentId,
    required this.decision,
    required this.completer,
  });

  final String contentId;
  final ApprovalDecision decision;
  final Completer<void> completer;
}

class ParentChildAdded extends ParentEvent {
  const ParentChildAdded({
    required this.nickname,
    required this.birthdate,
    this.avatarIndex,
    required this.completer,
  });

  final String nickname;
  final DateTime birthdate;
  final int? avatarIndex;
  final Completer<ChildProfile> completer;
}

class ParentChildUpdated extends ParentEvent {
  const ParentChildUpdated({
    required this.childId,
    this.nickname,
    this.birthdate,
    this.avatarIndex,
    required this.completer,
  });

  final String childId;
  final String? nickname;
  final DateTime? birthdate;
  final int? avatarIndex;
  final Completer<ChildProfile> completer;
}

class ParentResetRequested extends ParentEvent {
  const ParentResetRequested();
}
