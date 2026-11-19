import 'package:edtech/core/services/onboarding/onboarding_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a tour is unseen until it is marked, and then stays seen', () async {
    final service = OnboardingServiceImpl();

    expect(await service.isSeen('lesson'), isFalse);
    await service.markSeen('lesson');

    expect(await service.isSeen('lesson'), isTrue);
    expect(await service.isSeen('nav_bar'), isFalse);
  });

  test('the flag survives a new instance, as after an app restart', () async {
    await OnboardingServiceImpl().markSeen('lesson');

    expect(await OnboardingServiceImpl().isSeen('lesson'), isTrue);
  });

  test('requestReplay reaches whoever listens for it', () async {
    final service = OnboardingServiceImpl();
    final replays = <void>[];
    final sub = service.onReplay.listen(replays.add);

    service.requestReplay();
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();

    expect(replays, hasLength(1));
  });

  test('reset makes every tour show again', () async {
    final service = OnboardingServiceImpl();
    await service.markSeen('lesson');
    await service.markSeen('nav_bar');

    await service.reset();

    expect(await OnboardingServiceImpl().isSeen('lesson'), isFalse);
    expect(await service.isSeen('nav_bar'), isFalse);
  });
}
