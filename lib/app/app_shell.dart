import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/features/assisted_care/assisted_care_home_page.dart';
import 'package:navigatemyday/features/events/events_page.dart';
import 'package:navigatemyday/app/reminder_coordinator.dart';
import 'package:navigatemyday/data/notifications/notification_scheduler_provider.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/events/providers/pending_event_provider.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/features/home/home_page.dart';
import 'package:navigatemyday/features/events/widgets/now_refresher.dart';
import 'package:navigatemyday/features/home/widgets/home_refresher.dart';
import 'package:navigatemyday/features/places/places_page.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/settings/settings_page.dart';
import 'package:navigatemyday/theme/app_icons.dart';

/// Primary root shell holding the 4-tab itinerary navigation experience.
///
/// Must sit below a `ProviderScope`. Rebuilds on every settings change
/// (assisted care mode, page bar).
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  int _currentIndex = 0;

  /// The coordinator this shell started; stopped in [dispose] so no debounce
  /// timer or listener outlives the shell.
  ReminderCoordinator? _reminders;

  @override
  void initState() {
    super.initState();
    // Keeps the Events state (and its "now", R28) alive for the shell's
    // lifetime, even while the Events tab is not built (assisted care
    // without the page bar), as the shell-owned controller was before.
    ref.listenManual(eventsProvider, (_, _) {});
    WidgetsBinding.instance.addPostFrameCallback((_) => _startReminders());
  }

  /// Starts the foreground reminder sync and the reminder tap handling.
  Future<void> _startReminders() async {
    if (!mounted) return;
    final reminders = ref.read(reminderCoordinatorProvider);
    _reminders = reminders;
    reminders.start(AppLocalizations.of(context));
    final scheduler = ref.read(notificationSchedulerProvider);
    await scheduler.initialize(onTap: _openEventFromReminder);
    final launchPayload = await scheduler.takeLaunchPayload();
    if (launchPayload != null) _openEventFromReminder(launchPayload);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A locale change refreshes the reminder text (start only swaps the copy
    // once the coordinator runs).
    _reminders?.start(AppLocalizations.of(context));
  }

  @override
  void dispose() {
    _reminders?.stop();
    super.dispose();
  }

  void _onSwitchTab(int index) {
    if (index >= 0 && index < 4 && index != _currentIndex) {
      setState(() => _currentIndex = index);
    }
  }

  /// Shows the Events tab and asks it to open [eventId]'s detail sheet; the
  /// Events page waits for the event to appear in the list.
  void _openEventFromReminder(String eventId) {
    if (!mounted) return;
    final settings = ref.read(settingsNotifierProvider);
    // No-op in assisted care without the page bar: there is no Events tab.
    if (settings.assistedCareEnabled && !settings.showPageBar) return;
    _onSwitchTab(1);
    ref.read(pendingEventIdProvider.notifier).state = eventId;
  }

  @override
  Widget build(BuildContext context) {
    final (assistedCareEnabled, showPageBar) = ref.watch(
      settingsNotifierProvider.select(
        (s) => (s.assistedCareEnabled, s.showPageBar),
      ),
    );
    // Refreshers are mounted once here so "now" stays current (resume,
    // midnight, and when a stop starts or ends, H-R12, H-R13) on every tab.
    return NowRefresher(
      child: HomeRefresher(
        child: Builder(
          builder: (context) {
            if (assistedCareEnabled && !showPageBar) {
              return const Scaffold(body: AssistedCareHomePage());
            }

            final Widget tab0 = assistedCareEnabled
                ? const AssistedCareHomePage()
                : HomePage(onSwitchTab: _onSwitchTab);

            return Scaffold(
              body: IndexedStack(
                index: _currentIndex,
                children: <Widget>[
                  tab0,
                  const EventsPage(),
                  const PlacesPage(),
                  const SettingsPage(),
                ],
              ),
              bottomNavigationBar: _buildBottomBar(context),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(
          top: BorderSide(color: palette.border, width: AppStroke.hairline),
        ),
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.navBarHeight),
          child: IntrinsicHeight(
            child: Row(
              children: <Widget>[
                _NavBarItem(
                  label: l10n.navTabNextUp,
                  icon: AppIcons.compass.regular,
                  activeIcon: AppIcons.compass.fill,
                  isSelected: _currentIndex == 0,
                  onTap: () => _onSwitchTab(0),
                ),
                _NavBarItem(
                  label: l10n.navTabEvents,
                  icon: AppIcons.calendar.regular,
                  activeIcon: AppIcons.calendarToday.regular,
                  isSelected: _currentIndex == 1,
                  onTap: () => _onSwitchTab(1),
                ),
                _NavBarItem(
                  label: l10n.placesTitle,
                  icon: AppIcons.place.regular,
                  activeIcon: AppIcons.place.regular,
                  isSelected: _currentIndex == 2,
                  onTap: () => _onSwitchTab(2),
                ),
                _NavBarItem(
                  label: l10n.settingsTitle,
                  icon: AppIcons.settings.regular,
                  activeIcon: AppIcons.settings.fill,
                  isSelected: _currentIndex == 3,
                  onTap: () => _onSwitchTab(3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  const _NavBarItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = isSelected ? palette.primary : palette.mutedForeground;

    return Expanded(
      child: InkResponse(
        onTap: onTap,
        containedInkWell: true,
        highlightShape: BoxShape.rectangle,
        splashColor: palette.primarySoft.withValues(alpha: 0.3),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              isSelected ? activeIcon : icon,
              size: AppSizes.navBarIconSize,
              color: color,
            ),
            const SizedBox(height: AppSizes.navBarLabelGap),
            Text(
              label,
              style: TextStyle(
                fontSize: AppSizes.navBarLabelFontSize,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: color,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
