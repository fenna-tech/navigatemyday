import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_theme.dart';

/// Shown by the Events page in place of the event list (and of the old
/// warning banner) when calendar access is not full access (R26, D5).
///
/// [title] is optional: `writeOnly` and `denied` show only [message]. The
/// action button ([actionLabel], [onAction]) opens the permission recovery
/// flow.
///
/// When the active source is Google or Microsoft the OS permission does not
/// apply: the button reads "Connect {provider}" (or "Sign in again" after the
/// session expired) and signs in; a notice replaces [message] when the
/// session expired, the organization must approve the app, or the build has
/// no client id for the source. Apple keeps the OS-permission behavior.
class PermissionEmptyState extends ConsumerWidget {
  const PermissionEmptyState({
    super.key,
    this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String? title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    var title = this.title;
    var message = this.message;
    String? actionLabel = this.actionLabel;
    var onAction = this.onAction;

    final source = ref.watch(
      settingsNotifierProvider.select((s) => s.activeSource),
    );
    if (source != CalendarSource.apple) {
      final status = ref.watch(
        calendarAccountsProvider.select((accounts) => accounts[source]),
      );
      final provider = l10n.calendarSourceShortLabel(source);
      final failure = status?.lastFailure;
      final adminConsent =
          failure is ForbiddenFailure &&
          failure.serverCode == 'admin_consent_required';
      void connect() =>
          ref.read(calendarAccountsProvider.notifier).connect(source);
      switch (status?.connection) {
        case CalendarConnection.needsReauth:
          title = null;
          message = adminConsent
              ? l10n.calendarAdminConsent
              : l10n.calendarNeedsReauth(provider);
          actionLabel = l10n.calendarSignInAgain;
          onAction = connect;
        case CalendarConnection.notConfigured || CalendarConnection.unavailable:
          title = null;
          message = l10n.calendarPickerNotSetUp;
          actionLabel = null;
        default:
          if (adminConsent) message = l10n.calendarAdminConsent;
          actionLabel = l10n.calendarConnect(provider);
          onAction = connect;
      }
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Icon(
                CupertinoIcons.calendar,
                size: 48,
                color: palette.mutedForeground,
              ),
            ),
            const SizedBox(height: 12),
            if (title != null) ...[
              Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: palette.foreground,
                  ),
                ),
              ),
              const SizedBox(height: 4),
            ],
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: title == null ? 15 : 13,
                fontWeight: title == null ? FontWeight.w500 : FontWeight.w400,
                color: title == null
                    ? palette.foreground
                    : palette.mutedForeground,
              ),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 16),
              CupertinoButton(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                color: palette.primaryFill,
                borderRadius: BorderRadius.circular(10),
                minimumSize: const Size.square(AppSizes.minTapTarget),
                onPressed: onAction,
                child: Text(
                  actionLabel,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: palette.primaryForeground,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
