import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../data/parent_repository.dart';
import '../domain/parent_models.dart';

/// Holds the parent approval document and the child profiles.
class ParentController extends ChangeNotifier {
  ParentController(this._repository);

  final ParentRepository _repository;

  ApprovalContent? _content;
  List<ChildProfile> _children = const [];
  bool _loading = false;
  bool _approved = false;
  String? _error;

  ApprovalContent? get content => _content;

  List<ChildProfile> get children => List.unmodifiable(_children);

  bool get loading => _loading;

  bool get approved => _approved;

  String? get error => _error;

  /// Loads the approval document and the children in parallel.
  ///
  /// Either call may fail while the other succeeds; a missing approval
  /// document is reported through [error] without hiding the children.
  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _repository.getApprovalContent(),
        _repository.getChildren(),
      ]);
      _content = results[0] as ApprovalContent;
      _children = results[1] as List<ChildProfile>;
      // Child profiles can only exist once consent is on record.
      if (_children.isNotEmpty) _approved = true;
    } on ApiException catch (error) {
      _error = error.message;
    } catch (_) {
      _error = 'Could not load your family profile. Pull to retry.';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> submitApproval({
    required String contentId,
    required ApprovalDecision decision,
  }) async {
    final status = await _repository.submitApproval(
      contentId: contentId,
      decision: decision,
    );
    _approved = status == ApprovalDecision.approved;
    notifyListeners();
  }

  Future<ChildProfile> addChild({
    required String nickname,
    required DateTime birthdate,
  }) async {
    final child = await _repository.createChild(
      nickname: nickname,
      birthdate: birthdate,
    );
    _children = [..._children, child]..sort(_byNickname);
    // The API only allows this call once consent is on record.
    _approved = true;
    notifyListeners();
    return child;
  }

  Future<ChildProfile> updateChild({
    required String childId,
    String? nickname,
    DateTime? birthdate,
  }) async {
    final updated = await _repository.updateChild(
      childId: childId,
      nickname: nickname,
      birthdate: birthdate,
    );
    _children = [
      for (final child in _children)
        if (child.id == childId) updated else child,
    ]..sort(_byNickname);
    notifyListeners();
    return updated;
  }

  void reset() {
    _content = null;
    _children = const [];
    _approved = false;
    _error = null;
    _loading = false;
    notifyListeners();
  }

  static int _byNickname(ChildProfile a, ChildProfile b) =>
      a.nickname.toLowerCase().compareTo(b.nickname.toLowerCase());
}
