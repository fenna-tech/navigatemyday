// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'permission_status_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$permissionStatusNotifierHash() =>
    r'29ff14eb3730c4a99bd2eef898f406d1ea979481';

/// The OS permission statuses from [permissionServiceProvider].
///
/// Loading until the first read. Re-reads whenever the service emits on
/// `changes` and when [onAppResumed] runs (S-R37). Widgets read it with
/// `ref.watch(permissionStatusNotifierProvider)`; the request methods go
/// through `.notifier`.
///
/// Copied from [PermissionStatusNotifier].
@ProviderFor(PermissionStatusNotifier)
final permissionStatusNotifierProvider =
    AsyncNotifierProvider<
      PermissionStatusNotifier,
      PermissionStatuses
    >.internal(
      PermissionStatusNotifier.new,
      name: r'permissionStatusNotifierProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$permissionStatusNotifierHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$PermissionStatusNotifier = AsyncNotifier<PermissionStatuses>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
