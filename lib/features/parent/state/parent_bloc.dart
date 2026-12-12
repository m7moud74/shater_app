import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_exception.dart';
import '../data/parent_repository.dart';
import '../domain/parent_models.dart';
import 'parent_event.dart';
import 'parent_state.dart';

/// Holds the parent approval document and the child profiles.
class ParentBloc extends Bloc<ParentEvent, ParentState> {
  ParentBloc(this._repository) : super(const ParentState()) {
    on<ParentLoadRequested>(_onLoadRequested);
    on<ParentApprovalSubmitted>(_onApprovalSubmitted);
    on<ParentChildAdded>(_onChildAdded);
    on<ParentChildUpdated>(_onChildUpdated);
    on<ParentResetRequested>(_onResetRequested);
  }

  final ParentRepository _repository;

  /// Loads the approval document and the children in parallel.
  ///
  /// Either call may fail while the other succeeds; a missing approval
  /// document is reported through [ParentState.error] without hiding the
  /// children.
  Future<void> load() async {
    if (state.loading) return;
    final completer = Completer<void>();
    add(ParentLoadRequested(completer));
    await completer.future;
  }

  Future<void> submitApproval({
    required String contentId,
    required ApprovalDecision decision,
  }) async {
    final completer = Completer<void>();
    add(
      ParentApprovalSubmitted(
        contentId: contentId,
        decision: decision,
        completer: completer,
      ),
    );
    await completer.future;
  }

  Future<ChildProfile> addChild({
    required String nickname,
    required DateTime birthdate,
  }) {
    final completer = Completer<ChildProfile>();
    add(
      ParentChildAdded(
        nickname: nickname,
        birthdate: birthdate,
        completer: completer,
      ),
    );
    return completer.future;
  }

  Future<ChildProfile> updateChild({
    required String childId,
    String? nickname,
    DateTime? birthdate,
  }) {
    final completer = Completer<ChildProfile>();
    add(
      ParentChildUpdated(
        childId: childId,
        nickname: nickname,
        birthdate: birthdate,
        completer: completer,
      ),
    );
    return completer.future;
  }

  void reset() {
    if (!isClosed) add(const ParentResetRequested());
  }

  Future<void> _onLoadRequested(
    ParentLoadRequested event,
    Emitter<ParentState> emit,
  ) async {
    if (state.loading) {
      event.completer.complete();
      return;
    }

    emit(state.copyWith(loading: true, clearError: true));

    try {
      final results = await Future.wait([
        _repository.getApprovalContent(),
        _repository.getChildren(),
      ]);
      final content = results[0] as ApprovalContent;
      final children = results[1] as List<ChildProfile>;
      _emit(
        emit,
        state.copyWith(
          content: content,
          children: children,
          loading: false,
          // Child profiles can only exist once consent is on record.
          approved: children.isNotEmpty ? true : state.approved,
          clearError: true,
        ),
      );
    } on ApiException catch (error) {
      _emit(emit, state.copyWith(loading: false, error: error.message));
    } catch (_) {
      _emit(
        emit,
        state.copyWith(
          loading: false,
          error: 'Could not load your family profile. Pull to retry.',
        ),
      );
    } finally {
      if (!event.completer.isCompleted) event.completer.complete();
    }
  }

  Future<void> _onApprovalSubmitted(
    ParentApprovalSubmitted event,
    Emitter<ParentState> emit,
  ) async {
    try {
      final status = await _repository.submitApproval(
        contentId: event.contentId,
        decision: event.decision,
      );
      _emit(
        emit,
        state.copyWith(approved: status == ApprovalDecision.approved),
      );
      event.completer.complete();
    } catch (error, stackTrace) {
      if (!event.completer.isCompleted) {
        event.completer.completeError(error, stackTrace);
      }
    }
  }

  Future<void> _onChildAdded(
    ParentChildAdded event,
    Emitter<ParentState> emit,
  ) async {
    try {
      final child = await _repository.createChild(
        nickname: event.nickname,
        birthdate: event.birthdate,
      );
      final children = [...state.children, child]..sort(_byNickname);
      // The API only allows this call once consent is on record.
      _emit(emit, state.copyWith(children: children, approved: true));
      event.completer.complete(child);
    } catch (error, stackTrace) {
      if (!event.completer.isCompleted) {
        event.completer.completeError(error, stackTrace);
      }
    }
  }

  Future<void> _onChildUpdated(
    ParentChildUpdated event,
    Emitter<ParentState> emit,
  ) async {
    try {
      final updated = await _repository.updateChild(
        childId: event.childId,
        nickname: event.nickname,
        birthdate: event.birthdate,
      );
      final children = [
        for (final child in state.children)
          if (child.id == event.childId) updated else child,
      ]..sort(_byNickname);
      _emit(emit, state.copyWith(children: children));
      event.completer.complete(updated);
    } catch (error, stackTrace) {
      if (!event.completer.isCompleted) {
        event.completer.completeError(error, stackTrace);
      }
    }
  }

  void _onResetRequested(
    ParentResetRequested event,
    Emitter<ParentState> emit,
  ) {
    emit(const ParentState());
  }

  void _emit(Emitter<ParentState> emit, ParentState next) {
    if (emit.isDone) return;
    emit(next);
  }

  static int _byNickname(ChildProfile a, ChildProfile b) =>
      a.nickname.toLowerCase().compareTo(b.nickname.toLowerCase());
}
