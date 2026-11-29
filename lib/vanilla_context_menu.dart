/// Pure-Dart (package:web) port of
/// [vanilla-context-menu](https://github.com/GeorgianStan/vanilla-context-menu)
/// 1.4.2 (MIT, Stan Georgian).
///
/// Independent from the Fabric port: it is not exported by
/// `package:fabric_dart/fabric_dart.dart`.
///
/// This library injects no CSS (the JS build does). Style the menu with your
/// own CSS (class names in [style]), link
/// `packages/fabric_dart/css/vanilla_context_menu.css`, or call
/// `injectVanillaContextMenuCss()` from
/// `package:fabric_dart/vanilla_context_menu_css.dart`.
library;

export 'src/vanilla_context_menu/context_menu_core.dart' show ContextMenuCore;
export 'src/vanilla_context_menu/dom_purify.dart' show DOMPurify;
export 'src/vanilla_context_menu/interfaces.dart';
export 'src/vanilla_context_menu/nested_context_menu.dart'
    show NestedContextMenu;
export 'src/vanilla_context_menu/normalize_position.dart'
    show normalizePozition, NormalizedPosition;
export 'src/vanilla_context_menu/style.dart' show style;
export 'src/vanilla_context_menu/vanilla_context_menu.dart'
    show VanillaContextMenu;
