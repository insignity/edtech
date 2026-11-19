import 'package:edtech/features/courses/data/courses_repository.dart';
import 'package:edtech/features/courses/models/courses_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../../../../core/utils/my_logger.dart';

part 'courses_event.dart';
part 'courses_state.dart';

class CoursesBloc extends Bloc<CoursesEvent, CoursesState> {
  final CoursesRepository repository;

  CoursesBloc(this.repository) : super(CoursesInitial()) {
    on<CoursesFetchAll>(_onFetchAll);
  }

  Future<void> _onFetchAll(
    CoursesFetchAll event,
    Emitter<CoursesState> emit,
  ) async {
    // Reloading a list that is already on screen (pull-to-refresh, coming
    // back from a course) keeps it visible instead of blanking it.
    if (state is! CoursesLoaded) emit(CoursesLoading());

    try {
      final result = await repository.getAllCourses(
        forceRefresh: event.forceRefresh,
      );
      emit(CoursesLoaded(result));
    } catch (e, st) {
      logger.e('CoursesFetchAll failed', error: e, stackTrace: st);
      emit(CoursesError(e.toString()));
    }
  }
}
