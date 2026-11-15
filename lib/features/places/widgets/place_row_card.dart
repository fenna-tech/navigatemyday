import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:navigatemyday/core/theme/app_theme.dart';
import 'package:navigatemyday/features/places/models/place.dart';

/// Card row rendering a single saved place with category icon, address,
/// optional Siri shortcut badge, and a "Go" action pill button.
class PlaceRowCard extends StatelessWidget {
  const PlaceRowCard({
    super.key,
    required this.place,
    required this.onGo,
    required this.onTap,
  });

  final SavedPlace place;
  final VoidCallback onGo;
  final VoidCallback onTap;

  static IconData iconForCategory(PlaceCategory category) {
    switch (category) {
      case PlaceCategory.home:
        return CupertinoIcons.house;
      case PlaceCategory.clinic:
        return CupertinoIcons.heart;
      case PlaceCategory.fitness:
        return CupertinoIcons.flame;
      case PlaceCategory.work:
        return CupertinoIcons.briefcase;
      case PlaceCategory.other:
        return CupertinoIcons.map_pin_ellipse;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final hasSiri = place.siriPhrase != null && place.siriPhrase!.isNotEmpty;

    return Material(
      color: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: palette.border,
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(
                          iconForCategory(place.category),
                          size: 16,
                          color: palette.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            place.name,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: palette.foreground,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      place.address,
                      style: TextStyle(
                        fontSize: 13,
                        color: palette.mutedForeground,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (hasSiri) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: palette.primarySoft.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              CupertinoIcons.mic,
                              size: 12,
                              color: palette.primarySoftForeground,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                '"${place.siriPhrase}"',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: palette.primarySoftForeground,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              CupertinoButton(
                padding: EdgeInsets.zero,
                minimumSize: const Size(48, 44),
                onPressed: onGo,
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 44,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: palette.primarySoft,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'Go',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: palette.primarySoftForeground,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
