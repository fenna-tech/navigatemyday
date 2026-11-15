import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/places/place_validation.dart';

void main() {
  group('validatePlaceFields', () {
    test('trims and keeps valid values', () {
      final result = validatePlaceFields(
        name: '  Home ',
        address: ' 742 Evergreen Ter  ',
        lat: 42.36,
        lng: -71.05,
        googlePlaceId: ' abc ',
        siriPhrase: '  Take me home ',
      );
      final fields = result.valueOrNull!;
      expect(fields.name, 'Home');
      expect(fields.address, '742 Evergreen Ter');
      expect(fields.googlePlaceId, 'abc');
      expect(fields.siriPhrase, 'Take me home');
    });

    test('blank phrase and place id become null', () {
      final fields = validatePlaceFields(
        name: 'a',
        address: 'b',
        googlePlaceId: '  ',
        siriPhrase: '',
      ).valueOrNull!;
      expect(fields.googlePlaceId, isNull);
      expect(fields.siriPhrase, isNull);
    });

    AppFailure? failure(
      String name,
      String address, {
      double? lat,
      double? lng,
    }) => validatePlaceFields(
      name: name,
      address: address,
      lat: lat,
      lng: lng,
    ).errorOrNull;

    test('name must be 1..120 after trimming', () {
      expect(failure('', 'a'), isA<BadRequestFailure>());
      expect(failure('   ', 'a')?.serverCode, kPlaceNameInvalid);
      expect(failure('n' * 121, 'a')?.serverCode, kPlaceNameInvalid);
      expect(failure(' ${'n' * 120} ', 'a'), isNull);
    });

    test('address must be 1..400 after trimming', () {
      expect(failure('a', '')?.serverCode, kPlaceAddressInvalid);
      expect(failure('a', '  ')?.serverCode, kPlaceAddressInvalid);
      expect(failure('a', 'x' * 401)?.serverCode, kPlaceAddressInvalid);
      expect(failure('a', 'x' * 400), isNull);
    });

    test('coordinates go together and stay in range', () {
      expect(failure('a', 'b', lat: 1)?.serverCode, kPlaceCoordinatesInvalid);
      expect(failure('a', 'b', lng: 1)?.serverCode, kPlaceCoordinatesInvalid);
      expect(
        failure('a', 'b', lat: 91, lng: 0)?.serverCode,
        kPlaceCoordinatesInvalid,
      );
      expect(
        failure('a', 'b', lat: 0, lng: -181)?.serverCode,
        kPlaceCoordinatesInvalid,
      );
      expect(
        failure('a', 'b', lat: double.nan, lng: 0)?.serverCode,
        kPlaceCoordinatesInvalid,
      );
      expect(failure('a', 'b', lat: -90, lng: 180), isNull);
    });
  });

  test('validateRequestedId: null generates, blank is rejected', () {
    expect(validateRequestedId(null).valueOrNull, isNull);
    expect(validateRequestedId(' abc ').valueOrNull, 'abc');
    expect(validateRequestedId('  ').errorOrNull?.serverCode, kPlaceIdInvalid);
  });

  group('compareSavedPlaces (P-R2, Q1)', () {
    SavedPlace place(String id, String name, DateTime createdAt) => SavedPlace(
      id: id,
      name: name,
      address: 'x',
      createdAt: createdAt,
      updatedAt: createdAt,
    );

    final t0 = DateTime.utc(2026, 11, 15, 8);
    final t1 = DateTime.utc(2026, 11, 15, 9);

    test('orders by name ignoring case', () {
      final list = [
        place('1', 'bravo', t0),
        place('2', 'Alpha', t0),
        place('3', 'Charlie', t0),
      ]..sort(compareSavedPlaces);
      expect(list.map((p) => p.name), ['Alpha', 'bravo', 'Charlie']);
    });

    test('equal names (ignoring case): createdAt ascending, then id', () {
      final list = [
        place('c', 'gym', t1),
        place('b', 'Gym', t0),
        place('a', 'GYM', t0),
      ]..sort(compareSavedPlaces);
      expect(list.map((p) => p.id), ['a', 'b', 'c']);
    });

    test('plain code-unit order after lower-casing (no accent folding)', () {
      final list = [place('1', 'Éclair', t0), place('2', 'Zoo', t0)]
        ..sort(compareSavedPlaces);
      expect(list.map((p) => p.name), ['Zoo', 'Éclair']);
    });
  });
}
