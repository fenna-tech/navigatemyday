import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';

/// Friendly copy for a failed data-layer call (G-R40). Never shows the raw
/// server or exception text.
String groupFailureMessage(AppLocalizations l10n, AppFailure failure) =>
    switch (failure) {
      OfflineFailure() => l10n.groupsFailureOffline,
      TimeoutFailure() => l10n.groupsFailureTimeout,
      UnauthorizedFailure() => l10n.groupsFailureUnauthorized,
      ForbiddenFailure() => l10n.groupsFailureForbidden,
      NotFoundFailure() => l10n.groupsFailureNotFound,
      ConflictFailure() => l10n.groupsFailureConflict,
      GoneFailure() => l10n.groupsFailureGone,
      BadRequestFailure() => l10n.groupsFailureBadRequest,
      ServerFailure() ||
      InvalidResponseFailure() ||
      UnknownFailure() ||
      SignedOutFailure() ||
      NeedsReauthFailure() ||
      NotConfiguredFailure() ||
      CancelledFailure() => l10n.groupsFailureGeneric,
      StorageFailure() => l10n.groupsFailureStorage,
    };
