// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settings_controller_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$settingsControllerHash() =>
    r'c50a4371abc85669c8bec8740ae1d4dfd057068c';

/// Bridge to the app's [SettingsController], which stays a `ChangeNotifier`
/// until Settings migrates.
///
/// The app root overrides this with its own instance. Without an override
/// the scope owns a fresh controller and disposes it with the scope.
///
/// Watching this provider does not rebuild on settings changes; the events
/// notifier listens to the controller itself and notifies on every change.
///
/// Copied from [settingsController].
@ProviderFor(settingsController)
final settingsControllerProvider = Provider<SettingsController>.internal(
  settingsController,
  name: r'settingsControllerProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$settingsControllerHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef SettingsControllerRef = ProviderRef<SettingsController>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
