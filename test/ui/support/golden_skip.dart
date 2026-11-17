import 'dart:io';

/// Goldens are generated and compared on Linux only (CI runs ubuntu-latest);
/// macOS renders shadows and anti-aliasing differently. See AGENTS.md.
/// Pass `skip: !isGoldenPlatform` to golden-only `testWidgets`.
final bool isGoldenPlatform = Platform.isLinux;
