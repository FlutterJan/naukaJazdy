import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('HapticService', () {
    late List<MethodCall> platformCalls;

    setUp(() {
      platformCalls = <MethodCall>[];
      HapticService.syncEnabled(true);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        platformCalls.add(call);
        return null;
      });
    });

    tearDown(() {
      HapticService.syncEnabled(true);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    test('maps all haptic methods to expected HapticFeedback platform calls',
        () async {
      await HapticService.lightImpact();
      await HapticService.mediumImpact();
      await HapticService.heavyImpact();
      await HapticService.vibrate();
      await HapticService.selectionClick();

      expect(
        platformCalls.map((c) => (c.method, c.arguments)).toList(),
        const [
          ('HapticFeedback.vibrate', 'HapticFeedbackType.lightImpact'),
          ('HapticFeedback.vibrate', 'HapticFeedbackType.mediumImpact'),
          ('HapticFeedback.vibrate', 'HapticFeedbackType.heavyImpact'),
          ('HapticFeedback.vibrate', null),
          ('HapticFeedback.vibrate', 'HapticFeedbackType.selectionClick'),
        ],
      );
    });

    test('suppresses haptic feedback when disabled and syncs with settings',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      container.read(appSettingsProvider);
      expect(HapticService.isEnabled, isTrue);

      await container
          .read(appSettingsProvider.notifier)
          .setHapticsEnabled(false);
      expect(HapticService.isEnabled, isFalse);

      await HapticService.lightImpact();
      await HapticService.mediumImpact();
      await HapticService.heavyImpact();
      await HapticService.vibrate();
      await HapticService.selectionClick();

      expect(platformCalls, isEmpty);

      await container
          .read(appSettingsProvider.notifier)
          .setHapticsEnabled(true);
      expect(HapticService.isEnabled, isTrue);

      await HapticService.selectionClick();
      expect(platformCalls, hasLength(1));
    });
  });
}

