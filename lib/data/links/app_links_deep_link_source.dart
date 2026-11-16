import 'package:app_links/app_links.dart';

import 'deep_link_source.dart';

/// [DeepLinkSource] backed by the `app_links` plugin (universal links, App
/// Links and the legacy custom scheme).
///
/// `AppLinks.uriLinkStream` already emits the launch link first and the
/// later links after it, and the plugin does not send the launch link again
/// on a new subscription (app_links 7.x changelog). So the stream is passed
/// through as is; adding `getInitialLink()` would handle the launch link
/// twice.
///
/// Imports a plugin, so it is wired in `main()` and never from a provider
/// file (see `build.yaml`).
class AppLinksDeepLinkSource implements DeepLinkSource {
  AppLinksDeepLinkSource({AppLinks? appLinks})
    : _appLinks = appLinks ?? AppLinks();

  final AppLinks _appLinks;

  @override
  Stream<Uri> get links => _appLinks.uriLinkStream;
}
