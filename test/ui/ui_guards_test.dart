import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/theme/app_icons.dart';

String _stripComments(String src) => src
    .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
    .split('\n')
    .map((l) => l.replaceFirst(RegExp(r'//.*$'), ''))
    .join('\n');

List<File> _dartFiles(String dir) =>
    Directory(dir)
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();

void main() {
  final uiFiles = _dartFiles('lib/ui');

  test('lib/ui contains dart files to scan', () {
    expect(uiFiles, isNotEmpty);
  });

  group('V-GLB-3: lib/ui uses tokens only', () {
    final banned = <String, RegExp>{
      'Color(0x': RegExp(r'Color\(\s*0x'),
      'Colors.* (except transparent)': RegExp(
        r'\bColors\.(?!transparent\b)\w+',
      ),
      'EdgeInsets literal': RegExp(
        r'EdgeInsets(Directional)?\.\w+\((?:[^()]*[:,])?\s*\d',
      ),
      'BorderRadius.circular(<digit>': RegExp(r'BorderRadius\.circular\(\s*\d'),
      'fontSize: <digit>': RegExp(r'fontSize:\s*\d'),
    };
    for (final f in uiFiles) {
      test(
        '${f.path} has no hard-coded colors, spacing, radius or font size',
        () {
          final src = _stripComments(f.readAsStringSync());
          for (final e in banned.entries) {
            final m = e.value.firstMatch(src);
            expect(m, isNull, reason: '${e.key}: ${m?.group(0)}');
          }
        },
      );
    }
  });

  test('V-GLB-3: lib/ui imports nothing from features', () {
    for (final f in uiFiles) {
      expect(
        f.readAsStringSync(),
        isNot(contains('package:navigatemyday/features/')),
        reason: f.path,
      );
    }
  });

  group('D-2: announcements go through A11yAnnouncer', () {
    test('no SemanticsService or sendAnnouncement in lib outside '
        'lib/ui/a11y_announcer.dart', () {
      final offenders = <String>[];
      for (final f in _dartFiles('lib')) {
        if (f.path.endsWith('lib/ui/a11y_announcer.dart')) continue;
        final src = _stripComments(f.readAsStringSync());
        if (src.contains('SemanticsService') ||
            src.contains('sendAnnouncement')) {
          offenders.add(f.path);
        }
      }
      expect(offenders, isEmpty);
    });

    test('the announcer file is the one place that sends announcements', () {
      final src = _stripComments(
        File('lib/ui/a11y_announcer.dart').readAsStringSync(),
      );
      expect(src, contains('SemanticsService.sendAnnouncement'));
    });
  });

  group('V-GLB-10: Phosphor only', () {
    test('no CupertinoIcons in lib or test', () {
      for (final f in [..._dartFiles('lib'), ..._dartFiles('test')]) {
        if (f.path.endsWith('ui_guards_test.dart')) continue;
        expect(
          f.readAsStringSync(),
          isNot(contains('CupertinoIcons')),
          reason: f.path,
        );
      }
    });

    test('lib does not import phosphor_flutter', () {
      for (final f in _dartFiles('lib')) {
        expect(
          f.readAsStringSync(),
          isNot(contains('package:phosphor_flutter')),
          reason: f.path,
        );
      }
    });

    test('pubspec has no cupertino_icons or phosphor_flutter dependency', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, isNot(contains('cupertino_icons')));
      expect(pubspec, isNot(contains('phosphor_flutter')));
    });
  });

  group('V-PL-12: place icons', () {
    test('placeIconKeys has the 16 keys in order', () {
      expect(AppIcons.placeIconKeys, [
        'house',
        'briefcase',
        'graduation-cap',
        'barbell',
        'coffee',
        'first-aid',
        'shopping-cart',
        'tree',
        'airplane',
        'fork-knife',
        'heart',
        'star',
        'church',
        'book-open',
        'baby',
        'dog',
      ]);
    });

    test('placeIcon(null) and unknown key fall back to AppIcons.place', () {
      expect(identical(AppIcons.placeIcon(null), AppIcons.place), isTrue);
      expect(identical(AppIcons.placeIcon('nope'), AppIcons.place), isTrue);
    });

    test('every place icon has distinct regular/fill codepoints and fonts', () {
      for (final key in AppIcons.placeIconKeys) {
        final icon = AppIcons.placeIcon(key);
        expect(identical(icon, AppIcons.place), isFalse, reason: key);
        expect(icon.regular.fontFamily, 'PhosphorRegular', reason: key);
        expect(icon.fill.fontFamily, 'PhosphorFill', reason: key);
        expect(icon.regular.fontFamily, isNot(icon.fill.fontFamily));
      }
      final codes = AppIcons.placeIconKeys
          .map((k) => AppIcons.placeIcon(k).regular.codePoint)
          .toSet();
      expect(codes.length, AppIcons.placeIconKeys.length);
    });
  });
}
