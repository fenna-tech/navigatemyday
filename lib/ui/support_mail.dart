import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/data/links/external_url_launcher.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';
import 'package:navigatemyday/ui/app_toast.dart';

/// Opens [mail] (a `mailto:` link to [ExternalLinks.supportEmail]) in the
/// user's mail app (V-SET-22, V-GR-22). When nothing can open it, an info
/// toast shows the address instead, so the user can still write to us.
Future<void> openSupportMail(
  BuildContext context,
  WidgetRef ref,
  Uri mail,
) async {
  final l10n = AppLocalizations.of(context);
  final toast = ToastController.maybeOf(context);
  final opened = await ref.read(externalUrlLauncherProvider).open(mail);
  if (!opened) {
    toast?.show(
      kind: AppStatusKind.info,
      text: l10n.supportMailUnavailable(ExternalLinks.supportEmail),
    );
  }
}
