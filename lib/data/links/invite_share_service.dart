import 'dart:ui' show Rect;

import 'package:riverpod/riverpod.dart';
import 'package:share_plus/share_plus.dart';

/// Opens the system share sheet for a group invite.
abstract interface class InviteShareService {
  Future<void> shareInvite({
    required String text,
    required String subject,
    Rect? origin,
  });
}

/// [InviteShareService] backed by share_plus.
class SharePlusInviteShareService implements InviteShareService {
  const SharePlusInviteShareService();

  @override
  Future<void> shareInvite({
    required String text,
    required String subject,
    Rect? origin,
  }) async {
    await SharePlus.instance.share(
      ShareParams(text: text, subject: subject, sharePositionOrigin: origin),
    );
  }
}

/// The invite share service. Tests override it with a fake. Hand-written, not
/// generated (see `build.yaml`).
final inviteShareServiceProvider = Provider<InviteShareService>(
  (ref) => const SharePlusInviteShareService(),
);
