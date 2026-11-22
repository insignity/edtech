import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:edtech/core/api/api_client.dart';
import 'package:edtech/core/api/interceptors/http_log_interceptor.dart';
import 'package:edtech/core/api/rate_limit.dart';
import 'package:edtech/core/services/permissions/app_settings_opener.dart';
import 'package:edtech/core/services/theme/theme_service.dart';
import 'package:edtech/core/sl/injection.dart';
import 'package:edtech/features/auth/ui/bloc/auth_bloc.dart';
import 'package:edtech/features/profile/data/profile_api.dart';
import 'package:edtech/features/profile/data/profile_repository.dart';
import 'package:edtech/features/profile/data/services/avatar_picker.dart';
import 'package:edtech/features/profile/models/user_model.dart';
import 'package:edtech/features/profile/ui/bloc/profile_bloc.dart';
import 'package:edtech/features/profile/ui/pages/profile_page.dart';
import 'package:edtech/features/profile/ui/widgets/profile_avatar.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

class _MockRepository extends Mock implements ProfileRepository {}

class _MockProfileBloc extends MockBloc<ProfileEvent, ProfileState>
    implements ProfileBloc {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockImagePicker extends Mock implements ImagePicker {}

class _FakeSettings implements AppSettingsOpener {
  int opened = 0;

  @override
  Future<void> open() async => opened++;
}

class _FakePicker implements AvatarPicker {
  String? result = '/tmp/chosen.jpg';
  Object? error;
  int calls = 0;

  @override
  Future<String?> pick() async {
    calls++;
    if (error != null) throw error!;
    return result;
  }
}

UserModel _user({String? first = 'Alex', String? phone}) => UserModel(
  id: 1,
  email: 'alex@example.com',
  firstName: first,
  lastName: 'Example',
  phone: phone,
);

/// Captures what a Dio request actually puts on the wire.
class _WireAdapter implements HttpClientAdapter {
  RequestOptions? seen;
  String body = '';

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    seen = options;
    final bytes = <int>[];
    if (requestStream != null) {
      await for (final chunk in requestStream) {
        bytes.addAll(chunk);
      }
    }
    body = latin1.decode(bytes);
    return ResponseBody.fromString(
      '{"id":1,"email":"a@b.co"}',
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late Directory tmp;

  setUpAll(() {
    registerFallbackValue(Uri());
    registerFallbackValue(FetchProfile());
    registerFallbackValue(ImageSource.gallery);
  });

  setUp(() => tmp = Directory.systemTemp.createTempSync('avatar_test'));
  tearDown(() => tmp.deleteSync(recursive: true));

  File photo(String name, {List<int> bytes = const [1, 2, 3, 4, 5]}) =>
      File('${tmp.path}/$name')..writeAsBytesSync(bytes);

  group('ProfileApi.updateAvatar', () {
    Future<FormData> sentForm(String path) async {
      final client = _MockApiClient();
      when(() => client.patch(any(), data: any(named: 'data'))).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: '/profile/'),
          statusCode: 200,
          data: {'id': 1, 'email': 'a@b.co', 'avatar_url': 'https://x/a.jpg'},
        ),
      );

      final user = await ProfileApi(client).updateAvatar(path);
      expect(user.avatarUrl, 'https://x/a.jpg');

      final captured = verify(
        () => client.patch('/profile/', data: captureAny(named: 'data')),
      ).captured.single;
      return captured as FormData;
    }

    test(
      'patches /profile/ with the file in the `avatar` field only',
      () async {
        final form = await sentForm(photo('me.jpg').path);

        expect(form.fields, isEmpty, reason: 'nothing else is changed');
        expect(form.files, hasLength(1));
        final entry = form.files.single;
        expect(entry.key, 'avatar');
        expect(entry.value.filename, 'avatar.jpg');
        expect(entry.value.contentType.toString(), 'image/jpeg');
        expect(entry.value.length, 5);
      },
    );

    test('a png keeps its type', () async {
      final form = await sentForm(photo('me.PNG').path);

      expect(form.files.single.value.filename, 'avatar.png');
      expect(form.files.single.value.contentType.toString(), 'image/png');
    });
  });

  group('on the wire', () {
    test(
      'goes out as multipart, with the file, and is logged without its bytes',
      () async {
        final logs = <String>[];
        final original = debugPrint;
        debugPrint = (message, {wrapWidth}) => logs.add(message ?? '');
        addTearDown(() => debugPrint = original);

        final adapter = _WireAdapter();
        final dio =
            Dio(
                BaseOptions(
                  baseUrl: 'https://api.example.com',
                  // The app sets this for every request; an upload must override it.
                  headers: {'Content-Type': 'application/json'},
                ),
              )
              ..httpClientAdapter = adapter
              ..interceptors.add(HttpLogInterceptor());

        final form = FormData.fromMap({
          'avatar': await MultipartFile.fromFile(
            photo('me.jpg', bytes: utf8.encode('SECRET-PIXELS')).path,
            filename: 'avatar.jpg',
            contentType: DioMediaType('image', 'jpeg'),
          ),
        });
        await dio.patch('/profile/', data: form);

        expect(adapter.seen!.method, 'PATCH');
        expect(
          adapter.seen!.headers['content-type'],
          startsWith('multipart/form-data; boundary='),
        );
        expect(adapter.body, contains('name="avatar"; filename="avatar.jpg"'));
        expect(adapter.body, contains('SECRET-PIXELS'));

        final printed = logs.join('\n');
        expect(printed, contains('PATCH /profile/'));
        expect(printed, contains('avatar=avatar.jpg (13 bytes)'));
        expect(printed, isNot(contains('SECRET-PIXELS')));
      },
    );
  });

  group('ProfileBloc upload', () {
    late _MockRepository repository;

    setUp(() => repository = _MockRepository());

    blocTest<ProfileBloc, ProfileState>(
      'shows the upload as it happens, then the updated profile',
      build: () {
        when(() => repository.updateAvatar(any())).thenAnswer(
          (_) async => UserModel(
            id: 1,
            email: 'a@b.co',
            avatarUrl: 'https://cdn.example.com/new.jpg',
          ),
        );
        return ProfileBloc(repository);
      },
      seed: () => ProfileLoaded(_user()),
      act: (bloc) => bloc.add(UploadAvatar('/tmp/a.jpg')),
      expect: () => [
        isA<ProfileLoaded>().having(
          (s) => s.avatarUploading,
          'uploading',
          true,
        ),
        isA<ProfileLoaded>()
            .having((s) => s.avatarUploading, 'uploading', false)
            .having((s) => s.avatarError, 'error', isNull)
            .having(
              (s) => s.user.avatarImageUrl,
              'avatar',
              'https://cdn.example.com/new.jpg',
            ),
      ],
      verify: (_) =>
          verify(() => repository.updateAvatar('/tmp/a.jpg')).called(1),
    );

    Future<void> failsWith(
      Object error,
      String message, {
      Matcher? matches,
    }) async {
      when(() => repository.updateAvatar(any())).thenThrow(error);
      final bloc = ProfileBloc(repository)..emit(ProfileLoaded(_user()));
      addTearDown(bloc.close);

      bloc.add(UploadAvatar('/tmp/a.jpg'));
      await bloc.stream.firstWhere(
        (s) => s is ProfileLoaded && !s.avatarUploading,
      );

      final state = bloc.state as ProfileLoaded;
      expect(state.user.firstName, 'Alex', reason: 'the profile is kept');
      expect(state.avatarError, matches ?? message);
    }

    test('a too-large photo gets its own wording', () async {
      await failsWith(
        ApiException('Error 413', statusCode: 413),
        'That photo is too large. Try a smaller one.',
      );
    });

    test('an unsupported file type gets its own wording', () async {
      await failsWith(
        ApiException('Error 415', statusCode: 415),
        "That kind of file isn't supported. Pick a regular photo.",
      );
    });

    test("the server's own words are shown for a 400", () async {
      await failsWith(
        ApiException(
          'Error 400',
          statusCode: 400,
          fieldErrors: const {'avatar': 'Upload a valid image.'},
        ),
        'Upload a valid image.',
      );
    });

    test('no connection says so', () async {
      await failsWith(
        ApiException('timeout'),
        'No answer from the server. Check your connection and try again.',
      );
    });

    test('a rate limit passes its own message through', () async {
      await failsWith(
        const RateLimitException(Duration(seconds: 30)),
        '',
        matches: contains('Too many requests'),
      );
    });

    test('anything else gets a plain sentence, never a dump', () async {
      await failsWith(
        Exception('boom'),
        "Couldn't update your photo. Please try again.",
      );
    });

    blocTest<ProfileBloc, ProfileState>(
      'is ignored when no profile is loaded yet',
      build: () => ProfileBloc(repository),
      act: (bloc) => bloc.add(UploadAvatar('/tmp/a.jpg')),
      expect: () => <ProfileState>[],
      verify: (_) => verifyNever(() => repository.updateAvatar(any())),
    );

    blocTest<ProfileBloc, ProfileState>(
      'a second upload while one is in flight is dropped',
      build: () => ProfileBloc(repository),
      seed: () => ProfileLoaded(_user(), avatarUploading: true),
      act: (bloc) => bloc.add(UploadAvatar('/tmp/b.jpg')),
      expect: () => <ProfileState>[],
      verify: (_) => verifyNever(() => repository.updateAvatar(any())),
    );
  });

  group('ProfileAvatar editing', () {
    Widget app(ProfileAvatar avatar) => MaterialApp(
      home: Scaffold(body: Center(child: avatar)),
    );

    testWidgets('without onEdit there is no badge and no tap target', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(const ProfileAvatar(imageUrl: null, initials: 'AE')),
      );

      expect(find.byKey(const Key('avatar_edit_badge')), findsNothing);
    });

    testWidgets('the badge and the picture both open the picker', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(
        app(
          ProfileAvatar(imageUrl: null, initials: 'AE', onEdit: () => taps++),
        ),
      );

      await tester.tap(find.byKey(const Key('avatar_edit_badge')));
      await tester.tap(find.byKey(const Key('avatar_initials')));

      expect(taps, 2);
      expect(find.bySemanticsLabel(RegExp('Change photo')), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('while uploading it is dimmed and cannot be tapped again', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        app(
          ProfileAvatar(
            imageUrl: null,
            initials: 'AE',
            uploading: true,
            onEdit: () => taps++,
          ),
        ),
      );

      expect(find.byKey(const Key('avatar_uploading')), findsOneWidget);
      await tester.tap(find.byKey(const Key('avatar_edit_badge')));
      expect(taps, 0);
    });
  });

  group('GalleryAvatarPicker', () {
    late _MockImagePicker imagePicker;

    setUp(() => imagePicker = _MockImagePicker());

    void stubPick(Future<XFile?> Function() answer) {
      when(
        () => imagePicker.pickImage(
          source: any(named: 'source'),
          maxWidth: any(named: 'maxWidth'),
          maxHeight: any(named: 'maxHeight'),
          imageQuality: any(named: 'imageQuality'),
          requestFullMetadata: any(named: 'requestFullMetadata'),
        ),
      ).thenAnswer((_) => answer());
    }

    test(
      'returns the chosen path, downsized, without asking for metadata',
      () async {
        stubPick(() async => XFile('/tmp/chosen.jpg'));

        final path = await GalleryAvatarPicker(imagePicker).pick();

        expect(path, '/tmp/chosen.jpg');
        verify(
          () => imagePicker.pickImage(
            source: ImageSource.gallery,
            maxWidth: GalleryAvatarPicker.maxSide,
            maxHeight: GalleryAvatarPicker.maxSide,
            imageQuality: GalleryAvatarPicker.quality,
            // This is what stops iOS asking for full Photos access.
            requestFullMetadata: false,
          ),
        ).called(1);
      },
    );

    test('backing out of the picker is not an error', () async {
      stubPick(() async => null);

      expect(await GalleryAvatarPicker(imagePicker).pick(), isNull);
    });

    test(
      'a refused photo permission becomes PhotoAccessDeniedException',
      () async {
        stubPick(
          () async => throw PlatformException(code: 'photo_access_denied'),
        );

        await expectLater(
          GalleryAvatarPicker(imagePicker).pick(),
          throwsA(isA<PhotoAccessDeniedException>()),
        );
      },
    );

    test('any other platform failure is passed on unchanged', () async {
      stubPick(() async => throw PlatformException(code: 'already_active'));

      await expectLater(
        GalleryAvatarPicker(imagePicker).pick(),
        throwsA(
          isA<PlatformException>().having(
            (e) => e.code,
            'code',
            'already_active',
          ),
        ),
      );
    });
  });

  group('ProfilePage', () {
    late _MockProfileBloc profileBloc;
    late _MockAuthBloc authBloc;
    late _FakePicker picker;
    late _FakeSettings settings;

    setUp(() {
      profileBloc = _MockProfileBloc();
      authBloc = _MockAuthBloc();
      picker = _FakePicker();
      settings = _FakeSettings();
      whenListen(
        authBloc,
        const Stream<AuthState>.empty(),
        initialState: AuthInitial(),
      );
      sl
        ..registerSingleton<AvatarPicker>(picker)
        ..registerSingleton<AppSettingsOpener>(settings)
        ..registerSingleton<ThemeService>(ThemeService());
    });
    tearDown(() => sl.reset());

    Future<void> pumpPage(
      WidgetTester tester,
      ProfileState initial, {
      Stream<ProfileState>? later,
    }) async {
      whenListen(
        profileBloc,
        later ?? const Stream<ProfileState>.empty(),
        initialState: initial,
      );
      tester.view
        ..physicalSize = const Size(390, 1400)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<ProfileBloc>.value(value: profileBloc),
              BlocProvider<AuthBloc>.value(value: authBloc),
            ],
            child: const ProfilePage(),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('shows who you are, no City, and the three groups', (
      tester,
    ) async {
      await pumpPage(tester, ProfileLoaded(_user()));

      expect(find.text('Alex Example'), findsOneWidget);
      expect(find.text('alex@example.com'), findsNWidgets(2));
      expect(find.text('Not provided'), findsOneWidget);
      expect(find.text('ACCOUNT'), findsOneWidget);
      expect(find.text('APPEARANCE'), findsOneWidget);
      expect(find.text('HELP'), findsOneWidget);
      expect(find.text('City'), findsNothing);
      expect(find.text('Log out'), findsOneWidget);
    });

    testWidgets('with no name the email is the title, shown once up top', (
      tester,
    ) async {
      await pumpPage(
        tester,
        ProfileLoaded(UserModel(id: 1, email: 'solo@example.com')),
      );

      // Title + the Account row.
      expect(find.text('solo@example.com'), findsNWidgets(2));
      expect(find.byKey(const Key('avatar_initials')), findsOneWidget);
    });

    testWidgets('tapping the avatar sends the chosen photo', (tester) async {
      await pumpPage(tester, ProfileLoaded(_user()));

      await tester.tap(find.byKey(const Key('avatar_edit_badge')));
      await tester.pump();

      expect(picker.calls, 1);
      final sent = verify(() => profileBloc.add(captureAny())).captured;
      final upload = sent.whereType<UploadAvatar>().single;
      expect(upload.path, '/tmp/chosen.jpg');
    });

    testWidgets('closing the picker changes nothing', (tester) async {
      picker.result = null;
      await pumpPage(tester, ProfileLoaded(_user()));

      await tester.tap(find.byKey(const Key('avatar_edit_badge')));
      await tester.pump();

      final sent = verify(() => profileBloc.add(captureAny())).captured;
      expect(sent.whereType<UploadAvatar>(), isEmpty);
    });

    testWidgets('a picker that fails says so instead of crashing', (
      tester,
    ) async {
      picker.error = Exception('photos unavailable');
      await pumpPage(tester, ProfileLoaded(_user()));

      await tester.tap(find.byKey(const Key('avatar_edit_badge')));
      await tester.pump();
      await tester.pump();

      expect(find.text("Couldn't open your photos."), findsOneWidget);
    });

    testWidgets('with photo access off it asks for it and offers Settings', (
      tester,
    ) async {
      picker.error = const PhotoAccessDeniedException();
      await pumpPage(tester, ProfileLoaded(_user()));

      await tester.tap(find.byKey(const Key('avatar_edit_badge')));
      await tester.pump();
      await tester.pump();

      expect(
        find.text(
          'Allow access to your photos in Settings to choose a picture.',
        ),
        findsOneWidget,
      );
      // Not mistaken for the generic failure, and nothing was uploaded.
      expect(find.text("Couldn't open your photos."), findsNothing);
      final sent = verify(() => profileBloc.add(captureAny())).captured;
      expect(sent.whereType<UploadAvatar>(), isEmpty);

      expect(settings.opened, 0);
      // Let the snack bar finish sliding in before pressing its button.
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Open Settings'));
      await tester.pump();

      expect(settings.opened, 1);
    });

    testWidgets('an upload shows progress, then confirms', (tester) async {
      final states = StreamController<ProfileState>();
      addTearDown(states.close);
      await pumpPage(tester, ProfileLoaded(_user()), later: states.stream);

      states.add(ProfileLoaded(_user(), avatarUploading: true));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('avatar_uploading')), findsOneWidget);

      states.add(ProfileLoaded(_user()));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('avatar_uploading')), findsNothing);
      expect(find.text('Photo updated.'), findsOneWidget);
    });

    testWidgets('a failed upload shows the reason, not "updated"', (
      tester,
    ) async {
      final states = StreamController<ProfileState>();
      addTearDown(states.close);
      await pumpPage(tester, ProfileLoaded(_user()), later: states.stream);

      states.add(ProfileLoaded(_user(), avatarUploading: true));
      await tester.pump();
      states.add(
        ProfileLoaded(_user(), avatarError: 'That photo is too large.'),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('That photo is too large.'), findsOneWidget);
      expect(find.text('Photo updated.'), findsNothing);
    });
  });
}
