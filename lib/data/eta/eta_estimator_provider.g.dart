// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'eta_estimator_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$etaEstimatorHash() => r'3934b4bb2750a1af0091925888bc2848723b7bb3';

/// The [EtaEstimator] used by Events: the fixed table in every flavor until a
/// real estimator exists (spec R19, section 4).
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
