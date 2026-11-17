import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// All semantics nodes of the current tree (depth first) that satisfy [test].
/// Requires `tester.ensureSemantics()` to be active.
List<SemanticsNode> semanticsNodesWhere(
  WidgetTester tester,
  bool Function(SemanticsNode node, SemanticsData data) test,
) {
  final root =
      tester
          .binding
          .renderViews
          .first
          .owner
          ?.semanticsOwner
          ?.rootSemanticsNode ??
      (throw StateError('Semantics are not enabled'));
  final found = <SemanticsNode>[];
  void visit(SemanticsNode node) {
    if (test(node, node.getSemanticsData())) found.add(node);
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  visit(root);
  return found;
}

/// Semantics nodes whose label contains [text].
List<SemanticsNode> semanticsNodesLabelled(WidgetTester tester, String text) =>
    semanticsNodesWhere(tester, (_, data) => data.label.contains(text));

/// One announcement sent over `SystemChannels.accessibility`.
class CapturedAnnouncement {
  const CapturedAnnouncement(this.message, this.assertive);

  final String message;
  final bool assertive;

  @override
  String toString() => '${assertive ? 'assertive' : 'polite'}: $message';
}

/// Records `announce` events sent through `SystemChannels.accessibility`
/// (`SemanticsService.sendAnnouncement`). The assertiveness key is only sent
/// for assertive announcements (index 1).
class AnnouncementLog {
  AnnouncementLog(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<dynamic>(
      SystemChannels.accessibility,
      (dynamic message) async {
        final map = message as Map<dynamic, dynamic>;
        if (map['type'] == 'announce') {
          final data = map['data'] as Map<dynamic, dynamic>;
          entries.add(
            CapturedAnnouncement(
              data['message'] as String,
              data['assertiveness'] == Assertiveness.assertive.index,
            ),
          );
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<dynamic>(
            SystemChannels.accessibility,
            null,
          ),
    );
  }

  final List<CapturedAnnouncement> entries = [];

  void clear() => entries.clear();
}
