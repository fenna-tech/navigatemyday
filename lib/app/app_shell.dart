import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/core/theme/app_theme.dart';
import 'package:navigatemyday/features/assisted_care/assisted_care_home_page.dart';
import 'package:navigatemyday/features/events/events_page.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/events/providers/settings_controller_provider.dart';
import 'package:navigatemyday/features/groups/controllers/groups_controller.dart';
import 'package:navigatemyday/features/home/home_page.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/places/models/place.dart';
import 'package:navigatemyday/features/places/places_page.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/settings_page.dart';

/// Primary root shell holding the 4-tab itinerary navigation experience.
///
/// Must sit below a `ProviderScope`. [settingsController], when given, must be
/// the instance `settingsControllerProvider` exposes; when omitted, the
/// provider's instance is used.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, this.settingsController});

  final SettingsController? settingsController;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  late final HomeController _homeController;
  late final PlacesController _placesController;
  late final GroupsController _groupsController;
  late final SettingsController _settingsController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _homeController = HomeController();
    _placesController = PlacesController();
    _groupsController = GroupsController();
    final scoped = ref.read(settingsControllerProvider);
    assert(
      widget.settingsController == null ||
          identical(widget.settingsController, scoped),
      'AppShell.settingsController must be the instance that '
      'settingsControllerProvider exposes.',
    );
    _settingsController = widget.settingsController ?? scoped;
    // Keeps the Events state (and its "now", R28) alive for the shell's
    // lifetime, even while the Events tab is not built (assisted care
    // without the page bar), as the shell-owned controller was before.
    ref.listenManual(eventsProvider, (_, _) {});
  }

  @override
  void dispose() {
    _homeController.dispose();
    _placesController.dispose();
    _groupsController.dispose();
    super.dispose();
  }

  void _onSwitchTab(int index) {
    if (index >= 0 && index < 4 && index != _currentIndex) {
      setState(() => _currentIndex = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _settingsController,
      builder: (context, _) {
        if (_settingsController.assistedCareEnabled &&
            !_settingsController.showPageBar) {
          return Scaffold(
            body: AssistedCareHomePage(
              settingsController: _settingsController,
              homeController: _homeController,
              placesController: _placesController,
              groupsController: _groupsController,
            ),
          );
        }

        final Widget tab0 = _settingsController.assistedCareEnabled
            ? AssistedCareHomePage(
                settingsController: _settingsController,
                homeController: _homeController,
                placesController: _placesController,
                groupsController: _groupsController,
              )
            : HomePage(controller: _homeController, onSwitchTab: _onSwitchTab);

        return Scaffold(
          body: IndexedStack(
            index: _currentIndex,
            children: <Widget>[
              tab0,
              EventsPage(placesController: _placesController),
              PlacesPage(controller: _placesController),
              SettingsPage(
                settingsController: _settingsController,
                groupsController: _groupsController,
              ),
            ],
          ),
          bottomNavigationBar: _buildBottomBar(context),
        );
      },
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    final palette = context.palette;

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(top: BorderSide(color: palette.border, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 52,
          child: Row(
            children: <Widget>[
              _NavBarItem(
                label: 'Next Up',
                icon: CupertinoIcons.compass,
                activeIcon: CupertinoIcons.compass_fill,
                isSelected: _currentIndex == 0,
                onTap: () => _onSwitchTab(0),
              ),
              _NavBarItem(
                label: 'Events',
                icon: CupertinoIcons.calendar,
                activeIcon: CupertinoIcons.calendar_today,
                isSelected: _currentIndex == 1,
                onTap: () => _onSwitchTab(1),
              ),
              _NavBarItem(
                label: 'Places',
                icon: CupertinoIcons.map_pin,
                activeIcon: CupertinoIcons.map_pin_ellipse,
                isSelected: _currentIndex == 2,
                onTap: () => _onSwitchTab(2),
              ),
              _NavBarItem(
                label: 'Settings',
                icon: CupertinoIcons.gear,
                activeIcon: CupertinoIcons.gear_solid,
                isSelected: _currentIndex == 3,
                onTap: () => _onSwitchTab(3),
              ),
            ],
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
            Icon(isSelected ? activeIcon : icon, size: 22, color: color),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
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
