// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'permission_status_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The OS permission statuses from [permissionServiceProvider].
///
/// Loading until the first read. Re-reads whenever the service emits on
/// `changes` and when [onAppResumed] runs (S-R37). Widgets read it with
/// `ref.watch(permissionStatusNotifierProvider)`; the request methods go
/// through `.notifier`.

@ProviderFor(PermissionStatusNotifier)
final permissionStatusProvider = PermissionStatusNotifierProvider._();

/// The OS permission statuses from [permissionServiceProvider].
///
/// Loading until the first read. Re-reads whenever the service emits on
/// `changes` and when [onAppResumed] runs (S-R37). Widgets read it with
/// `ref.watch(permissionStatusNotifierProvider)`; the request methods go
/// through `.notifier`.
final class PermissionStatusNotifierProvider
    extends
        $AsyncNotifierProvider<PermissionStatusNotifier, PermissionStatuses> {
  /// The OS permission statuses from [permissionServiceProvider].
  ///
  /// Loading until the first read. Re-reads whenever the service emits on
  /// `changes` and when [onAppResumed] runs (S-R37). Widgets read it with
  /// `ref.watch(permissionStatusNotifierProvider)`; the request methods go
  /// through `.notifier`.
  PermissionStatusNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'permissionStatusProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$permissionStatusNotifierHash();

  @$internal
  @override
  PermissionStatusNotifier create() => PermissionStatusNotifier();
}

String _$permissionStatusNotifierHash() =>
    r'29ff14eb3730c4a99bd2eef898f406d1ea979481';

/// The OS permission statuses from [permissionServiceProvider].
///
/// Loading until the first read. Re-reads whenever the service emits on
/// `changes` and when [onAppResumed] runs (S-R37). Widgets read it with
/// `ref.watch(permissionStatusNotifierProvider)`; the request methods go
/// through `.notifier`.

abstract class _$PermissionStatusNotifier
    extends $AsyncNotifier<PermissionStatuses> {
  FutureOr<PermissionStatuses> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<PermissionStatuses>, PermissionStatuses>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<PermissionStatuses>, PermissionStatuses>,
              AsyncValue<PermissionStatuses>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
