import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/large_title_bar.dart';

/// Shared page frame of every Settings v2 page (V-SET-3, spec 6.1): a
/// `nav/large-title` with a 48 dp back chevron, a scrolling body with 16 dp
/// side margins, and no nav pill.
///
/// Back pops when possible, otherwise goes to [fallbackLocation].
class SettingsScaffold extends StatelessWidget {
  const SettingsScaffold({
    super.key,
    required this.title,
    required this.children,
    this.fallbackLocation = AppRoutes.settings,
    this.controller,
  });

  final String title;
  final List<Widget> children;
  final String fallbackLocation;
  final ScrollController? controller;

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(fallbackLocation);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      body: SafeArea(
        child: CustomScrollView(
          controller: controller,
          slivers: [
            SliverToBoxAdapter(
              child: LargeTitleBar(title: title, onBack: () => _back(context)),
            ),
            SliverPadding(
              padding: const EdgeInsetsDirectional.only(
                start: AppSpacing.lg,
                end: AppSpacing.lg,
                bottom: AppSpacing.xxl,
              ),
              sliver: SliverList.list(children: children),
            ),
          ],
        ),
      ),
    );
  }
}
