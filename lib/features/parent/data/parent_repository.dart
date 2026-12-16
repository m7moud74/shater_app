import '../../../core/network/api_client.dart';
import '../domain/parent_models.dart';

/// Calls to `/api/parent/*`. All of them require a signed-in parent.
class ParentRepository {
  ParentRepository(this._api);

  final ApiClient _api;

  Future<ApprovalContent> getApprovalContent() async {
    final response = await _api.get<Map<String, dynamic>>(
      '/api/parent/approval-content',
    );
    return ApprovalContent.fromJson(_data(response.data));
  }

  Future<ApprovalDecision> submitApproval({
    required String contentId,
    required ApprovalDecision decision,
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      '/api/parent/approval',
      data: {
        'contentId': contentId,
        'decision': decision == ApprovalDecision.approved
            ? 'approved'
            : 'rejected',
      },
    );
    final data = _data(response.data);
    return data['status']?.toString() == 'rejected'
        ? ApprovalDecision.rejected
        : ApprovalDecision.approved;
  }

  Future<List<ChildProfile>> getChildren() async {
    final response = await _api.get<Map<String, dynamic>>(
      '/api/parent/children',
    );
    final raw = response.data?['data'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map(
          (item) => ChildProfile.fromJson(
            item.map((key, value) => MapEntry(key.toString(), value)),
          ),
        )
        .toList();
  }

  Future<ChildProfile> createChild({
    required String nickname,
    required DateTime birthdate,
    int? avatarIndex,
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      '/api/parent/children',
      data: {
        'nickname': nickname,
        'birthdate': _dateOnly(birthdate),
        'avatarIndex': ?avatarIndex,
      },
    );
    final child = ChildProfile.fromJson(_data(response.data));
    return avatarIndex == null
        ? child
        : child.copyWith(avatarIndex: avatarIndex);
  }

  Future<ChildProfile> updateChild({
    required String childId,
    String? nickname,
    DateTime? birthdate,
    int? avatarIndex,
  }) async {
    final response = await _api.put<Map<String, dynamic>>(
      '/api/parent/children/$childId',
      data: {
        'nickname': ?nickname,
        if (birthdate != null) 'birthdate': _dateOnly(birthdate),
        'avatarIndex': ?avatarIndex,
      },
    );
    final child = ChildProfile.fromJson(_data(response.data));
    return avatarIndex == null
        ? child
        : child.copyWith(avatarIndex: avatarIndex);
  }

  /// Every parent endpoint answers with `{ "success": true, "data": ... }`.
  Map<String, dynamic> _data(Map<String, dynamic>? body) {
    final data = body?['data'];
    if (data is Map) {
      return data.map((key, value) => MapEntry(key.toString(), value));
    }
    return const {};
  }

  String _dateOnly(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }
}
