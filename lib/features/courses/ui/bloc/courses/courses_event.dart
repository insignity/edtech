part of 'courses_bloc.dart';

@immutable
sealed class CoursesEvent {}

class CoursesFetchAll extends CoursesEvent {
  /// Skips the day-long cache — for pull-to-refresh and Retry.
  final bool forceRefresh;

  CoursesFetchAll({this.forceRefresh = false});
}
