import 'course_model.dart' show parseProgressPercent;
import 'lesson_model.dart';

class CourseDetailsModel {
  final String id;
  final String name;
  final String? description;
  final String? previewUrl;
  final int lessonsCount;
  final List<LessonModel> lessons;
  final int? progressPercent;

  CourseDetailsModel({
    required this.id,
    required this.name,
    required this.description,
    required this.previewUrl,
    required this.lessonsCount,
    required this.lessons,
    this.progressPercent,
  });

  factory CourseDetailsModel.fromJson(Map<String, dynamic> json) {
    final lessons = (json['lessons'] as List)
        .map((e) => LessonModel.fromJson(e as Map<String, dynamic>))
        .toList();

    return CourseDetailsModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      previewUrl: json['preview_url'] as String?,
      lessonsCount: json['lessons_count'] as int,
      lessons: lessons,
      progressPercent: parseProgressPercent(json['progress_percent']),
    );
  }

  CourseDetailsModel copyWith({
    String? id,
    String? name,
    String? description,
    String? previewUrl,
    int? lessonsCount,
    List<LessonModel>? lessons,
    int? progressPercent,
  }) {
    return CourseDetailsModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      previewUrl: previewUrl ?? this.previewUrl,
      lessonsCount: lessonsCount ?? this.lessonsCount,
      lessons: lessons ?? this.lessons,
      progressPercent: progressPercent ?? this.progressPercent,
    );
  }

  @override
  String toString() =>
      'CourseDetailsModel(id: $id, name: $name, lessons: ${lessons.length}, '
      'progress: $progressPercent)';
}
