// Port of vanilla-context-menu 1.4.2 (MIT, Stan Georgian) — interfaces.
import 'package:web/web.dart' as web;

/// Callback of a menu item. Receives the `contextmenu` event that opened the
/// (root) context menu (`initialContextMenuEvent`).
typedef MenuItemCallback = void Function(web.MouseEvent ev);

/// `'black'` / `'white'` themes of [ConfigurableOptions.theme].
abstract final class Theme {
  static const String black = 'black';
  static const String white = 'white';
}

/// An entry of `menuItems`: a [MenuOption] or the separator [MenuItem.hr]
/// (the string `'hr'` in JS).
sealed class MenuItem {
  const MenuItem();

  /// Separator (`'hr'` in JS), rendered as `<hr>`.
  static const MenuItem hr = MenuSeparator();
}

/// Separator item (`'hr'`). Use [MenuItem.hr].
final class MenuSeparator extends MenuItem {
  const MenuSeparator();

  @override
  String toString() => 'hr';
}

/// A clickable menu option.
final class MenuOption extends MenuItem {
  MenuOption({
    required this.label,
    this.callback,
    this.iconClass,
    this.iconHTML,
    this.nestedMenu,
    this.preventCloseOnClick,
  });

  /// Text of the option (HTML-escaped when rendered).
  String label;

  /// Called on click with the `contextmenu` event that opened the menu.
  MenuItemCallback? callback;

  /// Classes of an `<i>` icon (e.g. `'fa fa-scissors'`).
  String? iconClass;

  /// Raw HTML of the icon (sanitized with the bundled DOMPurify port).
  String? iconHTML;

  /// Items of a nested menu, opened when this option is clicked.
  List<MenuItem>? nestedMenu;

  /// Overrides [ConfigurableOptions.preventCloseOnClick] for this option.
  bool? preventCloseOnClick;

  /// `_id` in JS: assigned by `updateOptions` (`Date.now() + index`); the
  /// rendered element id is `context-menu-item-<$id>`.
  int? $id;
}

/// Options accepted by `VanillaContextMenu` / `updateOptions`.
class ConfigurableOptions {
  ConfigurableOptions({
    required this.scope,
    required this.menuItems,
    this.theme,
    this.transitionDuration,
    this.customClass,
    this.customThemeClass,
    this.preventCloseOnClick,
  });

  /// Element whose `oncontextmenu` opens the menu (also the area the menu is
  /// kept inside of).
  web.Element scope;

  List<MenuItem> menuItems;

  /// [Theme.black] (default) or [Theme.white].
  String? theme;

  /// Duration of the open transition in ms (default 200).
  int? transitionDuration;

  /// Extra class added to the menu element.
  String? customClass;

  /// Replaces the theme class.
  String? customThemeClass;

  /// Keeps the menu open after an option is clicked (default false).
  bool? preventCloseOnClick;
}

/// Options that cannot be configured (`CoreOptions`).
class CoreOptions {
  CoreOptions({required this.transformOrigin});

  List<String> transformOrigin;
}

/// Resulting options of an instance (`ConfigurableOptions & CoreOptions`;
/// the JS object starts empty and is filled by `updateOptions`).
class Options {
  web.Element? scope;
  List<MenuItem> menuItems = [];
  String? theme;
  int? transitionDuration;
  String? customClass;
  String? customThemeClass;
  bool? preventCloseOnClick;
  List<String>? transformOrigin;

  /// `Object.assign({}, this.options, {menuItems})`.
  ConfigurableOptions toConfigurableOptions(List<MenuItem> menuItems) =>
      ConfigurableOptions(
        scope: scope!,
        menuItems: menuItems,
        theme: theme,
        transitionDuration: transitionDuration,
        customClass: customClass,
        customThemeClass: customThemeClass,
        preventCloseOnClick: preventCloseOnClick,
      );
}
