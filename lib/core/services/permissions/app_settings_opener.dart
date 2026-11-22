import 'package:permission_handler/permission_handler.dart';

/// Takes the learner to this app's page in the system Settings, where a denied
/// permission can be switched back on.
abstract class AppSettingsOpener {
  Future<void> open();
}

class SystemAppSettingsOpener implements AppSettingsOpener {
  @override
  Future<void> open() async {
    await openAppSettings();
  }
}
