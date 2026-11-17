import 'dart:ui' show SemanticsRole;

import 'package:flutter/widgets.dart';

/// Names a mutually exclusive selection group for assistive technology
/// (a11y A11Y-GLB-1, SET-3/SET-8/PL-8). Children keep their own semantics
/// nodes (`inMutuallyExclusiveGroup: true`); this adds the group node and its
/// [label], announced once when focus enters the group.
class AppRadioGroup extends StatelessWidget {
  const AppRadioGroup({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      role: SemanticsRole.radioGroup,
      explicitChildNodes: true,
      child: child,
    );
  }
}
