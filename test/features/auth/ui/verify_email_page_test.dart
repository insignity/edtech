import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:edtech/features/auth/ui/bloc/auth_bloc.dart';
import 'package:edtech/features/auth/ui/verify_email_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

void main() {
  late MockAuthBloc bloc;

  setUpAll(() => registerFallbackValue(Login(email: '', password: '')));

  setUp(() {
    bloc = MockAuthBloc();
    whenListen(
      bloc,
      const Stream<AuthState>.empty(),
      initialState: AuthInitial(),
    );
  });

  Future<void> pump(WidgetTester tester, {bool fromLogin = false}) {
    return tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<AuthBloc>.value(
          value: bloc,
          child: VerifyEmailPage(email: 'a@b.co', fromLogin: fromLogin),
        ),
      ),
    );
  }

  testWidgets('tells the learner where the link went and what to do next',
      (tester) async {
    await pump(tester);

    expect(find.text('Check your email'), findsOneWidget);
    expect(find.text('a@b.co'), findsOneWidget);
    expect(find.textContaining('Come back to this app'), findsOneWidget);
    expect(find.text("I'VE CONFIRMED — SIGN IN"), findsOneWidget);
  });

  testWidgets('after sign-up the email just went out, so resend waits',
      (tester) async {
    await pump(tester);

    expect(find.text('Resend in 60s'), findsOneWidget);
    final button = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Resend in 60s'),
    );
    expect(button.onPressed, isNull);

    await tester.pump(const Duration(seconds: 61));
    expect(find.text('Resend email'), findsOneWidget);
  });

  testWidgets('after a refused sign-in resend is available straight away',
      (tester) async {
    await pump(tester, fromLogin: true);

    expect(find.textContaining("isn't confirmed yet"), findsOneWidget);
    await tester.tap(find.text('Resend email'));
    await tester.pump();

    final event = verify(() => bloc.add(captureAny())).captured.single;
    expect(event, isA<ResendVerificationEmail>());
    expect((event as ResendVerificationEmail).email, 'a@b.co');
  });

  testWidgets('a successful resend confirms it and restarts the cooldown',
      (tester) async {
    final states = StreamController<AuthState>();
    addTearDown(states.close);
    whenListen(bloc, states.stream, initialState: AuthInitial());

    await pump(tester, fromLogin: true);
    await tester.tap(find.text('Resend email'));
    await tester.pump();

    states.add(AuthVerificationEmailSent());
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('Email sent'), findsOneWidget);
    expect(find.text('Resend in 60s'), findsOneWidget);

    await tester.pump(const Duration(seconds: 61));
  });
}
