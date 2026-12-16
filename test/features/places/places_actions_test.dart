import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/fakes/fake_destination_announcer.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/fakes/fake_maps_launcher.dart';
import 'package:navigatemyday/data/fakes/fake_places_repository.dart';
import 'package:navigatemyday/data/fakes/fake_reverse_geocoder.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/groups_repository_provider.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/maps/maps_launcher.dart';
import 'package:navigatemyday/data/maps/maps_launcher_provider.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/places/place_validation.dart';
import 'package:navigatemyday/data/places/places_providers.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/places/providers/places_notifier.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';

import '../../fixtures/announce_fixtures.dart';
import '../../fixtures/places_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import 'support/places_test_support.dart';
import '../../support/override_utils.dart';

class _ThrowingLauncher implements MapsLauncher {
  @override
  Future<bool> openDirections({
    required String address,
    required TravelMode mode,
    MapsAppPreference? app,
    bool autoStart = false,
    String? googlePlaceId,
  }) => throw StateError('no maps');
}

/// A Groups repository whose place writes throw instead of returning a Result.
class _ThrowingGroups extends FakeGroupsRepository {
  _ThrowingGroups() : super.empty();

  bool throwing = false;

  @override
  Future<Result<GroupPlace, AppFailure>> createPlace(
    String groupId, {
    String? id,
    required String name,
    required String address,
  }) => throwing
      ? throw StateError('boom')
      : super.createPlace(groupId, id: id, name: name, address: address);

  @override
  Future<Result<GroupPlace, AppFailure>> updatePlace(
    String groupId,
    String placeId, {
    String? name,
    String? address,
  }) => throwing
      ? throw StateError('boom')
      : super.updatePlace(groupId, placeId, name: name, address: address);

  @override
  Future<Result<void, AppFailure>> deletePlace(
    String groupId,
    String placeId,
  ) =>
      throwing ? throw StateError('boom') : super.deletePlace(groupId, placeId);
}

class _Setup {
  _Setup({
    FakePlacesRepository? places,
    FakeGroupsRepository? groups,
    MapsLauncher? launcher,
  }) : places = places ?? FakePlacesRepository(seed: [fxHome, fxGym]),
       groups = groups ?? FakeGroupsRepository.empty(),
       maps = FakeMapsLauncher(),
       announcer = FakeDestinationAnnouncer(),
       geocoder = FakeAddressGeocoder() {
    container = ProviderContainer(
      overrides: dedupeOverrides([
        ...fxAnnounceOverrides(announcer: announcer, geocoder: geocoder),
        placesRepositoryProvider.overrideWithValue(this.places),
        groupsRepositoryProvider.overrideWithValue(this.groups),
        mapsLauncherProvider.overrideWithValue(launcher ?? maps),
        ...fxSettingsOverrides(settings: fxDemoSettings()),
        clockProvider.overrideWithValue(FixedClock(fxPlacesNow)),
      ]),
      retry: noProviderRetry,
    );
    // The actions notifier is auto-dispose: keep it alive for the test.
    container.listen(placesActionsProvider, (_, _) {});
    addTearDown(container.dispose);
  }

  final FakePlacesRepository places;
  final FakeGroupsRepository groups;
  final FakeMapsLauncher maps;
  final FakeDestinationAnnouncer announcer;
  final FakeAddressGeocoder geocoder;
  late final ProviderContainer container;

  SettingsNotifier get settings =>
      container.read(settingsNotifierProvider.notifier);

  PlacesActions get actions => container.read(placesActionsProvider.notifier);

  GroupsNotifier get groupsNotifier =>
      container.read(groupsNotifierProvider.notifier);

  Future<List<SavedPlace>> stored() async =>
      (await places.getAll()).valueOrNull!;

  /// Adds a group (and its places) to the fake repository and syncs it.
  Future<SharedGroup> addGroup(
    String name, {
    GroupRole role = GroupRole.owner,
    List<({String id, String name, String address})> places = const [],
  }) async {
    final group = await fxAddGroup(groups, name, role: role, places: places);
    await groupsNotifier.syncAll();
    return group;
  }

  /// The shared entry of [placeId], as the Places providers would build it.
  SharedPlaceEntry sharedEntry(String groupId, String placeId) {
    final state = container.read(groupsNotifierProvider);
    final group = state.groups.firstWhere((g) => g.id == groupId);
    final place = state.places[groupId]!.firstWhere((p) => p.id == placeId);
    return PlaceEntry.shared(
      place: place,
      groupName: group.name,
      role: group.role,
    ) as SharedPlaceEntry;
  }

  List<GroupPlace> groupPlaces(String groupId) =>
      container.read(groupsNotifierProvider).places[groupId] ?? const [];
}

BadRequestFailure _badRequest(Result<Object?, AppFailure> result) {
  final error = result.errorOrNull;
  expect(error, isA<BadRequestFailure>());
  return error! as BadRequestFailure;
}

void main() {
  group('PlacesActions.create', () {
    test(
      'P-R24: valid input saves a trimmed place with a UUID id and UTC stamps',
      () async {
        final s = _Setup(places: FakePlacesRepository());
        final result = await s.actions.create(
          name: '  Office ',
          address: ' 1 Main St ',
          siriPhrase: '  Take me to Office  ',
          pin: true,
        );

        final place = result.valueOrNull!;
        expect(place.name, 'Office');
        expect(place.address, '1 Main St');
        expect(place.siriPhrase, 'Take me to Office');
        expect(place.isPinned, isTrue);
        expect(place.category, PlaceCategory.other);
        expect(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ).hasMatch(place.id),
          isTrue,
          reason: 'P-R48: UUID v4',
        );
        expect(place.createdAt.isUtc, isTrue);
        expect(await s.stored(), [place]);
      },
    );

    test('a blank phrase is stored as null', () async {
      final s = _Setup(places: FakePlacesRepository());
      final place = (await s.actions.create(
        name: 'A',
        address: 'a',
        siriPhrase: '   ',
      )).valueOrNull!;
      expect(place.siriPhrase, isNull);
    });

    test('P-R19: a blank name returns badRequest with the name code and saves nothing', () async {
      final s = _Setup(places: FakePlacesRepository());
      final failure = _badRequest(
        await s.actions.create(name: '   ', address: '1 Main St'),
      );
      expect(failure.serverCode, kPlaceNameInvalid);
      expect(await s.stored(), isEmpty);
    });

    test(
      'P-R19: a name of 121 characters is rejected, 120 is accepted',
      () async {
        final s = _Setup(places: FakePlacesRepository());
        expect(
          _badRequest(await s.actions.create(name: 'x' * 121, address: 'a'))
              .serverCode,
          kPlaceNameInvalid,
        );
        expect(
          (await s.actions.create(name: 'x' * 120, address: 'a')).isOk,
          isTrue,
        );
      },
    );

    test('P-R20: a blank address returns badRequest with the address code, never the Custom address literal', () async {
      final s = _Setup(places: FakePlacesRepository());
      final failure = _badRequest(
        await s.actions.create(name: 'Office', address: '  '),
      );
      expect(failure.serverCode, kPlaceAddressInvalid);
      expect(await s.stored(), isEmpty);
    });

    test(
      'P-R20: an address of 401 characters is rejected, 400 is accepted',
      () async {
        final s = _Setup(places: FakePlacesRepository());
        expect(
          _badRequest(await s.actions.create(name: 'A', address: 'a' * 401))
              .serverCode,
          kPlaceAddressInvalid,
        );
        expect(
          (await s.actions.create(name: 'A', address: 'a' * 400)).isOk,
          isTrue,
        );
      },
    );

    test('lat without lng is rejected with the coordinates code', () async {
      final s = _Setup(places: FakePlacesRepository());
      final failure = _badRequest(
        await s.actions.create(name: 'A', address: 'a', lat: 42.0),
      );
      expect(failure.serverCode, kPlaceCoordinatesInvalid);
    });

    test('P-R32: coordinates and place id are stored with the place', () async {
      final s = _Setup(places: FakePlacesRepository());
      final place = (await s.actions.create(
        name: 'A',
        address: 'a',
        lat: 42.5,
        lng: -71.5,
        googlePlaceId: 'g-1',
      )).valueOrNull!;
      expect((place.lat, place.lng, place.googlePlaceId), (42.5, -71.5, 'g-1'));
    });

    test('P-R26: duplicate names and addresses are allowed', () async {
      final s = _Setup(places: FakePlacesRepository());
      await s.actions.create(name: 'Gym', address: '1 A St');
      final second = await s.actions.create(name: 'Gym', address: '1 A St');
      expect(second.isOk, isTrue);
      expect(await s.stored(), hasLength(2));
    });

    test(
      'P-R47: a storage failure comes back as Err and saves nothing',
      () async {
        final repo = FakePlacesRepository()
          ..writeFailure = const AppFailure.storage(debugMessage: 'disk full');
        final s = _Setup(places: repo);
        final result = await s.actions.create(name: 'A', address: 'a');
        expect(result.errorOrNull, isA<StorageFailure>());
        expect(await s.stored(), isEmpty);
      },
    );

    test('P-R38: an explicit id is kept', () async {
      final s = _Setup(places: FakePlacesRepository());
      final place = (await s.actions.create(
        id: 'client-id',
        name: 'A',
        address: 'a',
      )).valueOrNull!;
      expect(place.id, 'client-id');
    });
  });

  group('PlacesActions.update', () {
    test(
      'P-R24/P-R48: saves the edited fields in place and bumps updatedAt only',
      () async {
        final later = fxPlacesNow.add(const Duration(hours: 1));
        final s = _Setup(
          places: FakePlacesRepository(
            clock: FixedClock(later),
            seed: [fxHome, fxGym],
          ),
        );
        final result = await s.actions.update(
          fxGym.copyWith(name: ' Zumba ', address: '9 New Rd'),
        );
        final updated = result.valueOrNull!;
        expect(updated.id, fxGym.id);
        expect(updated.name, 'Zumba');
        expect(updated.address, '9 New Rd');
        expect(updated.isPinned, isFalse);
        expect(updated.createdAt, fxGym.createdAt);
        expect(updated.updatedAt, later);
        expect(await s.stored(), hasLength(2));
      },
    );

    test('P-R22: the stored category is kept', () async {
      final s = _Setup();
      final updated = (await s.actions.update(fxGym.copyWith(name: 'Gym 2')))
          .valueOrNull!;
      expect(updated.category, PlaceCategory.fitness);
    });

    test(
      'P-R19/P-R20: blank name and blank address return their codes',
      () async {
        final s = _Setup();
        expect(
          _badRequest(await s.actions.update(fxGym.copyWith(name: ' ')))
              .serverCode,
          kPlaceNameInvalid,
        );
        expect(
          _badRequest(await s.actions.update(fxGym.copyWith(address: '  ')))
              .serverCode,
          kPlaceAddressInvalid,
        );
        expect((await s.stored()).firstWhere((p) => p.id == fxGym.id), fxGym);
      },
    );

    test(
      'an id that no longer exists is notFound and nothing is created',
      () async {
        final s = _Setup(places: FakePlacesRepository());
        final result = await s.actions.update(fxGym);
        expect(result.errorOrNull, isA<NotFoundFailure>());
        expect(await s.stored(), isEmpty);
      },
    );

    test('P-R47: a storage failure is returned as Err', () async {
      final s = _Setup();
      s.places.writeFailure = const AppFailure.storage();
      final result = await s.actions.update(fxGym.copyWith(name: 'X'));
      expect(result.errorOrNull, isA<StorageFailure>());
    });
  });

  group('PlacesActions.pin and unpin', () {
    test('V-PL-3: pins an unpinned place and unpins it again', () async {
      final s = _Setup();
      expect((await s.actions.pin(fxGym.id)).valueOrNull, isNotNull);
      expect(
        (await s.stored()).firstWhere((p) => p.id == fxGym.id).isPinned,
        isTrue,
      );
      expect((await s.actions.unpin(fxGym.id)).isOk, isTrue);
      expect(
        (await s.stored()).firstWhere((p) => p.id == fxGym.id).isPinned,
        isFalse,
      );
    });

    test('a failed write is returned and the pin does not change', () async {
      final s = _Setup();
      s.places.pins.writeFailure = const AppFailure.storage();
      final result = await s.actions.pin(fxGym.id);
      expect(result.isErr, isTrue);
      expect(
        (await s.stored()).firstWhere((p) => p.id == fxGym.id).isPinned,
        isFalse,
      );
    });
  });

  group('PlacesActions.delete', () {
    test('P-R25: deletes a private place', () async {
      final s = _Setup();
      final result = await s.actions.delete(PlaceEntry.private(fxGym));
      expect(result.isOk, isTrue);
      expect(await s.stored(), [fxHome]);
    });

    test(
      'deleting a private place that is already gone is Ok (idempotent)',
      () async {
        final s = _Setup(places: FakePlacesRepository());
        expect(
          (await s.actions.delete(PlaceEntry.private(fxGym))).isOk,
          isTrue,
        );
      },
    );

    test('P-R47: a storage failure on a private delete is returned and the place stays', () async {
      final s = _Setup();
      s.places.writeFailure = const AppFailure.storage();
      final result = await s.actions.delete(PlaceEntry.private(fxGym));
      expect(result.errorOrNull, isA<StorageFailure>());
      expect(await s.stored(), hasLength(2));
    });

    test(
      'P-R36/P-R37: an owner deletes a shared place through Groups',
      () async {
        final s = _Setup();
        final group = await s.addGroup(
          'Family',
          places: [(id: 'sp', name: 'Clinic', address: '1 A St')],
        );
        final result = await s.actions.delete(s.sharedEntry(group.id, 'sp'));
        expect(result.isOk, isTrue);
        expect(s.groupPlaces(group.id), isEmpty);
      },
    );

    test('P-R36: an editor deletes a shared place', () async {
      final s = _Setup();
      final group = await s.addGroup(
        'Care',
        role: GroupRole.editor,
        places: [(id: 'sp', name: 'Clinic', address: '1 A St')],
      );
      expect(
        (await s.actions.delete(s.sharedEntry(group.id, 'sp'))).isOk,
        isTrue,
      );
      expect(s.groupPlaces(group.id), isEmpty);
    });

    test(
      'P-R36: a viewer is forbidden and nothing is sent to the group',
      () async {
        final s = _Setup();
        final group = await s.addGroup(
          'View',
          role: GroupRole.viewer,
          places: [(id: 'sp', name: 'Clinic', address: '1 A St')],
        );
        final result = await s.actions.delete(s.sharedEntry(group.id, 'sp'));
        expect(result.errorOrNull, isA<ForbiddenFailure>());
        expect(s.groupPlaces(group.id), hasLength(1));
        expect(s.groups.syncCount, 1, reason: 'only the setup sync ran');
      },
    );

    group('a private copy of a shared place (P-R38 leftover)', () {
      /// Gym saved privately and, under the same id, in Family; pinned under
      /// Family when [pinUnderGroup], else with a private pin.
      Future<(_Setup, SharedGroup)> privateCopy({
        required bool pinUnderGroup,
      }) async {
        final s = _Setup(places: FakePlacesRepository(seed: [fxGym]));
        final group = await s.addGroup(
          'Family',
          places: [(id: fxGym.id, name: fxGym.name, address: fxGym.address)],
        );
        s.places.pins.seedPin(
          fxGym.id,
          1,
          groupId: pinUnderGroup ? group.id : null,
        );
        return (s, group);
      }

      test('deleting the private copy keeps the shared pin', () async {
        final (s, group) = await privateCopy(pinUnderGroup: true);
        final result = await s.actions.delete(PlaceEntry.private(fxGym));
        expect(result.isOk, isTrue);
        expect(await s.stored(), isEmpty);
        expect(s.places.pins.current, {fxGym.id: 1});
        expect(s.places.pins.groupOf(fxGym.id), group.id);
      });

      test('a private pin is adopted by the shared place on delete', () async {
        final (s, group) = await privateCopy(pinUnderGroup: false);
        expect(
          (await s.actions.delete(PlaceEntry.private(fxGym))).isOk,
          isTrue,
        );
        expect(s.places.pins.current, {fxGym.id: 1});
        expect(s.places.pins.groupOf(fxGym.id), group.id);
      });

      test('when the pin cannot be adopted nothing is deleted', () async {
        final (s, _) = await privateCopy(pinUnderGroup: false);
        s.places.pins.writeFailure = const AppFailure.storage();
        final result = await s.actions.delete(PlaceEntry.private(fxGym));
        expect(result.errorOrNull, isA<StorageFailure>());
        expect((await s.stored()).map((p) => p.id), [fxGym.id]);
        expect(s.places.pins.current, {fxGym.id: 1});
      });

      test('deleting the shared place keeps the pin for the private copy, '
          'as a private pin', () async {
        final (s, group) = await privateCopy(pinUnderGroup: true);
        final result = await s.actions.delete(
          s.sharedEntry(group.id, fxGym.id),
        );
        expect(result.isOk, isTrue);
        expect(s.groupPlaces(group.id), isEmpty);
        expect(s.places.pins.current, {fxGym.id: 1});
        expect(s.places.pins.groupOf(fxGym.id), isNull);
      });

      test(
        'deleting a shared place without a private copy unpins it',
        () async {
          final s = _Setup(places: FakePlacesRepository());
          final group = await s.addGroup(
            'Family',
            places: [(id: 'sp', name: 'Clinic', address: '1 A St')],
          );
          s.places.pins.seedPin('sp', 1, groupId: group.id);
          expect(
            (await s.actions.delete(s.sharedEntry(group.id, 'sp'))).isOk,
            isTrue,
          );
          expect(s.places.pins.current, isEmpty);
        },
      );
    });

    test('P-R36: a 403 from the server is returned as forbidden and the place stays', () async {
      final s = _Setup();
      final group = await s.addGroup(
        'Family',
        places: [(id: 'sp', name: 'Clinic', address: '1 A St')],
      );
      s.groups.failNextWith(const AppFailure.forbidden(statusCode: 403));
      final result = await s.actions.delete(s.sharedEntry(group.id, 'sp'));
      expect(result.errorOrNull, isA<ForbiddenFailure>());
      expect(s.groupPlaces(group.id), hasLength(1));
    });
  });

  group('PlacesActions.updateShared', () {
    test(
      'P-R37: patches name and address (trimmed) and keeps the id',
      () async {
        final s = _Setup();
        final group = await s.addGroup(
          'Family',
          places: [(id: 'sp', name: 'Clinic', address: '1 A St')],
        );
        final result = await s.actions.updateShared(
          s.sharedEntry(group.id, 'sp'),
          name: '  New clinic ',
          address: ' 2 B St ',
        );
        expect(result.isOk, isTrue);
        final place = s.groupPlaces(group.id).single;
        expect(
          (place.id, place.name, place.address),
          ('sp', 'New clinic', '2 B St'),
        );
      },
    );

    test(
      'P-R37: a private entry is a bad request and nothing is sent',
      () async {
        final s = _Setup();
        final result = await s.actions.updateShared(
          PlaceEntry.private(fxGym),
          name: 'X',
          address: 'x',
        );
        expect(result.errorOrNull, isA<BadRequestFailure>());
      },
    );

    test('P-R36: a viewer is forbidden and the place is unchanged', () async {
      final s = _Setup();
      final group = await s.addGroup(
        'View',
        role: GroupRole.viewer,
        places: [(id: 'sp', name: 'Clinic', address: '1 A St')],
      );
      final result = await s.actions.updateShared(
        s.sharedEntry(group.id, 'sp'),
        name: 'Hacked',
        address: 'x',
      );
      expect(result.errorOrNull, isA<ForbiddenFailure>());
      expect(s.groupPlaces(group.id).single.name, 'Clinic');
    });

    test('P-R37: blank name and blank address return their codes and nothing is sent', () async {
      final s = _Setup();
      final group = await s.addGroup(
        'Family',
        places: [(id: 'sp', name: 'Clinic', address: '1 A St')],
      );
      final entry = s.sharedEntry(group.id, 'sp');
      expect(
        _badRequest(
          await s.actions.updateShared(entry, name: ' ', address: 'x'),
        ).serverCode,
        kPlaceNameInvalid,
      );
      expect(
        _badRequest(
          await s.actions.updateShared(entry, name: 'x', address: ' '),
        ).serverCode,
        kPlaceAddressInvalid,
      );
      expect(s.groupPlaces(group.id).single.name, 'Clinic');
    });

    test('P-R37: a server failure is returned as Err', () async {
      final s = _Setup();
      final group = await s.addGroup(
        'Family',
        places: [(id: 'sp', name: 'Clinic', address: '1 A St')],
      );
      s.groups.failNextWith(const AppFailure.server(statusCode: 500));
      final result = await s.actions.updateShared(
        s.sharedEntry(group.id, 'sp'),
        name: 'X',
        address: 'x',
      );
      expect(result.errorOrNull, isA<ServerFailure>());
      expect(s.groupPlaces(group.id).single.name, 'Clinic');
    });
  });

  group('PlacesActions.moveToGroup', () {
    test('P-R38: uploads with the private place id and the form values, then deletes the private copy', () async {
      final s = _Setup();
      final group = await s.addGroup('Family');
      final result = await s.actions.moveToGroup(
        place: fxGym,
        groupId: group.id,
        name: ' Gym renamed ',
        address: ' 5 Fit St ',
      );

      expect(result.valueOrNull, PlaceMoveOutcome.moved);
      final uploaded = s.groupPlaces(group.id).single;
      expect(uploaded.id, fxGym.id, reason: 'id passed for idempotent retry');
      expect(uploaded.name, 'Gym renamed', reason: 'P-R40: the form values');
      expect(uploaded.address, '5 Fit St');
      expect(await s.stored(), [fxHome]);
    });

    test('P-R38: moving to an editor group is allowed', () async {
      final s = _Setup();
      final group = await s.addGroup('Care', role: GroupRole.editor);
      final result = await s.actions.moveToGroup(
        place: fxGym,
        groupId: group.id,
        name: fxGym.name,
        address: fxGym.address,
      );
      expect(result.valueOrNull, PlaceMoveOutcome.moved);
    });

    test(
      'P-R38: an upload failure keeps the private copy and returns the failure',
      () async {
        final s = _Setup();
        final group = await s.addGroup('Family');
        s.groups.failNextWith(const AppFailure.server(statusCode: 500));
        final result = await s.actions.moveToGroup(
          place: fxGym,
          groupId: group.id,
          name: fxGym.name,
          address: fxGym.address,
        );
        expect(result.errorOrNull, isA<ServerFailure>());
        expect(await s.stored(), hasLength(2));
        expect(s.groupPlaces(group.id), isEmpty);
      },
    );

    test(
      'P-R38: a retry after a failed upload is idempotent and ends moved',
      () async {
        final s = _Setup();
        final group = await s.addGroup('Family');
        s.groups.failNextWith(const AppFailure.offline());
        await s.actions.moveToGroup(
          place: fxGym,
          groupId: group.id,
          name: fxGym.name,
          address: fxGym.address,
        );
        final retry = await s.actions.moveToGroup(
          place: fxGym,
          groupId: group.id,
          name: fxGym.name,
          address: fxGym.address,
        );
        expect(retry.valueOrNull, PlaceMoveOutcome.moved);
        expect(s.groupPlaces(group.id), hasLength(1));
        expect(await s.stored(), [fxHome]);
      },
    );

    test('P-R38/P-R49: when the private delete keeps failing it returns Ok(privateCopyRemains) after 3 tries and the group has the place', () async {
      final repo = FlakyDeletePlacesRepository(
        seed: [fxHome, fxGym],
        failures: 99,
      );
      final s = _Setup(places: repo);
      final group = await s.addGroup('Family');
      final result = await s.actions.moveToGroup(
        place: fxGym,
        groupId: group.id,
        name: fxGym.name,
        address: fxGym.address,
      );

      expect(result.valueOrNull, PlaceMoveOutcome.privateCopyRemains);
      expect(repo.deleteCalls, 3);
      expect(s.groupPlaces(group.id).single.id, fxGym.id);
      expect(await s.stored(), hasLength(2), reason: 'private copy remains');
    });

    test(
      'P-R38: a delete that works on the second try is a plain move',
      () async {
        final repo = FlakyDeletePlacesRepository(
          seed: [fxHome, fxGym],
          failures: 1,
        );
        final s = _Setup(places: repo);
        final group = await s.addGroup('Family');
        final result = await s.actions.moveToGroup(
          place: fxGym,
          groupId: group.id,
          name: fxGym.name,
          address: fxGym.address,
        );
        expect(result.valueOrNull, PlaceMoveOutcome.moved);
        expect(repo.deleteCalls, 2);
        expect(await s.stored(), [fxHome]);
      },
    );

    test(
      'P-R38: a viewer group is forbidden and nothing is uploaded or deleted',
      () async {
        final s = _Setup();
        final group = await s.addGroup('View', role: GroupRole.viewer);
        final result = await s.actions.moveToGroup(
          place: fxGym,
          groupId: group.id,
          name: fxGym.name,
          address: fxGym.address,
        );
        expect(result.errorOrNull, isA<ForbiddenFailure>());
        expect(s.groupPlaces(group.id), isEmpty);
        expect(await s.stored(), hasLength(2));
      },
    );

    test(
      'P-R38: an unknown group is notFound and the private copy stays',
      () async {
        final s = _Setup();
        final result = await s.actions.moveToGroup(
          place: fxGym,
          groupId: 'nope',
          name: fxGym.name,
          address: fxGym.address,
        );
        expect(result.errorOrNull, isA<NotFoundFailure>());
        expect(await s.stored(), hasLength(2));
      },
    );

    test('P-R37: blank form values are badRequest with their codes and nothing moves', () async {
      final s = _Setup();
      final group = await s.addGroup('Family');
      expect(
        _badRequest(
          await s.actions.moveToGroup(
            place: fxGym,
            groupId: group.id,
            name: ' ',
            address: 'x',
          ),
        ).serverCode,
        kPlaceNameInvalid,
      );
      expect(
        _badRequest(
          await s.actions.moveToGroup(
            place: fxGym,
            groupId: group.id,
            name: 'x',
            address: '',
          ),
        ).serverCode,
        kPlaceAddressInvalid,
      );
      expect(s.groupPlaces(group.id), isEmpty);
      expect(await s.stored(), hasLength(2));
    });
  });

  group('PlacesActions.go', () {
    test('P-R14: opens directions to the trimmed address with the default travel mode', () async {
      final s = _Setup();
      final result = await s.actions.go(
        PlaceEntry.private(fxHome.copyWith(address: ' 742 Evergreen Ter ')),
      );
      expect(result.isOk, isTrue);
      expect(s.maps.calls, [
        (address: '742 Evergreen Ter', mode: TravelMode.driving),
      ]);
    });

    test('P-R14: uses the mode set in settings', () async {
      final s = _Setup();
      s.settings.setDefaultTravelMode(TravelMode.walking);
      await s.actions.go(PlaceEntry.private(fxHome));
      expect(s.maps.calls.single.mode, TravelMode.walking);
    });

    test('P-R14: a shared place goes by its address too', () async {
      final s = _Setup();
      final group = await s.addGroup(
        'Family',
        places: [(id: 'sp', name: 'Clinic', address: '450 Oak Ave')],
      );
      await s.actions.go(s.sharedEntry(group.id, 'sp'));
      expect(s.maps.calls.single.address, '450 Oak Ave');
    });

    test('P-R61: a place picked from suggestions passes its Google place id; '
        'typed and shared places pass none', () async {
      final s = _Setup();
      await s.actions.go(
        PlaceEntry.private(fxHome.copyWith(googlePlaceId: 'ChIJ_home')),
      );
      await s.actions.go(
        PlaceEntry.private(fxHome.copyWith(googlePlaceId: null)),
      );
      final group = await s.addGroup(
        'Family',
        places: [(id: 'sp', name: 'Clinic', address: '450 Oak Ave')],
      );
      await s.actions.go(s.sharedEntry(group.id, 'sp'));
      expect(s.maps.googlePlaceIds, ['ChIJ_home', null, null]);
    });

    test('P-R16: a blank address returns badRequest and the launcher is never called', () async {
      final s = _Setup();
      for (final address in ['', '   ']) {
        final result = await s.actions.go(
          PlaceEntry.private(fxHome.copyWith(address: address)),
        );
        expect(result.errorOrNull, isA<BadRequestFailure>());
      }
      expect(s.maps.calls, isEmpty);
    });

    test('P-R15: a launcher that returns false is an Err', () async {
      final s = _Setup();
      s.maps.result = false;
      final result = await s.actions.go(PlaceEntry.private(fxHome));
      expect(result.errorOrNull, isA<UnknownFailure>());
      expect(s.maps.calls, hasLength(1));
    });

    test(
      'P-R15: a launcher that throws is an Err, never an exception',
      () async {
        final s = _Setup(launcher: _ThrowingLauncher());
        final result = await s.actions.go(PlaceEntry.private(fxHome));
        expect(result.errorOrNull, isA<UnknownFailure>());
      },
    );
  });

  group('PlacesActions.go announces the place name only (M12)', () {
    test('with the setting on it speaks the name, then opens maps', () async {
      final s = _Setup();
      s.settings.setAnnounceDestination(true);

      final result = await s.actions.go(PlaceEntry.private(fxHome));

      expect(result.isOk, isTrue);
      expect(s.announcer.spoken, ['Heading to ${fxHome.name}.']);
      expect(s.maps.calls.single.address, '742 Evergreen Ter');
    });

    test('never speaks the address and never geocodes', () async {
      final s = _Setup();
      s.settings.setAnnounceDestination(true);

      await s.actions.go(
        PlaceEntry.private(
          fxHome.copyWith(address: '742 Evergreen Ter, Springfield, IL 62704'),
        ),
      );

      expect(s.announcer.spoken.single, isNot(contains('Evergreen')));
      expect(s.announcer.spoken.single, isNot(contains('62704')));
      expect(s.geocoder.forwardCalls, isEmpty);
      expect(s.geocoder.reverseCalls, isEmpty);
    });

    test(
      'a place whose address is coordinates still says the name only',
      () async {
        final s = _Setup();
        s.settings.setAnnounceDestination(true);

        await s.actions.go(
          PlaceEntry.private(fxHome.copyWith(address: '45.5, -122.6')),
        );

        expect(s.announcer.spoken, ['Heading to ${fxHome.name}.']);
        expect(s.geocoder.reverseCalls, isEmpty);
        expect(s.maps.calls.single.address, '45.5, -122.6');
      },
    );

    test('a shared place says its name only', () async {
      final s = _Setup();
      s.settings.setAnnounceDestination(true);
      final group = await s.addGroup(
        'Family',
        places: [(id: 'sp', name: 'Clinic', address: '450 Oak Ave')],
      );

      await s.actions.go(s.sharedEntry(group.id, 'sp'));

      expect(s.announcer.spoken, ['Heading to Clinic.']);
    });

    test('with the setting off nothing is spoken', () async {
      final s = _Setup();
      await s.actions.go(PlaceEntry.private(fxHome));
      expect(s.announcer.spoken, isEmpty);
      expect(s.maps.calls, hasLength(1));
    });

    test('a blank address is badRequest and nothing is spoken', () async {
      final s = _Setup();
      s.settings.setAnnounceDestination(true);
      final result = await s.actions.go(
        PlaceEntry.private(fxHome.copyWith(address: '  ')),
      );
      expect(result.errorOrNull, isA<BadRequestFailure>());
      expect(s.announcer.spoken, isEmpty);
    });

    test('a double tap is Ok (silent) and opens maps once', () async {
      final s = _Setup();
      s.settings.setAnnounceDestination(true);
      s.announcer.gated = true;

      final first = s.actions.go(PlaceEntry.private(fxHome));
      await Future<void>.delayed(const Duration(milliseconds: 5));
      final second = await s.actions.go(PlaceEntry.private(fxGym));

      expect(second.isOk, isTrue, reason: 'busy must not show a failure');
      expect(s.announcer.spoken, hasLength(1));
      expect(s.maps.calls, isEmpty);

      s.announcer.release();
      expect((await first).isOk, isTrue);
      expect(s.maps.calls, hasLength(1));
    });

    test('a launcher that fails after speaking is an Err', () async {
      final s = _Setup();
      s.settings.setAnnounceDestination(true);
      s.maps.result = false;
      final result = await s.actions.go(PlaceEntry.private(fxHome));
      expect(result.errorOrNull, isA<UnknownFailure>());
      expect(s.announcer.spoken, hasLength(1));
    });
  });

  group('PlacesActions when Groups throws', () {
    test(
      'delete, updateShared and moveToGroup return Err(UnknownFailure)',
      () async {
        final groups = _ThrowingGroups();
        final s = _Setup(groups: groups);
        final group = await s.addGroup(
          'Family',
          places: [(id: 'gp1', name: 'Park', address: '1 Park St')],
        );
        final entry = s.sharedEntry(group.id, 'gp1');
        groups.throwing = true;

        final deleted = await s.actions.delete(entry);
        expect(deleted.errorOrNull, isA<UnknownFailure>());

        final updated = await s.actions.updateShared(
          entry,
          name: 'Park 2',
          address: '2 Park St',
        );
        expect(updated.errorOrNull, isA<UnknownFailure>());

        final moved = await s.actions.moveToGroup(
          place: fxGym,
          groupId: group.id,
          name: 'Gym',
          address: '5 Fit St',
        );
        expect(moved.errorOrNull, isA<UnknownFailure>());
        expect(await s.stored(), contains(fxGym), reason: 'private copy kept');
      },
    );
  });
}
