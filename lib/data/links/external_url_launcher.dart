import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart' as ul;

/// External web links used by the app.
abstract final class ExternalLinks {
  static final Uri privacyPolicy = Uri.parse(
    'https://www.fenna.tech/apps/navigate/privacy',
  );
}

/// Opens a URL in an external application.
abstract interface class ExternalUrlLauncher {
  /// Returns true when the URL was opened.
  Future<bool> open(Uri uri);
}

class UrlLauncherExternalUrlLauncher implements ExternalUrlLauncher {
  const UrlLauncherExternalUrlLauncher();

  @override
  Future<bool> open(Uri uri) async {
    try {
      return await ul.launchUrl(uri, mode: ul.LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}

final externalUrlLauncherProvider = Provider<ExternalUrlLauncher>(
  (ref) => const UrlLauncherExternalUrlLauncher(),
);
