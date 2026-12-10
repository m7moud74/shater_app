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
  });

  final String id;
  final String nickname;
  final DateTime? birthdate;

  factory ChildProfile.fromJson(Map<String, dynamic> json) {
    final rawBirthdate = json['birthdate']?.toString();
    return ChildProfile(
      id: json['id']?.toString() ?? '',
      nickname: json['nickname']?.toString() ?? '',
      birthdate: rawBirthdate == null || rawBirthdate.isEmpty
          ? null
          : DateTime.tryParse(rawBirthdate),
    );
  }
}
