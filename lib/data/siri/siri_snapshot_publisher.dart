import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/siri/models/siri_snapshot.dart';

/// The method channel `ios/Runner/SiriSnapshotChannel.swift` answers on.
const String kSiriChannel = 'nmd/siri';

/// Hands the [SiriSnapshot] to the native side for the App Intents.
abstract interface class SiriSnapshotPublisher {
  /// Stores [snapshot]. Never throws; a platform without Siri returns `Ok`.
  Future<Result<void, AppFailure>> publish(SiriSnapshot snapshot);

  /// Hands only the stops to the native side, which merges them into the
  /// stored snapshot (B12; used by the background refresh). Never throws; a
  /// platform without Siri returns `Ok`.
  Future<Result<void, AppFailure>> publishStops(SiriStopsUpdate update);
}

/// [SiriSnapshotPublisher] over the `nmd/siri` channel (`publishSnapshot` and
/// `publishStops`, argument = the JSON string). A no-op `Ok` off iOS.
class MethodChannelSiriSnapshotPublisher implements SiriSnapshotPublisher {
  MethodChannelSiriSnapshotPublisher({MethodChannel? channel, this._platform})
    : _channel = channel ?? const MethodChannel(kSiriChannel);

  final MethodChannel _channel;
  final TargetPlatform? _platform;

  @override
  Future<Result<void, AppFailure>> publish(SiriSnapshot snapshot) => _invoke(
    'publishSnapshot',
    () => jsonEncode(snapshot.toContractJson()),
    'siri publish failed',
  );

  @override
  Future<Result<void, AppFailure>> publishStops(SiriStopsUpdate update) =>
      _invoke(
        'publishStops',
        () => jsonEncode(update.toContractJson()),
        'siri publishStops failed',
      );

  Future<Result<void, AppFailure>> _invoke(
    String method,
    String Function() encode,
    String failureMessage,
  ) async {
    if ((_platform ?? defaultTargetPlatform) != TargetPlatform.iOS) {
      return const Ok(null);
    }
    try {
      await _channel.invokeMethod<void>(method, encode());
      return const Ok(null);
    } on PlatformException catch (e) {
      // Code only: the message could carry place names.
      return Err(AppFailure.unknown(debugMessage: 'siri channel: ${e.code}'));
    } on MissingPluginException {
      return const Err(
        AppFailure.notConfigured(debugMessage: 'siri channel not registered'),
      );
    } catch (_) {
      return Err(AppFailure.unknown(debugMessage: failureMessage));
    }
  }
}
