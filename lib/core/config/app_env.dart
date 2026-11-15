/// Runtime configuration profile, set via `APP_FLAVOR` in `env/<name>.json`. Not a native build flavor: all profiles share one bundle/application ID.
enum AppFlavor {
  dev,
  prod,
  demo;

  /// Parses an `APP_FLAVOR` value. Unknown or empty values fall back to [dev].
  static AppFlavor parse(String? value) {
    for (final flavor in AppFlavor.values) {
      if (flavor.name == value) return flavor;
    }
    return AppFlavor.dev;
  }
}

/// Environment variables and compile-time configuration for the application.
abstract final class AppEnv {
  static const String _flavorRaw = String.fromEnvironment(
    'APP_FLAVOR',
    defaultValue: 'dev',
  );

  static AppFlavor get flavor => AppFlavor.parse(_flavorRaw);

  static const String googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
    defaultValue: '',
  );

  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '',
  );

  static const String googleMapsApiKey = String.fromEnvironment(
    'GOOGLE_MAPS_API_KEY',
    defaultValue: '',
  );

  /// Places API (New) key for address autocomplete. Empty disables
  /// suggestions (manual entry only). Restricted in Google Cloud to this
  /// app and to Places API (New); see `docs/integrations/google-places.md`.
  static const String googlePlacesApiKey = String.fromEnvironment(
    'GOOGLE_PLACES_API_KEY',
    defaultValue: '',
  );

  static const String msalClientId = String.fromEnvironment(
    'MSAL_CLIENT_ID',
    defaultValue: '',
  );

  static const String msalTenantId = String.fromEnvironment(
    'MSAL_TENANT_ID',
    defaultValue: '',
  );

  static const String nmdApiBaseUrl = String.fromEnvironment(
    'NMD_API_BASE_URL',
    defaultValue: 'https://fenna.tech/api/nmd',
  );

  static bool get hasGoogleCredentials =>
      googleIosClientId.isNotEmpty || googleWebClientId.isNotEmpty;

  static bool get hasGooglePlacesKey => googlePlacesApiKey.trim().isNotEmpty;

  static bool get hasMicrosoftCredentials => msalClientId.isNotEmpty;
}
