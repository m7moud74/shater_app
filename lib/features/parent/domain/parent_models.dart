/// One section of the parental-consent document served by the API.
class ApprovalSection {
  const ApprovalSection({required this.heading, required this.text});

  final String heading;
  final String text;

  factory ApprovalSection.fromJson(Map<String, dynamic> json) {
    return ApprovalSection(
      heading: json['heading']?.toString() ?? '',
      text: json['text']?.toString() ?? '',
    );
  }
}

/// `/api/parent/approval-content` payload.
class ApprovalContent {
  const ApprovalContent({
    required this.id,
    required this.title,
    required this.description,
    required this.sections,
    required this.version,
  });

  final String id;
  final String title;
  final String description;
  final List<ApprovalSection> sections;
  final String version;

  factory ApprovalContent.fromJson(Map<String, dynamic> json) {
    final rawSections = json['content'];
    return ApprovalContent(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Parental Consent',
      description: json['description']?.toString() ?? '',
      sections: rawSections is List
          ? rawSections
                .whereType<Map>()
                .map(
                  (item) => ApprovalSection.fromJson(
                    item.map((key, value) => MapEntry(key.toString(), value)),
                  ),
                )
                .toList()
          : const [],
      version: json['version']?.toString() ?? '',
    );
  }
}

enum ApprovalDecision { approved, rejected }

/// A child profile owned by the signed-in parent.
class ChildProfile {
  const ChildProfile({
    required this.id,
    required this.nickname,
    this.birthdate,
    this.avatarIndex,
  });

  final String id;
  final String nickname;
  final DateTime? birthdate;

  /// Visual avatar choice. The API does not currently persist this field, so
  /// the app stores it locally and falls back to a deterministic value.
  final int? avatarIndex;

  ChildProfile copyWith({
    String? id,
    String? nickname,
    DateTime? birthdate,
    int? avatarIndex,
  }) {
    return ChildProfile(
      id: id ?? this.id,
      nickname: nickname ?? this.nickname,
      birthdate: birthdate ?? this.birthdate,
      avatarIndex: avatarIndex ?? this.avatarIndex,
    );
  }

  factory ChildProfile.fromJson(Map<String, dynamic> json) {
    final rawBirthdate = json['birthdate']?.toString();
    final rawAvatar = json['avatarIndex'] ?? json['avatar_index'];
    final parsedAvatar = rawAvatar is num
        ? rawAvatar.toInt()
        : int.tryParse(rawAvatar?.toString() ?? '');
    return ChildProfile(
      id: json['id']?.toString() ?? '',
      nickname: json['nickname']?.toString() ?? '',
      birthdate: rawBirthdate == null || rawBirthdate.isEmpty
          ? null
          : DateTime.tryParse(rawBirthdate),
      avatarIndex: parsedAvatar,
    );
  }
}
