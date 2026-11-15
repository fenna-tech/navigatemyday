import 'package:flutter/foundation.dart';

/// Categories for saved places.
enum PlaceCategory {
  home,
  clinic,
  fitness,
  work,
  other,
}

/// Filter options for the places screen.
enum PlaceFilter {
  all,
  pinned,
  privateOnly,
  groups;

  String get label {
    switch (this) {
      case PlaceFilter.all:
        return 'All';
      case PlaceFilter.pinned:
        return 'Pinned';
      case PlaceFilter.privateOnly:
        return 'Private';
      case PlaceFilter.groups:
        return 'Groups';
    }
  }
}

/// An immutable saved place model.
@immutable
class SavedPlace {
  final String id;
  final String name;
  final String address;
  final bool isPinned;
  final String? siriPhrase;
  final String? groupName;
  final PlaceCategory category;

  const SavedPlace({
    required this.id,
    required this.name,
    required this.address,
    this.isPinned = false,
    this.siriPhrase,
    this.groupName,
    this.category = PlaceCategory.other,
  });

  /// Returns true if this place is shared with a group.
  bool get isShared => groupName != null && groupName!.isNotEmpty;

  SavedPlace copyWith({
    String? id,
    String? name,
    String? address,
    bool? isPinned,
    String? siriPhrase,
    bool clearSiriPhrase = false,
    String? groupName,
    bool clearGroupName = false,
    PlaceCategory? category,
  }) {
    return SavedPlace(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      isPinned: isPinned ?? this.isPinned,
      siriPhrase: clearSiriPhrase ? null : (siriPhrase ?? this.siriPhrase),
      groupName: clearGroupName ? null : (groupName ?? this.groupName),
      category: category ?? this.category,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SavedPlace &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          address == other.address &&
          isPinned == other.isPinned &&
          siriPhrase == other.siriPhrase &&
          groupName == other.groupName &&
          category == other.category;

  @override
  int get hashCode => Object.hash(
        id,
        name,
        address,
        isPinned,
        siriPhrase,
        groupName,
        category,
      );

  @override
  String toString() =>
      'SavedPlace(id: $id, name: $name, address: $address, isPinned: $isPinned, siriPhrase: $siriPhrase, groupName: $groupName, category: $category)';
}

/// Controller managing saved places state, filtering, search, and mutations.
class PlacesController extends ChangeNotifier {
  PlacesController({List<SavedPlace>? initialPlaces})
      : _places = initialPlaces != null
            ? List<SavedPlace>.from(initialPlaces)
            : <SavedPlace>[
                const SavedPlace(
                  id: 'place-home',
                  name: 'Home',
                  address: '742 Evergreen Ter',
                  isPinned: true,
                  category: PlaceCategory.home,
                ),
                const SavedPlace(
                  id: 'place-gym',
                  name: 'Gym',
                  address: '200 Fitness Way, Boston',
                  isPinned: false,
                  siriPhrase: 'Take me to Gym',
                  category: PlaceCategory.fitness,
                ),
                const SavedPlace(
                  id: 'place-clinic',
                  name: 'Oak Clinic',
                  address: '450 Oak Ave',
                  isPinned: false,
                  siriPhrase: 'Clinic',
                  groupName: 'Family group',
                  category: PlaceCategory.clinic,
                ),
                const SavedPlace(
                  id: 'place-pharmacy',
                  name: 'Downtown Pharmacy',
                  address: '115 Tremont St, Boston',
                  isPinned: false,
                  category: PlaceCategory.other,
                ),
              ];

  final List<SavedPlace> _places;
  String _searchQuery = '';
  PlaceFilter _filter = PlaceFilter.all;

  /// Default pool of address suggestions.
  static const List<String> _defaultAddressSuggestions = [
    '742 Evergreen Ter, Boston, MA',
    '200 Fitness Way, Boston, MA',
    '450 Oak Ave, Boston, MA',
    '115 Tremont St, Boston, MA',
    '100 Beacon St, Boston, MA',
    '300 Commonwealth Ave, Boston, MA',
    '500 Boylston St, Boston, MA',
    '250 Washington St, Boston, MA',
    '75 Cambridge St, Boston, MA',
    '120 Charles St, Boston, MA',
    '150 Hanover St, Boston, MA',
    '800 Harvard Ave, Brookline, MA',
  ];

  /// Available shared groups.
  List<String> get availableGroups => const ['Family group', 'Care Team'];

  /// Current search query.
  String get searchQuery => _searchQuery;

  /// Current filter selection.
  PlaceFilter get filter => _filter;

  /// All places unmodifiable.
  List<SavedPlace> get allPlaces => List.unmodifiable(_places);

  /// Places alias.
  List<SavedPlace> get places => allPlaces;

  /// Updates the active search query.
  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  /// Updates the active filter.
  void setFilter(PlaceFilter filter) {
    if (_filter == filter) return;
    _filter = filter;
    notifyListeners();
  }

  bool _matchesSearch(SavedPlace place) {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return true;
    final nameMatches = place.name.toLowerCase().contains(query);
    final addressMatches = place.address.toLowerCase().contains(query);
    final siriMatches =
        place.siriPhrase?.toLowerCase().contains(query) ?? false;
    final groupMatches =
        place.groupName?.toLowerCase().contains(query) ?? false;
    return nameMatches || addressMatches || siriMatches || groupMatches;
  }

  bool _matchesFilter(SavedPlace place) {
    switch (_filter) {
      case PlaceFilter.all:
        return true;
      case PlaceFilter.pinned:
        return place.isPinned;
      case PlaceFilter.privateOnly:
        return !place.isShared;
      case PlaceFilter.groups:
        return place.isShared;
    }
  }

  /// Filtered and A–Z sorted pinned private places.
  List<SavedPlace> get pinnedPlaces {
    return _places
        .where((p) =>
            !p.isShared && p.isPinned && _matchesSearch(p) && _matchesFilter(p))
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  /// Filtered and A–Z sorted unpinned private places.
  List<SavedPlace> get myPlaces {
    return _places
        .where((p) =>
            !p.isShared &&
            !p.isPinned &&
            _matchesSearch(p) &&
            _matchesFilter(p))
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  /// Filtered and A–Z sorted shared places grouped by groupName.
  Map<String, List<SavedPlace>> get groupedPlaces {
    final matches = _places
        .where((p) =>
            p.isShared && _matchesSearch(p) && _matchesFilter(p))
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    final grouped = <String, List<SavedPlace>>{};
    for (final place in matches) {
      final group = place.groupName!;
      grouped.putIfAbsent(group, () => <SavedPlace>[]).add(place);
    }

    final sortedKeys = grouped.keys.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    return {
      for (final key in sortedKeys) key: List<SavedPlace>.unmodifiable(grouped[key]!),
    };
  }

  /// Adds a new place.
  void addPlace({
    required String name,
    required String address,
    bool isPinned = false,
    String? siriPhrase,
    String? groupName,
    PlaceCategory category = PlaceCategory.other,
    String? id,
  }) {
    final newPlace = SavedPlace(
      id: id ?? 'place-${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      address: address,
      isPinned: groupName != null && groupName.isNotEmpty ? false : isPinned,
      siriPhrase: siriPhrase,
      groupName: groupName,
      category: category,
    );
    _places.add(newPlace);
    notifyListeners();
  }

  /// Updates an existing place.
  void updatePlace(SavedPlace updated) {
    final index = _places.indexWhere((p) => p.id == updated.id);
    if (index != -1) {
      final sanitized = updated.isShared && updated.isPinned
          ? updated.copyWith(isPinned: false)
          : updated;
      _places[index] = sanitized;
      notifyListeners();
    }
  }

  /// Deletes a place by its ID.
  void deletePlace(String id) {
    final initialLength = _places.length;
    _places.removeWhere((p) => p.id == id);
    if (_places.length != initialLength) {
      notifyListeners();
    }
  }

  /// Moves a place to a group, clears pinned status, and updates in place.
  void moveToGroup(String id, String groupName) {
    final index = _places.indexWhere((p) => p.id == id);
    if (index != -1) {
      final existing = _places[index];
      _places[index] = existing.copyWith(
        groupName: groupName,
        isPinned: false,
      );
      notifyListeners();
    }
  }

  /// Suggests up to 4 addresses matching query when query length >= 2.
  List<String> suggestAddresses(String query) {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];

    final normalized = trimmed.toLowerCase();
    final seen = <String>{};
    final results = <String>[];

    final candidates = [
      ..._places.map((p) => p.address),
      ..._defaultAddressSuggestions,
    ];

    for (final address in candidates) {
      final cleaned = address.trim();
      if (cleaned.isEmpty) continue;
      final key = cleaned.toLowerCase();
      if (!seen.contains(key) && key.contains(normalized)) {
        seen.add(key);
        results.add(cleaned);
        if (results.length == 4) break;
      }
    }

    return results;
  }
}
