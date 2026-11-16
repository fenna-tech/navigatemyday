// groupFailureMessage keeps the exact copy of the former GroupStrings.failure.
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/features/groups/group_failure_message.dart';

import '../../fixtures/announce_fixtures.dart';

const _generic = 'Something went wrong on our end. Try again in a moment.';

void main() {
  final l10n = fxL10n();
  final cases = <String, (AppFailure, String)>{
    'OfflineFailure': (
      const AppFailure.offline(),
      "You're offline. Check your connection and try again.",
    ),
    'TimeoutFailure': (
      const AppFailure.timeout(),
      'The server took too long to respond. Try again.',
    ),
    'UnauthorizedFailure': (
      const AppFailure.unauthorized(),
      'You no longer have access to this group.',
    ),
    'ForbiddenFailure': (
      const AppFailure.forbidden(),
      "You don't have permission to do that.",
    ),
    'NotFoundFailure': (
      const AppFailure.notFound(),
      'This group or item no longer exists.',
    ),
    'ConflictFailure': (
      const AppFailure.conflict(),
      'This was changed somewhere else. Refresh and try again.',
    ),
    'GoneFailure': (
      const AppFailure.gone(),
      'Your groups are out of date. Pull down to refresh.',
    ),
    'BadRequestFailure': (
      const AppFailure.badRequest(),
      "Something about that didn't look right. Check it and try again.",
    ),
    'ServerFailure': (const AppFailure.server(), _generic),
    'InvalidResponseFailure': (const AppFailure.invalidResponse(), _generic),
    'UnknownFailure': (const AppFailure.unknown(), _generic),
    'SignedOutFailure': (const AppFailure.signedOut(), _generic),
    'NeedsReauthFailure': (const AppFailure.needsReauth(), _generic),
    'NotConfiguredFailure': (const AppFailure.notConfigured(), _generic),
    'CancelledFailure': (const AppFailure.cancelled(), _generic),
    'StorageFailure': (
      const AppFailure.storage(),
      "Couldn't read secure storage on this device.",
    ),
  };

  for (final entry in cases.entries) {
    test('groupFailureMessage for ${entry.key} returns the legacy text', () {
      expect(groupFailureMessage(l10n, entry.value.$1), entry.value.$2);
    });
  }
}
