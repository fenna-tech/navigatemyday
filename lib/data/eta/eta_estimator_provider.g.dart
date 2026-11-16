// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'eta_estimator_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$etaEstimatorHash() => r'95cafae2f2b0d95a47ce8eb843d46ba3f91f0395';

/// The [EtaEstimator] used by Events for the current flavor. Tests override
/// it (usually with `FixedEtaEstimator`).
///
/// Copied from [etaEstimator].
@ProviderFor(etaEstimator)
final etaEstimatorProvider = Provider<EtaEstimator>.internal(
  etaEstimator,
  name: r'etaEstimatorProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$etaEstimatorHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef EtaEstimatorRef = ProviderRef<EtaEstimator>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
