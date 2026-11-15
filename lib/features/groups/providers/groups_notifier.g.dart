// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'groups_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$groupsNotifierHash() => r'c875e5c80087064da643fec2f09d0bafb93b42b2';

/// Groups state on top of [groupsRepositoryProvider].
///
/// Every mutation returns the [AppFailure] or null on success (create and
/// join return a record with the new group); the UI maps
/// failures with `GroupStrings.failure`. Overall sync status is in
/// [GroupsState.isSyncing] and [GroupsState.syncFailure].
///
/// Copied from [GroupsNotifier].
@ProviderFor(GroupsNotifier)
final groupsNotifierProvider =
    NotifierProvider<GroupsNotifier, GroupsState>.internal(
      GroupsNotifier.new,
      name: r'groupsNotifierProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$groupsNotifierHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$GroupsNotifier = Notifier<GroupsState>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
