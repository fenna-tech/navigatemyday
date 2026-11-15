/// Environment variables and compile-time configuration for the application.
abstract final class AppEnv {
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

  static bool get hasMicrosoftCredentials => msalClientId.isNotEmpty;
}
