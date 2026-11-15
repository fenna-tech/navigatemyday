// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'permission_service_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$permissionServiceHash() => r'c5bd76c240d617a721a8f8e969dacfa2299f9c51';

/// The [PermissionService] for the current flavor. Kept alive for the
/// session. Tests override it with `FakePermissionService`.
///
/// Copied from [permissionService].
@ProviderFor(permissionService)
final permissionServiceProvider = Provider<PermissionService>.internal(
  permissionService,
  name: r'permissionServiceProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$permissionServiceHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef PermissionServiceRef = ProviderRef<PermissionService>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
