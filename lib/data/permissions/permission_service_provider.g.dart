// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'permission_service_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The [PermissionService] for the current flavor. Kept alive for the
/// session. Tests override it with `FakePermissionService`.

@ProviderFor(permissionService)
final permissionServiceProvider = PermissionServiceProvider._();

/// The [PermissionService] for the current flavor. Kept alive for the
/// session. Tests override it with `FakePermissionService`.

final class PermissionServiceProvider
    extends
        $FunctionalProvider<
          PermissionService,
          PermissionService,
          PermissionService
        >
    with $Provider<PermissionService> {
  /// The [PermissionService] for the current flavor. Kept alive for the
  /// session. Tests override it with `FakePermissionService`.
  PermissionServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'permissionServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$permissionServiceHash();

  @$internal
  @override
  $ProviderElement<PermissionService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PermissionService create(Ref ref) {
    return permissionService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PermissionService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PermissionService>(value),
    );
  }
}

String _$permissionServiceHash() => r'366a3707e25f99275208fbe7b220a239968c059a';
