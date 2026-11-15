import 'package:riverpod/riverpod.dart' show Ref;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:navigatemyday/data/eta/eta_estimator.dart';
import 'package:navigatemyday/data/fakes/fixed_eta_estimator.dart';

part 'eta_estimator_provider.g.dart';

/// The [EtaEstimator] used by Events: the fixed table in every flavor until a
/// real estimator exists (spec R19, section 4).
@Riverpod(keepAlive: true)
EtaEstimator etaEstimator(Ref ref) => const FixedEtaEstimator();
