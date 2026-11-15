// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'groups_repository_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$groupsRepositoryHash() => r'28011ee7f47b4b4bc1c7dc57ebae88b7d605d4af';

/// The groups data source for the current flavor. Kept alive for the session:
/// it holds the in-flight sync and restore, and the demo data.
///
/// Copied from [groupsRepository].
@ProviderFor(groupsRepository)
final groupsRepositoryProvider = Provider<GroupsRepository>.internal(
  groupsRepository,
  name: r'groupsRepositoryProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$groupsRepositoryHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef GroupsRepositoryRef = ProviderRef<GroupsRepository>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
