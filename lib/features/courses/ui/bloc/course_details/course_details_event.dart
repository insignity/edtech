part of 'course_details_bloc.dart';

@immutable
sealed class CourseDetailsEvent {}

class CourseDetailsFetch extends CourseDetailsEvent {
  final String courseId;

  /// Skips the day-long cache — for pull-to-refresh and Retry.
  final bool forceRefresh;

  CourseDetailsFetch(this.courseId, {this.forceRefresh = false});
}
