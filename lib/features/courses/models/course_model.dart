import 'lesson_model.dart';

/// `progress_percent`, clamped to 0–100, or null when the backend omits it.
int? parseProgressPercent(Object? value) =>
    value is num ? value.round().clamp(0, 100) : null;

class CourseModel {
  final String id;
  final String name;
  final String? description;
  final String? previewUrl;
  final int lessonsCount;
  final List<LessonModel>? lessons;
  final int? progressPercent;

  /// The backend's `english_level` code, e.g. `upper-intermediate`.
  final String? englishLevel;

  CourseModel({
    required this.id,
    required this.name,
    required this.description,
    required this.previewUrl,
    required this.lessonsCount,
    required this.lessons,
    this.progressPercent,
    this.englishLevel,
  });

  factory CourseModel.fromJson(Map<String, dynamic> json) {
    List<LessonModel>? lessons;
    if (json['lessons'] != null) {
      lessons = (json['lessons'] as List)
          .map((e) => LessonModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return CourseModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      previewUrl: json['preview_url'] as String?,
      lessonsCount: json['lessons_count'] as int,
      lessons: lessons,
      progressPercent: parseProgressPercent(json['progress_percent']),
      englishLevel: json['english_level'] as String?,
    );
  }

  @override
  String toString() =>
      'CourseModel(id: $id, name: $name, lessons: $lessonsCount, '
      'progress: $progressPercent)';
}
