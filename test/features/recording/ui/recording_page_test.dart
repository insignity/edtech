import 'package:bloc_test/bloc_test.dart';
import 'package:edtech/features/recording/ui/bloc/recording_bloc.dart';
import 'package:edtech/features/recording/ui/pages/recording_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockRecordingBloc extends MockBloc<RecordingEvent, RecordingState>
    implements RecordingBloc {}

void main() {
  late MockRecordingBloc bloc;

  setUpAll(() => registerFallbackValue(RecordingRequested()));

  setUp(() => bloc = MockRecordingBloc());

  // The recording page sits on top of a lesson, so it is pushed here too.
  Future<void> openPage(
    WidgetTester tester,
    RecordingState state, {
    bool settle = true,
  }) async {
    whenListen(bloc, const Stream<RecordingState>.empty(), initialState: state);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => BlocProvider<RecordingBloc>.value(
                    value: bloc,
                    child: const RecordingPage(
                      lessonId: 'lesson-1',
                      lessonTitle: 'The Fox',
                    ),
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    // The live-recording screen animates forever and never settles.
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump(const Duration(seconds: 1));
    }
  }

  RecordingReview review() => RecordingReview(
    path: '/tmp/a.m4a',
    duration: const Duration(seconds: 12),
    levels: const [],
  );

  group('start screen', () {
    testWidgets('explains the task and records only when asked', (
      tester,
    ) async {
      await openPage(tester, RecordingReady());

      expect(find.text('Retell the lesson'), findsOneWidget);
      expect(find.textContaining('Aim for 1 minute'), findsOneWidget);
      expect(find.textContaining('ends at 02:00'), findsOneWidget);
      expect(find.textContaining('quiet spot'), findsNothing);
      expect(find.textContaining('listen back'), findsNothing);
      verifyNever(() => bloc.add(any()));

      await tester.tap(find.text('Start recording'));

      verify(() => bloc.add(any(that: isA<RecordingRequested>()))).called(1);
    });
  });

  group('leaving', () {
    testWidgets('with nothing recorded it just closes', (tester) async {
      await openPage(tester, RecordingReady());

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(RecordingPage), findsNothing);
      expect(find.text('Leave without sending?'), findsNothing);
    });

    testWidgets('with an unsent take it asks first, and Stay keeps it', (
      tester,
    ) async {
      await openPage(tester, review());

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('Leave without sending?'), findsOneWidget);

      await tester.tap(find.text('Stay'));
      await tester.pumpAndSettle();

      expect(find.text('Leave without sending?'), findsNothing);
      expect(find.byType(RecordingPage), findsOneWidget);
      expect(find.text('Send for analysis'), findsOneWidget);
    });

    testWidgets('mid-recording it asks too', (tester) async {
      await openPage(
        tester,
        RecordingInProgress(
          elapsed: const Duration(seconds: 3),
          levels: const [],
        ),
        settle: false,
      );

      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Leave without sending?'), findsOneWidget);
    });
  });
}
