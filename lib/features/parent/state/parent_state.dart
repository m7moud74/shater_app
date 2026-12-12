import 'package:equatable/equatable.dart';

import '../domain/parent_models.dart';

/// Immutable snapshot of the parent area (consent document + children).
class ParentState extends Equatable {
  const ParentState({
    this.content,
    this.children = const [],
    this.loading = false,
    this.approved = false,
    this.error,
  });

  final ApprovalContent? content;

  final List<ChildProfile> children;

  final bool loading;

  final bool approved;

  final String? error;

  ParentState copyWith({
    ApprovalContent? content,
    List<ChildProfile>? children,
    bool? loading,
    bool? approved,
    String? error,
    bool clearError = false,
    bool clearContent = false,
  }) {
    return ParentState(
      content: clearContent ? null : content ?? this.content,
      children: children ?? this.children,
      loading: loading ?? this.loading,
      approved: approved ?? this.approved,
      error: clearError ? null : error ?? this.error,
    );
  }

  @override
  List<Object?> get props => [content, children, loading, approved, error];
}
