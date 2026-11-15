import 'package:flutter/foundation.dart';
import 'package:riverpod/riverpod.dart' show Ref;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/data/eta/eta_estimator.dart';
import 'package:navigatemyday/data/eta/no_eta_estimator.dart';
import 'package:navigatemyday/data/fakes/fixed_eta_estimator.dart';

part 'eta_estimator_provider.g.dart';

/// Picks the [EtaEstimator] for [flavor]: the fixed table in the demo flavor
/// only, no estimates otherwise (R43, D9).
@visibleForTesting
EtaEstimator etaEstimatorForFlavor(AppFlavor flavor) {
  if (flavor == AppFlavor.demo) {
    return const FixedEtaEstimator();
  }
  return const NoEtaEstimator();
}

/// The [EtaEstimator] used by Events for the current flavor. Tests override
/// it (usually with `FixedEtaEstimator`).
@Riverpod(keepAlive: true)
EtaEstimator etaEstimator(Ref ref) => etaEstimatorForFlavor(AppEnv.flavor);
