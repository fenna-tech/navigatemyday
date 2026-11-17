import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_palette.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/ui/app_skeleton.dart';

import 'support/semantics_probe.dart';
import 'support/ui_harness.dart';

const _small = Size(320, 640);

/// Wraps full-width skeleton kinds in a fixed-width box so they have a width.
Widget _in300(Widget child) => SizedBox(width: 300, child: child);

BoxDecoration _decoration(WidgetTester t, Finder of) =>
    t
            .widget<DecoratedBox>(
              find
                  .descendant(of: of, matching: find.byType(DecoratedBox))
                  .first,
            )
            .decoration
        as BoxDecoration;

Widget _switcher(bool loading) => AppLoadingSwitcher(
  loading: loading,
  skeleton: const AppSkeleton(kind: AppSkeletonKind.line, width: 100),
  child: const Text('CONTENT'),
);

Future<void> _show(WidgetTester tester, bool loading) async {
  await tester.pumpWidget(
    uiApp(Scaffold(body: Center(child: _switcher(loading)))),
  );
}

Future<void> _elapse(WidgetTester tester, int ms) =>
    tester.pump(Duration(milliseconds: ms));

final _skeleton = find.byType(AppSkeleton);
final _content = find.text('CONTENT');

void main() {
  setUpAll(loadUiFonts);

  group('V-SYS-2 AppSkeleton geometry', () {
    testWidgets('line: token height, given width', (tester) async {
      await pumpUi(
        tester,
        const AppSkeleton(kind: AppSkeletonKind.line, width: 120),
      );
      expect(
        tester.getSize(find.byType(AppSkeleton)),
        const Size(120, AppSizes.skeletonLine),
      );
    });

    testWidgets('line without a width fills the available width', (
      tester,
    ) async {
      await pumpUi(
        tester,
        _in300(const AppSkeleton(kind: AppSkeletonKind.line)),
      );
      expect(
        tester.getSize(find.byType(AppSkeleton)),
        const Size(300, AppSizes.skeletonLine),
      );
    });

    testWidgets('pill: default width rowPlace, height chipPlace', (
      tester,
    ) async {
      await pumpUi(tester, const AppSkeleton(kind: AppSkeletonKind.pill));
      expect(
        tester.getSize(find.byType(AppSkeleton)),
        const Size(AppSizes.rowPlace, AppSizes.chipPlace),
      );
    });

    testWidgets('pill: honors a given width', (tester) async {
      await pumpUi(
        tester,
        const AppSkeleton(kind: AppSkeletonKind.pill, width: 96),
      );
      expect(
        tester.getSize(find.byType(AppSkeleton)),
        const Size(96, AppSizes.chipPlace),
      );
    });

    testWidgets('circle: avatarLarge square, ignores width', (tester) async {
      await pumpUi(
        tester,
        const AppSkeleton(kind: AppSkeletonKind.circle, width: 200),
      );
      expect(
        tester.getSize(find.byType(AppSkeleton)),
        const Size(AppSizes.avatarLarge, AppSizes.avatarLarge),
      );
    });

    testWidgets('hero: skeletonHero height, full width', (tester) async {
      await pumpUi(
        tester,
        _in300(const AppSkeleton(kind: AppSkeletonKind.hero)),
      );
      expect(
        tester.getSize(find.byType(AppSkeleton)),
        const Size(300, AppSizes.skeletonHero),
      );
    });

    testWidgets('row: rowEvent height, full width', (tester) async {
      await pumpUi(
        tester,
        _in300(const AppSkeleton(kind: AppSkeletonKind.row)),
      );
      expect(
        tester.getSize(find.byType(AppSkeleton)),
        const Size(300, AppSizes.rowEvent),
      );
    });

    testWidgets('radii follow the kind', (tester) async {
      const radii = {
        AppSkeletonKind.line: AppRadius.xs,
        AppSkeletonKind.pill: AppRadius.pill,
        AppSkeletonKind.circle: AppRadius.pill,
        AppSkeletonKind.hero: AppRadius.xxl,
        AppSkeletonKind.row: AppRadius.lg,
      };
      for (final kind in AppSkeletonKind.values) {
        await pumpUi(tester, _in300(AppSkeleton(kind: kind)));
        expect(
          _decoration(tester, find.byType(AppSkeleton)).borderRadius,
          BorderRadius.circular(radii[kind]!),
          reason: kind.name,
        );
      }
    });

    forEachPalette((scheme, brightness) {
      testWidgets('fill is the border role in ${scheme.name} '
          '${brightness.name}', (tester) async {
        await pumpUi(
          tester,
          _in300(const AppSkeleton(kind: AppSkeletonKind.row)),
          scheme: scheme,
          brightness: brightness,
        );
        expect(
          _decoration(tester, find.byType(AppSkeleton)).color,
          AppPalette.of(scheme, brightness).border,
        );
      });
    });

    testWidgets('is static: no frame is scheduled and nothing animates', (
      tester,
    ) async {
      await pumpUi(
        tester,
        _in300(
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppSkeleton(kind: AppSkeletonKind.hero),
              AppSkeleton(kind: AppSkeletonKind.row),
              AppSkeleton(kind: AppSkeletonKind.line),
              AppSkeleton(kind: AppSkeletonKind.pill),
              AppSkeleton(kind: AppSkeletonKind.circle),
            ],
          ),
        ),
      );
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('a lone skeleton is excluded from semantics', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        _in300(const AppSkeleton(kind: AppSkeletonKind.row)),
      );
      final nodes = semanticsNodesWhere(
        tester,
        (_, data) => data.label.isNotEmpty,
      );
      expect(nodes, isEmpty);
      handle.dispose();
    });
  });

  group('V-SYS-2 AppSkeletonGroup', () {
    testWidgets('exposes exactly one "Loading" node and excludes children', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        _in300(
          const AppSkeletonGroup(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppSkeleton(kind: AppSkeletonKind.hero),
                AppSkeleton(kind: AppSkeletonKind.row),
                AppSkeleton(kind: AppSkeletonKind.row),
                // A would-be-labelled child must be excluded too.
                Text('hidden child text'),
              ],
            ),
          ),
        ),
      );
      final loading = semanticsNodesLabelled(tester, 'Loading');
      expect(loading, hasLength(1));
      expect(loading.single.getSemanticsData().label, 'Loading');
      expect(loading.single.childrenCount, 0);
      expect(semanticsNodesLabelled(tester, 'hidden child text'), isEmpty);
      handle.dispose();
    });

    testWidgets('A11Y-SYS-1: the node is not a live region (nothing is '
        'announced when it appears)', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        _in300(
          const AppSkeletonGroup(child: AppSkeleton(kind: AppSkeletonKind.row)),
        ),
      );
      final node = semanticsNodesLabelled(tester, 'Loading').single;
      expect(node.getSemanticsData().flagsCollection.isLiveRegion, isFalse);
      handle.dispose();
    });

    testWidgets('A11Y-SYS-1: a custom label names the group instead of '
        '"Loading"', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        _in300(
          const AppSkeletonGroup(
            label: 'Loading places',
            child: AppSkeleton(kind: AppSkeletonKind.row),
          ),
        ),
      );
      final nodes = semanticsNodesLabelled(tester, 'Loading');
      expect(nodes, hasLength(1));
      expect(nodes.single.getSemanticsData().label, 'Loading places');
      expect(
        nodes.single.getSemanticsData().flagsCollection.isLiveRegion,
        isFalse,
      );
      handle.dispose();
    });

    testWidgets('renders the child skeletons', (tester) async {
      await pumpUi(
        tester,
        _in300(
          const AppSkeletonGroup(child: AppSkeleton(kind: AppSkeletonKind.row)),
        ),
      );
      expect(find.byType(AppSkeleton), findsOneWidget);
    });

    for (final scale in [1.0, 1.3, 2.0]) {
      for (final dir in TextDirection.values) {
        testWidgets('no overflow at scale $scale ${dir.name} on 320x640', (
          tester,
        ) async {
          await pumpUi(
            tester,
            const AppSkeletonGroup(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppSkeleton(kind: AppSkeletonKind.hero),
                  AppSkeleton(kind: AppSkeletonKind.row),
                  AppSkeleton(kind: AppSkeletonKind.row),
                ],
              ),
            ),
            size: _small,
            textScale: scale,
            textDirection: dir,
          );
          expectNoOverflow(tester);
        });
      }
    }
  });

  group('V-SYS-2 AppLoadingSwitcher', () {
    testWidgets('not loading from the start: content at once, no skeleton', (
      tester,
    ) async {
      await _show(tester, false);
      expect(_content, findsOneWidget);
      expect(_skeleton, findsNothing);
    });

    testWidgets('loading at the start: blank (no skeleton) until the delay', (
      tester,
    ) async {
      await _show(tester, true);
      expect(_skeleton, findsNothing);
      expect(_content, findsNothing);
      await _elapse(tester, AppMotion.skeletonDelay.inMilliseconds - 1);
      expect(_skeleton, findsNothing);
      expect(_content, findsNothing);
    });

    testWidgets('loading shorter than the delay: skeleton is never shown', (
      tester,
    ) async {
      await _show(tester, true);
      await _elapse(tester, 100);
      expect(_skeleton, findsNothing);
      await _show(tester, false);
      expect(_content, findsOneWidget);
      expect(_skeleton, findsNothing);
      // The cancelled delay timer must not show the skeleton later.
      await _elapse(tester, 1000);
      expect(_skeleton, findsNothing);
      expect(_content, findsOneWidget);
    });

    testWidgets('loading past the delay: skeleton appears at the delay', (
      tester,
    ) async {
      await _show(tester, true);
      await _elapse(tester, AppMotion.skeletonDelay.inMilliseconds - 1);
      expect(_skeleton, findsNothing);
      await _elapse(tester, 1);
      expect(_skeleton, findsOneWidget);
      expect(_content, findsNothing);
    });

    testWidgets('the skeleton group exposes the "Loading" label', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _show(tester, true);
      await _elapse(tester, AppMotion.skeletonDelay.inMilliseconds);
      expect(semanticsNodesLabelled(tester, 'Loading'), hasLength(1));
      handle.dispose();
    });

    testWidgets('A11Y-SYS-1: semanticLabel passes through to the skeleton '
        'group', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        uiApp(
          const Scaffold(
            body: Center(
              child: AppLoadingSwitcher(
                loading: true,
                semanticLabel: 'Loading events',
                skeleton: AppSkeleton(kind: AppSkeletonKind.line, width: 100),
                child: Text('CONTENT'),
              ),
            ),
          ),
        ),
      );
      await _elapse(tester, AppMotion.skeletonDelay.inMilliseconds);
      final nodes = semanticsNodesLabelled(tester, 'Loading');
      expect(nodes, hasLength(1));
      expect(nodes.single.getSemanticsData().label, 'Loading events');
      handle.dispose();
    });

    testWidgets('A11Y-SYS-1: loading, skeleton and content announce nothing', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final log = AnnouncementLog(tester);
      await _show(tester, true);
      await _elapse(tester, AppMotion.skeletonDelay.inMilliseconds);
      expect(_skeleton, findsOneWidget);
      expect(
        semanticsNodesWhere(
          tester,
          (_, data) => data.flagsCollection.isLiveRegion,
        ),
        isEmpty,
        reason: 'no live region anywhere while the skeleton shows',
      );
      await _show(tester, false);
      await _elapse(tester, AppMotion.skeletonMinShow.inMilliseconds);
      expect(_content, findsOneWidget);
      expect(log.entries, isEmpty);
      handle.dispose();
    });

    testWidgets('skeleton stays for skeletonMinShow even if loading ends '
        'right after it appears', (tester) async {
      await _show(tester, true);
      await _elapse(tester, AppMotion.skeletonDelay.inMilliseconds);
      expect(_skeleton, findsOneWidget);
      await _show(tester, false); // 10 ms later, effectively.
      expect(_skeleton, findsOneWidget);
      expect(_content, findsNothing);
      await _elapse(tester, AppMotion.skeletonMinShow.inMilliseconds - 1);
      expect(_skeleton, findsOneWidget, reason: 'one ms short of min show');
      expect(_content, findsNothing);
      await _elapse(tester, 1);
      expect(_skeleton, findsNothing);
      expect(_content, findsOneWidget);
    });

    testWidgets('loading that outlasts minShow switches to content at once', (
      tester,
    ) async {
      await _show(tester, true);
      await _elapse(tester, AppMotion.skeletonDelay.inMilliseconds);
      await _elapse(tester, AppMotion.skeletonMinShow.inMilliseconds + 200);
      expect(_skeleton, findsOneWidget);
      await _show(tester, false);
      expect(_skeleton, findsNothing);
      expect(_content, findsOneWidget);
    });

    testWidgets('content then stays after the min-show timer has fired', (
      tester,
    ) async {
      await _show(tester, true);
      await _elapse(tester, AppMotion.skeletonDelay.inMilliseconds);
      await _show(tester, false);
      await _elapse(tester, AppMotion.skeletonMinShow.inMilliseconds);
      await _elapse(tester, 2000);
      expect(_content, findsOneWidget);
      expect(_skeleton, findsNothing);
    });

    testWidgets('reload: content stays during the delay, then the skeleton '
        'replaces it', (tester) async {
      await _show(tester, false);
      await _show(tester, true);
      expect(_content, findsOneWidget);
      await _elapse(tester, AppMotion.skeletonDelay.inMilliseconds - 1);
      expect(_content, findsOneWidget);
      expect(_skeleton, findsNothing);
      await _elapse(tester, 1);
      expect(_skeleton, findsOneWidget);
      expect(_content, findsNothing);
    });

    testWidgets('quick reload: content never flickers to a skeleton', (
      tester,
    ) async {
      await _show(tester, false);
      await _show(tester, true);
      await _elapse(tester, 100);
      await _show(tester, false);
      await _elapse(tester, 1000);
      expect(_content, findsOneWidget);
      expect(_skeleton, findsNothing);
    });

    testWidgets('skeleton then content have no animation (no layout shift '
        'frames)', (tester) async {
      await _show(tester, true);
      await _elapse(tester, AppMotion.skeletonDelay.inMilliseconds);
      await _show(tester, false);
      await _elapse(tester, AppMotion.skeletonMinShow.inMilliseconds);
      expect(tester.hasRunningAnimations, isFalse);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('disposing while waiting leaves no pending timers', (
      tester,
    ) async {
      await _show(tester, true);
      await tester.pumpWidget(const SizedBox());
      // The framework verifies no timer is pending when the test ends.
    });
  });
}
