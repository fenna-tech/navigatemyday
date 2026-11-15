import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:navigatemyday/core/theme/app_theme.dart';
import 'package:navigatemyday/features/places/models/place.dart';

/// Modal bottom sheet (S7) for creating or editing a saved place.
class PlaceEditorSheet extends StatefulWidget {
  const PlaceEditorSheet({
    super.key,
    required this.controller,
    this.existingPlace,
  });

  final PlacesController controller;
  final SavedPlace? existingPlace;

  /// Convenience helper to display [PlaceEditorSheet] as a modal bottom sheet.
  static Future<void> show(
    BuildContext context, {
    required PlacesController controller,
    SavedPlace? existingPlace,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PlaceEditorSheet(
        controller: controller,
        existingPlace: existingPlace,
      ),
    );
  }

  @override
  State<PlaceEditorSheet> createState() => _PlaceEditorSheetState();
}

class _PlaceEditorSheetState extends State<PlaceEditorSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _addressController;
  late final TextEditingController _siriPhraseController;
  final FocusNode _addressFocusNode = FocusNode();

  late bool _isPinned;
  String? _nameError;
  List<String> _addressSuggestions = const [];
  bool _showSuggestions = false;

  @override
  void initState() {
    super.initState();
    final place = widget.existingPlace;
    _nameController = TextEditingController(text: place?.name ?? '');
    _addressController = TextEditingController(text: place?.address ?? '');
    _siriPhraseController =
        TextEditingController(text: place?.siriPhrase ?? '');
    _isPinned = place?.isPinned ?? false;

    _addressFocusNode.addListener(_onAddressFocusChanged);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _siriPhraseController.dispose();
    _addressFocusNode.removeListener(_onAddressFocusChanged);
    _addressFocusNode.dispose();
    super.dispose();
  }

  void _onAddressFocusChanged() {
    if (_addressFocusNode.hasFocus) {
      final suggestions =
          widget.controller.suggestAddresses(_addressController.text);
      setState(() {
        _addressSuggestions = suggestions;
        _showSuggestions = true;
      });
    } else {
      Future<void>.delayed(const Duration(milliseconds: 150), () {
        if (mounted && !_addressFocusNode.hasFocus) {
          setState(() => _showSuggestions = false);
        }
      });
    }
  }

  void _onAddressChanged(String query) {
    final suggestions = widget.controller.suggestAddresses(query);
    setState(() {
      _addressSuggestions = suggestions;
      _showSuggestions = true;
    });
  }

  void _onSelectSuggestion(String suggestion) {
    _addressController.text = suggestion;
    setState(() {
      _addressSuggestions = const [];
      _showSuggestions = false;
    });
    _addressFocusNode.unfocus();
  }

  void _onSave() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() {
        _nameError = 'Place name is required';
      });
      return;
    }

    final address = _addressController.text.trim();
    final siriPhrase = _siriPhraseController.text.trim();

    if (widget.existingPlace != null) {
      final updated = widget.existingPlace!.copyWith(
        name: name,
        address: address.isEmpty ? widget.existingPlace!.address : address,
        isPinned: _isPinned,
        siriPhrase: siriPhrase.isEmpty ? null : siriPhrase,
        clearSiriPhrase: siriPhrase.isEmpty,
      );
      widget.controller.updatePlace(updated);
    } else {
      widget.controller.addPlace(
        name: name,
        address: address.isEmpty ? 'Custom address' : address,
        isPinned: _isPinned,
        siriPhrase: siriPhrase.isEmpty ? null : siriPhrase,
      );
    }

    Navigator.of(context).pop();
  }

  void _openGroupSelector() {
    final groups = widget.controller.availableGroups;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final palette = sheetContext.palette;
        return Container(
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      'Move to shared group',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: palette.foreground,
                      ),
                    ),
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(44, 44),
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          fontSize: 16,
                          color: palette.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...groups.map((group) {
                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        widget.controller
                            .moveToGroup(widget.existingPlace!.id, group);
                        Navigator.of(sheetContext).pop();
                        Navigator.of(context).pop();
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              CupertinoIcons.person_2_fill,
                              size: 20,
                              color: palette.primary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                group,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: palette.foreground,
                                ),
                              ),
                            ),
                            Icon(
                              CupertinoIcons.chevron_right,
                              size: 16,
                              color: palette.mutedForeground,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  void _onDelete() {
    if (widget.existingPlace != null) {
      widget.controller.deletePlace(widget.existingPlace!.id);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isExisting = widget.existingPlace != null;
    final isShared = widget.existingPlace?.isShared ?? false;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        decoration: BoxDecoration(
          color: palette.background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              // Pull indicator
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(top: 8, bottom: 4),
                  decoration: BoxDecoration(
                    color: palette.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Header bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      minimumSize: const Size(44, 44),
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          fontSize: 16,
                          color: palette.mutedForeground,
                        ),
                      ),
                    ),
                    Text(
                      isExisting ? 'Edit place' : 'Add place',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: palette.foreground,
                      ),
                    ),
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      minimumSize: const Size(44, 44),
                      onPressed: _onSave,
                      child: Text(
                        'Save',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: palette.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: palette.border),

              // Form fields
              Flexible(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  shrinkWrap: true,
                  children: <Widget>[
                    // Card 1: Name and Address
                    Container(
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: palette.border, width: 1),
                      ),
                      child: Column(
                        children: <Widget>[
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            child: Row(
                              children: <Widget>[
                                SizedBox(
                                  width: 90,
                                  child: Text(
                                    'Place name',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w500,
                                      color: palette.foreground,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: TextField(
                                    controller: _nameController,
                                    onChanged: (val) {
                                      if (_nameError != null &&
                                          val.trim().isNotEmpty) {
                                        setState(() => _nameError = null);
                                      }
                                    },
                                    style: TextStyle(
                                      fontSize: 15,
                                      color: palette.foreground,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: 'Required',
                                      hintStyle: TextStyle(
                                        fontSize: 15,
                                        color: palette.mutedForeground,
                                      ),
                                      border: InputBorder.none,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_nameError != null) ...[
                            Padding(
                              padding: const EdgeInsets.only(
                                left: 14,
                                bottom: 8,
                                right: 14,
                              ),
                              child: Row(
                                children: <Widget>[
                                  Icon(
                                    CupertinoIcons.exclamationmark_circle,
                                    size: 14,
                                    color: palette.error,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _nameError!,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: palette.error,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          Divider(height: 1, color: palette.border),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            child: Row(
                              children: <Widget>[
                                SizedBox(
                                  width: 90,
                                  child: Text(
                                    'Address',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w500,
                                      color: palette.foreground,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: TextField(
                                    controller: _addressController,
                                    focusNode: _addressFocusNode,
                                    onChanged: _onAddressChanged,
                                    style: TextStyle(
                                      fontSize: 15,
                                      color: palette.foreground,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: 'Address or landmark',
                                      hintStyle: TextStyle(
                                        fontSize: 15,
                                        color: palette.mutedForeground,
                                      ),
                                      border: InputBorder.none,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Live suggestions beneath address field
                    if (_showSuggestions &&
                        _addressSuggestions.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: palette.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: palette.border, width: 1),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            for (int i = 0;
                                i < _addressSuggestions.length;
                                i++) ...[
                              if (i > 0)
                                Divider(height: 1, color: palette.border),
                              Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () => _onSelectSuggestion(
                                      _addressSuggestions[i]),
                                  borderRadius: BorderRadius.vertical(
                                    top: i == 0
                                        ? const Radius.circular(14)
                                        : Radius.zero,
                                    bottom: i == _addressSuggestions.length - 1
                                        ? const Radius.circular(14)
                                        : Radius.zero,
                                  ),
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      minHeight: 44,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                    child: Row(
                                      children: <Widget>[
                                        Icon(
                                          CupertinoIcons.location_solid,
                                          size: 16,
                                          color: palette.primary,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            _addressSuggestions[i],
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: palette.foreground,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    // Card 2: Pin to top
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: palette.border, width: 1),
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(
                                  'Pin to top',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: isShared
                                        ? palette.mutedForeground
                                        : palette.foreground,
                                  ),
                                ),
                                if (isShared) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    'Shared group places cannot be pinned',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: palette.mutedForeground,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          CupertinoSwitch(
                            value: _isPinned,
                            activeTrackColor: palette.primary,
                            onChanged: isShared
                                ? null
                                : (value) => setState(() => _isPinned = value),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Card 3: Siri phrase
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: palette.border, width: 1),
                      ),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            CupertinoIcons.mic,
                            size: 18,
                            color: palette.mutedForeground,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _siriPhraseController,
                              style: TextStyle(
                                fontSize: 15,
                                color: palette.foreground,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Take me to ...',
                                hintStyle: TextStyle(
                                  fontSize: 15,
                                  color: palette.mutedForeground,
                                ),
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Action: Move to shared group
                    if (isExisting && !isShared) ...[
                      const SizedBox(height: 24),
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(44, 44),
                        onPressed: _openGroupSelector,
                        child: Container(
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: palette.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: palette.border,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            'Move to shared group',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: palette.primary,
                            ),
                          ),
                        ),
                      ),
                    ],

                    // Action: Delete place
                    if (isExisting) ...[
                      const SizedBox(height: 12),
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(44, 44),
                        onPressed: _onDelete,
                        child: Container(
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: palette.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: palette.error.withValues(alpha: 0.3),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            'Delete place',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: palette.error,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
