// Unit tests for `UrlLauncherExternalUrlLauncher` and `ExternalLinks`
// (V-SET-15: Privacy opens the exact URL in the external browser).
//
// `url_launcher_platform_interface` is not a direct dependency, so the plugin
// is faked at its method channel (`plugins.flutter.io/url_launcher`), which is
// what the default platform instance uses in a unit test.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/links/external_url_launcher.dart';

const MethodChannel _channel = MethodChannel('plugins.flutter.io/url_launcher');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final calls = <MethodCall>[];

  void mockLauncher(Future<Object?> Function(MethodCall call) handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) {
          calls.add(call);
          return handler(call);
        });
  }

  setUp(calls.clear);

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  });

  group('ExternalLinks', () {
    test('privacyPolicy is exactly the decided privacy page URL', () {
      expect(
        ExternalLinks.privacyPolicy.toString(),
        'https://www.fenna.tech/apps/navigate/privacy',
      );
    });
  });

  group('UrlLauncherExternalUrlLauncher', () {
    test('open launches the URL in the external browser, not in-app', () async {
      mockLauncher((_) async => true);

      final opened = await const UrlLauncherExternalUrlLauncher().open(
        ExternalLinks.privacyPolicy,
      );

      expect(opened, isTrue);
      expect(calls, hasLength(1));
      expect(calls.single.method, 'launch');
      final args = calls.single.arguments as Map<Object?, Object?>;
      expect(args['url'], 'https://www.fenna.tech/apps/navigate/privacy');
      expect(args['useSafariVC'], isFalse);
      expect(args['useWebView'], isFalse);
    });

    test(
      'open returns false when the platform could not open the URL',
      () async {
        mockLauncher((_) async => false);

        final opened = await const UrlLauncherExternalUrlLauncher().open(
          ExternalLinks.privacyPolicy,
        );

        expect(opened, isFalse);
      },
    );

    test(
      'open returns false instead of throwing when the plugin fails',
      () async {
        mockLauncher(
          (_) async => throw PlatformException(code: 'ACTIVITY_NOT_FOUND'),
        );

        final opened = await const UrlLauncherExternalUrlLauncher().open(
          ExternalLinks.privacyPolicy,
        );

        expect(opened, isFalse);
      },
    );

    test(
      'externalUrlLauncherProvider defaults to the url_launcher launcher',
      () {
        final container = ProviderContainer(retry: noProviderRetry);
        addTearDown(container.dispose);

        expect(
          container.read(externalUrlLauncherProvider),
          isA<UrlLauncherExternalUrlLauncher>(),
        );
      },
    );
  });
}
