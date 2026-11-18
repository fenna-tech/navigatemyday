import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/links/deep_link_providers.dart';
import 'package:navigatemyday/data/links/join_link.dart';

String? _code(String url) => JoinLinks.codeFromUri(Uri.parse(url));

void main() {
  group('JoinLinks.inviteUrl', () {
    test('uppercases the code into the https invite URL', () {
      expect(
        JoinLinks.inviteUrl('abc123').toString(),
        'https://fenna.tech/join/ABC123',
      );
    });
  });

  group('JoinLinks.codeFromUri', () {
    test('accepts the https invite URL', () {
      expect(_code('https://fenna.tech/join/ABC123'), 'ABC123');
    });

    test('uppercases a lowercase code', () {
      expect(_code('https://fenna.tech/join/abc123'), 'ABC123');
    });

    test('compares the host case-insensitively', () {
      expect(_code('https://FENNA.Tech/join/ABC123'), 'ABC123');
    });

    test('accepts a trailing slash', () {
      expect(_code('https://fenna.tech/join/ABC123/'), 'ABC123');
    });

    test('ignores query and fragment', () {
      expect(_code('https://fenna.tech/join/ABC123?utm=x#top'), 'ABC123');
    });

    test('accepts the legacy custom scheme', () {
      expect(_code('navigatemyday://join/abc123'), 'ABC123');
    });

    test('accepts codes of length 4 and 12', () {
      expect(_code('https://fenna.tech/join/ABCD'), 'ABCD');
      expect(_code('https://fenna.tech/join/ABCDEFGHIJKL'), 'ABCDEFGHIJKL');
    });

    for (final bad in <String>[
      'http://fenna.tech/join/ABC123',
      'https://www.fenna.tech/join/ABC123',
      'https://evil.com/join/ABC123',
      'https://fenna.tech/joins/ABC123',
      'https://fenna.tech/join/',
      'https://fenna.tech/join',
      'https://fenna.tech/join/ABC123/extra',
      'https://fenna.tech/x/join/ABC123',
      'https://fenna.tech/join/ABC',
      'https://fenna.tech/join/ABCDEFGHIJKLM',
      'https://fenna.tech/join/ABC-123',
      'https://fenna.tech/join/ABC_12',
      'navigatemyday://other/ABC123',
      'navigatemyday://join/',
      'mailto:a@b.c',
      'https://fenna.tech:8443/join/ABC123',
      'https://u@fenna.tech/join/ABC123',
      'navigatemyday://u@join/ABC123',
    ]) {
      test('rejects $bad', () {
        expect(_code(bad), isNull);
      });
    }
  });

  group('JoinLinks.codeFromText', () {
    test('reads the code from an invite URL', () {
      expect(
        JoinLinks.codeFromText('https://fenna.tech/join/abc123'),
        'ABC123',
      );
    });

    test('accepts a bare code with surrounding whitespace', () {
      expect(JoinLinks.codeFromText('  xk92p4 \n'), 'XK92P4');
    });

    test('returns null for junk', () {
      expect(JoinLinks.codeFromText('hello world'), isNull);
      expect(JoinLinks.codeFromText('https://evil.com/join/ABC123'), isNull);
      expect(JoinLinks.codeFromText('abc'), isNull);
      expect(JoinLinks.codeFromText(''), isNull);
      expect(JoinLinks.codeFromText('   '), isNull);
    });
  });

  group('PendingJoinCodeNotifier', () {
    test('offer then consume returns the code, a second consume is null', () {
      final c = ProviderContainer(retry: noProviderRetry);
      addTearDown(c.dispose);
      final n = c.read(pendingJoinCodeProvider.notifier);
      expect(c.read(pendingJoinCodeProvider), isNull);
      n.offer('ABC123');
      expect(c.read(pendingJoinCodeProvider), 'ABC123');
      expect(n.consume(), 'ABC123');
      expect(c.read(pendingJoinCodeProvider), isNull);
      expect(n.consume(), isNull);
    });

    test('a later offer replaces an unapplied code', () {
      final c = ProviderContainer(retry: noProviderRetry);
      addTearDown(c.dispose);
      final n = c.read(pendingJoinCodeProvider.notifier);
      n.offer('AAAA11');
      n.offer('BBBB22');
      expect(n.consume(), 'BBBB22');
    });
  });
}
