import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';

import 'support/semantics_probe.dart';

void main() {
  late BuildContext ctx;

  Future<AnnouncementLog> setUpApp(WidgetTester tester) async {
    final log = AnnouncementLog(tester);
    A11yAnnouncer.reset();
    addTearDown(A11yAnnouncer.reset);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Builder(
          builder: (c) {
            ctx = c;
            return const SizedBox();
          },
        ),
      ),
    );
    return log;
  }

  testWidgets('dedupes the same message within 1 s', (tester) async {
    final log = await setUpApp(tester);
    A11yAnnouncer.announce(ctx, 'Saved');
    await tester.pump(const Duration(milliseconds: 500));
    A11yAnnouncer.announce(ctx, 'Saved');
    await tester.pump();
    expect(log.entries, hasLength(1));
    A11yAnnouncer.reset();
  });

  testWidgets('sends the same text again after 1 s', (tester) async {
    final log = await setUpApp(tester);
    A11yAnnouncer.announce(ctx, 'Saved');
    await tester.pump(const Duration(milliseconds: 1001));
    A11yAnnouncer.announce(ctx, 'Saved');
    await tester.pump();
    expect(log.entries, hasLength(2));
    A11yAnnouncer.reset();
  });

  testWidgets('afterRoutePop sends after 400 ms, not before', (tester) async {
    final log = await setUpApp(tester);
    A11yAnnouncer.announce(ctx, 'Deleted', afterRoutePop: true);
    await tester.pump(const Duration(milliseconds: 399));
    expect(log.entries, isEmpty);
    await tester.pump(const Duration(milliseconds: 2));
    expect(log.entries, hasLength(1));
    A11yAnnouncer.reset();
  });

  testWidgets('drops the 4th pending delayed message', (tester) async {
    final log = await setUpApp(tester);
    for (final m in ['a', 'b', 'c', 'd']) {
      A11yAnnouncer.announce(ctx, m, afterRoutePop: true);
    }
    await tester.pump(const Duration(milliseconds: 401));
    expect(log.entries.map((e) => e.message), ['a', 'b', 'c']);
    A11yAnnouncer.reset();
  });

  testWidgets('assertive flag reaches the channel', (tester) async {
    final log = await setUpApp(tester);
    A11yAnnouncer.announce(ctx, 'Oops', assertive: true);
    A11yAnnouncer.announce(ctx, 'Fine');
    await tester.pump();
    expect(log.entries[0].assertive, isTrue);
    expect(log.entries[1].assertive, isFalse);
    A11yAnnouncer.reset();
  });
}
