import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:navigatemyday/core/theme/app_theme.dart';
import 'package:navigatemyday/features/places/models/place.dart';
import 'package:navigatemyday/features/places/widgets/place_editor_sheet.dart';
import 'package:navigatemyday/features/places/widgets/place_row_card.dart';

/// Places list screen (S6) displaying categorized, pinned, and shared places
/// with real-time search, filter chips, and place management actions.
class PlacesPage extends StatelessWidget {
  const PlacesPage({
    super.key,
    required this.controller,
  });

  final PlacesController controller;

  void _onGo(BuildContext context, SavedPlace place) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Starting directions to ${place.name}...'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openEditor(BuildContext context, SavedPlace? place) {
    PlaceEditorSheet.show(
      context,
      controller: controller,
      existingPlace: place,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return SafeArea(
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final pinned = controller.pinnedPlaces;
          final myPlaces = controller.myPlaces;
          final grouped = controller.groupedPlaces;
          final bool isEmpty = pinned.isEmpty &&
              myPlaces.isEmpty &&
              grouped.values.every((list) => list.isEmpty);

          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            children: <Widget>[
              // Header row: "Places" (28pt bold) + circular "+" button (44x44)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Text(
                    'Places',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.5,
                      color: palette.foreground,
                    ),
                  ),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(44, 44),
                    onPressed: () => _openEditor(context, null),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: palette.primary,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        CupertinoIcons.add,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Search bar
              _PlacesSearchBar(controller: controller),
              const SizedBox(height: 12),

              // Filter chips row
              _FilterChipsRow(
                selectedFilter: controller.filter,
                onSelect: controller.setFilter,
              ),
              const SizedBox(height: 8),

              // Content or Empty state
              if (isEmpty)
                const _EmptyPlacesState()
              else ...[
                // PINNED section
                if (pinned.isNotEmpty) ...[
                  const _SectionHeader(title: 'PINNED'),
                  for (final place in pinned) ...[
                    PlaceRowCard(
                      place: place,
                      onGo: () => _onGo(context, place),
                      onTap: () => _openEditor(context, place),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],

                // MY PLACES section
                if (myPlaces.isNotEmpty) ...[
                  const _SectionHeader(title: 'MY PLACES'),
                  for (final place in myPlaces) ...[
                    PlaceRowCard(
                      place: place,
                      onGo: () => _onGo(context, place),
                      onTap: () => _openEditor(context, place),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],

                // SHARED groups sections
                for (final entry in grouped.entries) ...[
                  if (entry.value.isNotEmpty) ...[
                    _SectionHeader(
                      title: 'SHARED · ${entry.key.toUpperCase()}',
                    ),
                    for (final place in entry.value) ...[
                      PlaceRowCard(
                        place: place,
                        onGo: () => _onGo(context, place),
                        onTap: () => _openEditor(context, place),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8, left: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: palette.mutedForeground,
        ),
      ),
    );
  }
}

class _PlacesSearchBar extends StatefulWidget {
  const _PlacesSearchBar({required this.controller});

  final PlacesController controller;

  @override
  State<_PlacesSearchBar> createState() => _PlacesSearchBarState();
}

class _PlacesSearchBarState extends State<_PlacesSearchBar> {
  late final TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    _textController =
        TextEditingController(text: widget.controller.searchQuery);
  }

  @override
  void didUpdateWidget(covariant _PlacesSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller.searchQuery != _textController.text) {
      _textController.text = widget.controller.searchQuery;
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.border, width: 1),
      ),
      padding: const EdgeInsets.only(left: 12),
      child: Row(
        children: <Widget>[
          Icon(
            CupertinoIcons.search,
            size: 18,
            color: palette.mutedForeground,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _textController,
              onChanged: widget.controller.setSearchQuery,
              style: TextStyle(
                fontSize: 15,
                color: palette.foreground,
              ),
              decoration: InputDecoration(
                hintText: 'Search saved places',
                hintStyle: TextStyle(
                  fontSize: 15,
                  color: palette.mutedForeground,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (_textController.text.isNotEmpty)
            CupertinoButton(
              padding: EdgeInsets.zero,
              minimumSize: const Size(44, 44),
              onPressed: () {
                _textController.clear();
                widget.controller.setSearchQuery('');
              },
              child: Icon(
                CupertinoIcons.clear_circled_solid,
                size: 18,
                color: palette.mutedForeground,
              ),
            ),
        ],
      ),
    );
  }
}

class _FilterChipsRow extends StatelessWidget {
  const _FilterChipsRow({
    required this.selectedFilter,
    required this.onSelect,
  });

  final PlaceFilter selectedFilter;
  final ValueChanged<PlaceFilter> onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: PlaceFilter.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = PlaceFilter.values[index];
          final isSelected = filter == selectedFilter;

          return CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: const Size(44, 44),
            onPressed: () => onSelect(filter),
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? palette.primary : palette.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isSelected ? palette.primary : palette.border,
                  width: 1,
                ),
              ),
              child: Text(
                filter.label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected
                      ? palette.primaryForeground
                      : palette.foreground,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _EmptyPlacesState extends StatelessWidget {
  const _EmptyPlacesState();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.border, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: palette.primarySoft,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(
              CupertinoIcons.map_pin_slash,
              size: 26,
              color: palette.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'No places found',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: palette.foreground,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Try a different filter or add a new place.',
            style: TextStyle(
              fontSize: 14,
              color: palette.mutedForeground,
              height: 1.35,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
