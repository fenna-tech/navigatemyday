// Unit tests for `AppVersion` and `appVersionProvider` (V-SET-15: the About
// version row). No platform channel: `PackageInfo.setMockInitialValues`.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/app_info/app_version.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../support/override_utils.dart';

void _mockPackage({String version = '1.2.3', String build = '45'}) {
  PackageInfo.setMockInitialValues(
    appName: 'NavigateMyDay',
    packageName: 'tech.fenna.navigatemyday',
    version: version,
    buildNumber: build,
    buildSignature: 'not-used',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppVersion', () {
    test('AppVersion with the same version and build is equal', () {
      const a = AppVersion(version: '1.2.3', buildNumber: '45');
      const b = AppVersion(version: '1.2.3', buildNumber: '45');
      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('AppVersion with another version or build is not equal', () {
      const a = AppVersion(version: '1.2.3', buildNumber: '45');
      expect(a, isNot(const AppVersion(version: '1.2.4', buildNumber: '45')));
      expect(a, isNot(const AppVersion(version: '1.2.3', buildNumber: '46')));
    });
  });

  group('appVersionProvider', () {
    test(
      'appVersionProvider reads version and build from PackageInfo',
      () async {
        _mockPackage();
        final container = ProviderContainer(retry: noProviderRetry);
        addTearDown(container.dispose);

        final version = await container.read(appVersionProvider.future);

        expect(version.version, '1.2.3');
        expect(version.buildNumber, '45');
      },
    );

    test('appVersionProvider keeps the build number as text', () async {
      _mockPackage(version: '2.0.0', build: '007');
      final container = ProviderContainer(retry: noProviderRetry);
      addTearDown(container.dispose);

      final version = await container.read(appVersionProvider.future);

      expect(version, const AppVersion(version: '2.0.0', buildNumber: '007'));
    });

    test(
      'appVersionProvider can be overridden with a fixed AppVersion',
      () async {
        final container = ProviderContainer(
          overrides: dedupeOverrides([
            appVersionProvider.overrideWith(
              (ref) async =>
                  const AppVersion(version: '9.9.9', buildNumber: '1'),
            ),
          ]),
          retry: noProviderRetry,
        );
        addTearDown(container.dispose);

        expect(
          await container.read(appVersionProvider.future),
          const AppVersion(version: '9.9.9', buildNumber: '1'),
        );
      },
    );
  });
}
