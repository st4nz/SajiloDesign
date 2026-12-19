class Draft {
  const Draft({
    required this.id,
    required this.title,
    required this.width,
    required this.height,
    required this.createdAt,
  });

  final String id;
  final String title;
  final int width;
  final int height;
  final DateTime createdAt;

  String get sizeLabel => '$width × $height';

  factory Draft.fromJson(Map<String, dynamic> json) {
    return Draft(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Untitled design',
      width: (json['width'] as num?)?.toInt() ?? 1080,
      height: (json['height'] as num?)?.toInt() ?? 1080,
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'width': width,
    'height': height,
    'createdAt': createdAt.toIso8601String(),
  };
}
