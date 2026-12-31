class PoaTemplate {
  final String id;
  final String title;
  final String category;
  final String body;
  final bool isDefault;
  final DateTime updatedAt;

  const PoaTemplate({
    required this.id,
    required this.title,
    required this.category,
    required this.body,
    this.isDefault = false,
    required this.updatedAt,
  });

  PoaTemplate copyWith({
    String? id,
    String? title,
    String? category,
    String? body,
    bool? isDefault,
    DateTime? updatedAt,
  }) {
    return PoaTemplate(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      body: body ?? this.body,
      isDefault: isDefault ?? this.isDefault,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'body': body,
        'isDefault': isDefault,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory PoaTemplate.fromJson(Map<String, dynamic> json) => PoaTemplate(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        category: json['category'] as String? ?? 'قضايا',
        body: json['body'] as String? ?? '',
        isDefault: json['isDefault'] as bool? ?? false,
        updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
            DateTime.now(),
      );
}
