import 'package:flutter/foundation.dart';

/// Whether the on-screen keyboard is up.
///
/// Published by [MainShell], which can read `MediaQuery.viewInsets`. Nested
/// page Scaffolds lose the inset, so pages listen to this instead of reading
/// MediaQuery directly.
final ValueNotifier<bool> keyboardVisible = ValueNotifier<bool>(false);
