// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'groups_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Groups state on top of [groupsRepositoryProvider].
///
/// Every mutation returns the [AppFailure] or null on success (create and
/// join return a record with the new group); the UI maps
/// failures with `groupFailureMessage`. Overall sync status is in
/// [GroupsState.isSyncing] and [GroupsState.syncFailure].

@ProviderFor(GroupsNotifier)
final groupsNotifierProvider = GroupsNotifierProvider._();

/// Groups state on top of [groupsRepositoryProvider].
///
/// Every mutation returns the [AppFailure] or null on success (create and
/// join return a record with the new group); the UI maps
/// failures with `groupFailureMessage`. Overall sync status is in
/// [GroupsState.isSyncing] and [GroupsState.syncFailure].
final class GroupsNotifierProvider
    extends $NotifierProvider<GroupsNotifier, GroupsState> {
  /// Groups state on top of [groupsRepositoryProvider].
  ///
  /// Every mutation returns the [AppFailure] or null on success (create and
  /// join return a record with the new group); the UI maps
  /// failures with `groupFailureMessage`. Overall sync status is in
  /// [GroupsState.isSyncing] and [GroupsState.syncFailure].
  GroupsNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'groupsNotifierProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$groupsNotifierHash();

  @$internal
  @override
  GroupsNotifier create() => GroupsNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GroupsState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GroupsState>(value),
    );
  }
}

String _$groupsNotifierHash() => r'63618991c6d7ca274c042cc125f4d2c1d1e9c74b';

/// Groups state on top of [groupsRepositoryProvider].
///
/// Every mutation returns the [AppFailure] or null on success (create and
/// join return a record with the new group); the UI maps
/// failures with `groupFailureMessage`. Overall sync status is in
/// [GroupsState.isSyncing] and [GroupsState.syncFailure].

abstract class _$GroupsNotifier extends $Notifier<GroupsState> {
  GroupsState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<GroupsState, GroupsState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<GroupsState, GroupsState>,
              GroupsState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
