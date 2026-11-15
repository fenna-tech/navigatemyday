import 'package:flutter/cupertino.dart';
import 'package:navigatemyday/core/theme/app_theme.dart';

/// Shown by the Events page in place of the event list (and of the old
/// warning banner) when calendar access is not full access (R26, D5).
///
/// [title] is optional: `writeOnly` and `denied` show only [message]. The
/// action button ([actionLabel], [onAction]) opens the permission recovery
/// flow.
class PermissionEmptyState extends StatelessWidget {
  const PermissionEmptyState({
    super.key,
    this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String? title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final title = this.title;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Icon(
                CupertinoIcons.calendar,
                size: 48,
                color: palette.mutedForeground,
              ),
            ),
            const SizedBox(height: 12),
            if (title != null) ...[
              Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: palette.foreground,
                  ),
                ),
              ),
              const SizedBox(height: 4),
            ],
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: title == null ? 15 : 13,
                fontWeight: title == null ? FontWeight.w500 : FontWeight.w400,
                color: title == null
                    ? palette.foreground
                    : palette.mutedForeground,
              ),
            ),
            const SizedBox(height: 16),
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              color: palette.primary,
              borderRadius: BorderRadius.circular(10),
              minimumSize: const Size(44, 44),
              onPressed: onAction,
              child: Text(
                actionLabel,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: palette.primaryForeground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
