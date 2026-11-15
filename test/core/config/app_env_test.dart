import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/config/app_env.dart';

void main() {
  group('AppFlavor.parse', () {
    test('parses each known flavor name', () {
      expect(AppFlavor.parse('dev'), AppFlavor.dev);
      expect(AppFlavor.parse('beta'), AppFlavor.beta);
      expect(AppFlavor.parse('prod'), AppFlavor.prod);
      expect(AppFlavor.parse('demo'), AppFlavor.demo);
    });

    test('falls back to dev for null, empty, or unknown values', () {
      expect(AppFlavor.parse(null), AppFlavor.dev);
      expect(AppFlavor.parse(''), AppFlavor.dev);
      expect(AppFlavor.parse('staging'), AppFlavor.dev);
      expect(AppFlavor.parse('PROD'), AppFlavor.dev);
    });
  });

  test('AppEnv.flavor defaults to dev when APP_FLAVOR is not defined', () {
    expect(AppEnv.flavor, AppFlavor.dev);
  });
}
