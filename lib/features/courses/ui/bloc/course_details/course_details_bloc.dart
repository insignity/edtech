import 'package:edtech/features/courses/data/courses_repository.dart';
import 'package:edtech/features/courses/models/course_details_model.dart';
import 'package:edtech/features/courses/models/lesson_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

part 'course_details_event.dart';
part 'course_details_state.dart';

class CourseDetailsBloc extends Bloc<CourseDetailsEvent, CourseDetailsState> {
  final CoursesRepository repository;

  CourseDetailsBloc(this.repository) : super(CourseDetailsInitial()) {
    on<CourseDetailsFetch>(_onFetch);
  }

  Future<void> _onFetch(
    CourseDetailsFetch event,
    Emitter<CourseDetailsState> emit,
  ) async {
    // Reloading the course already on screen (pull-to-refresh, coming back
    // from a lesson) keeps it visible instead of blanking it. The bloc is
    // shared by every course screen, so another course's content must not.
    final current = state;
    final sameCourse =
        current is CourseDetailsLoaded && current.course.id == event.courseId;
    if (!sameCourse) emit(CourseDetailsLoading());
    try {
      final course = await repository.getCourseById(
        event.courseId,
        forceRefresh: event.forceRefresh,
      );
      emit(CourseDetailsLoaded(course));
    } catch (e) {
      emit(CourseDetailsError(e.toString()));
    }
  }
}
