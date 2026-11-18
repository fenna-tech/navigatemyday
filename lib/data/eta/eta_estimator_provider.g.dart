// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'eta_estimator_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The [EtaEstimator] used by Events for the current flavor. Tests override
/// it (usually with `FixedEtaEstimator`).

@ProviderFor(etaEstimator)
final etaEstimatorProvider = EtaEstimatorProvider._();

/// The [EtaEstimator] used by Events for the current flavor. Tests override
/// it (usually with `FixedEtaEstimator`).

final class EtaEstimatorProvider
    extends $FunctionalProvider<EtaEstimator, EtaEstimator, EtaEstimator>
    with $Provider<EtaEstimator> {
  /// The [EtaEstimator] used by Events for the current flavor. Tests override
  /// it (usually with `FixedEtaEstimator`).
  EtaEstimatorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'etaEstimatorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$etaEstimatorHash();

  @$internal
  @override
  $ProviderElement<EtaEstimator> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  EtaEstimator create(Ref ref) {
    return etaEstimator(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(EtaEstimator value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<EtaEstimator>(value),
    );
  }
}

String _$etaEstimatorHash() => r'95cafae2f2b0d95a47ce8eb843d46ba3f91f0395';
