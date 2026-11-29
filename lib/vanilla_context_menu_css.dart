/// Opt-in stylesheet of the vanilla-context-menu 1.4.2 port: the CSS that the
/// JS build injects. Only this library references the CSS string, so it is
/// tree-shaken away from applications that do not import it.
///
/// ```dart
/// import 'package:fabric_dart/vanilla_context_menu_css.dart';
///
/// injectVanillaContextMenuCss(); // once; idempotent
/// ```
library;

export 'src/vanilla_context_menu/vanilla_context_menu_css.dart';
