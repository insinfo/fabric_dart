// Port of vanilla-context-menu 1.4.2 (MIT, Stan Georgian) — the base class
// shared by `VanillaContextMenu` and `NestedContextMenu`.
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'dom_purify.dart';
import 'interfaces.dart';
import 'nested_context_menu.dart';
import 'style.dart';
import 'template.dart';

/// Base of the context menus (`ContextMenuCore`).
abstract class ContextMenuCore {
  ContextMenuCore();

  // will be used in the template
  final Map<String, String> _style = style;
  List<MenuItem> _templateMenuItems = [];

  final CoreOptions _coreOptions =
      CoreOptions(transformOrigin: ['top', 'left']);

  // default values for the configurable options
  static const String _defaultTheme = Theme.black;
  static const int _defaultTransitionDuration = 200;

  /// The resulting options (configurable + core).
  final Options options = Options();

  /// The `contextmenu` event that opened the menu; passed to the item
  /// callbacks.
  web.MouseEvent? initialContextMenuEvent;

  /// Sanitizes the `iconHTML` of every option (in place, like the JS).
  List<MenuItem> _sanitizeMenuIcons(List<MenuItem> menuItems) {
    return menuItems.map((item) {
      if (item is MenuOption && item.iconHTML != null) {
        item.iconHTML = DOMPurify.sanitize(item.iconHTML!);
      }
      return item;
    }).toList();
  }

  /// Wraps the callback of the options with a `nestedMenu` so that, after the
  /// original callback, a [NestedContextMenu] is opened next to the option.
  List<MenuItem> _bindCallbacksToNestedMenuItems(List<MenuItem> menuItems) {
    for (final item in menuItems
        .where((item) => item is MenuOption && item.nestedMenu != null)
        .cast<MenuOption>()) {
      final initialCallback = item.callback;
      item.callback = (ev) {
        if (initialCallback != null) initialCallback(ev);
        NestedContextMenu(
          options.toConfigurableOptions(item.nestedMenu!),
          ev,
          web.document.getElementById('context-menu-item-${item.$id}')!,
        );
      };
    }
    return menuItems;
  }

  /// Gives every option (recursively) its `_id` (`Date.now() + index`).
  void _addIdToMenuItems(List<MenuItem> menuItems) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final options = menuItems.whereType<MenuOption>().toList();
    for (var index = 0; index < options.length; index++) {
      final item = options[index];
      item.$id = now + index;
      if (item.nestedMenu != null) _addIdToMenuItems(item.nestedMenu!);
    }
  }

  /// Applies the transition, transform origin, theme and custom classes.
  ///
  /// [isLeft] — the menu was moved left to fit the scope (origin `right`);
  /// [isTop] — it was moved up (origin `bottom`).
  void applyStyleOnContextMenu(
      web.HTMLElement contextMenu, bool isLeft, bool isTop) {
    contextMenu.style.transitionDuration = '${options.transitionDuration}ms';

    // set the transition origin based on it's position
    final transformOrigin = List<String>.from(options.transformOrigin!);

    if (isLeft) transformOrigin[1] = 'right';
    if (isTop) transformOrigin[0] = 'bottom';

    contextMenu.style.transformOrigin = transformOrigin.join(' ');

    // apply theme or custom css class
    if (options.customThemeClass != null &&
        options.customThemeClass!.isNotEmpty) {
      contextMenu.classList.add(options.customThemeClass!);
    } else {
      contextMenu.classList
          .add(_style['context-menu--${options.theme}-theme'] ?? 'undefined');
    }

    if (options.customClass != null && options.customClass!.isNotEmpty) {
      contextMenu.classList.add(options.customClass!);
    }
  }

  /// Renders the template and returns the menu element (not attached).
  web.HTMLElement buildContextMenu() {
    final wrapper = web.document.createElement('div');
    wrapper.innerHTML = contextMenuTemplate(_templateMenuItems, _style).toJS;
    return wrapper.children.item(0)! as web.HTMLElement;
  }

  /// Merges [configurableOptions] into [options] (defaults first, then the
  /// given options, then the core options).
  void updateOptions(ConfigurableOptions configurableOptions) {
    // extend default options and bind the default callback to the nested menu
    // items
    final sanitizedMenuItems =
        _sanitizeMenuIcons(configurableOptions.menuItems);
    final menuItems = _bindCallbacksToNestedMenuItems(sanitizedMenuItems);
    _addIdToMenuItems(menuItems);

    // Object.assign(this.options, this.#defaultOptions)
    options
      ..theme = _defaultTheme
      ..transitionDuration = _defaultTransitionDuration;

    // Object.assign(this.options, {...configurableOptions, menuItems})
    options
      ..scope = configurableOptions.scope
      ..menuItems = menuItems;
    if (configurableOptions.theme != null) {
      options.theme = configurableOptions.theme;
    }
    if (configurableOptions.transitionDuration != null) {
      options.transitionDuration = configurableOptions.transitionDuration;
    }
    if (configurableOptions.customClass != null) {
      options.customClass = configurableOptions.customClass;
    }
    if (configurableOptions.customThemeClass != null) {
      options.customThemeClass = configurableOptions.customThemeClass;
    }
    if (configurableOptions.preventCloseOnClick != null) {
      options.preventCloseOnClick = configurableOptions.preventCloseOnClick;
    }

    // Object.assign(this.options, this.#coreOptions)
    options.transformOrigin = _coreOptions.transformOrigin;

    _templateMenuItems = options.menuItems;
  }

  /// `item.preventCloseOnClick ?? this.options.preventCloseOnClick ?? false`.
  bool preventCloseOnClickOf(MenuOption item) =>
      item.preventCloseOnClick ?? options.preventCloseOnClick ?? false;
}

/// `element.onclick = handler` / `element.oncontextmenu = handler`.
void setClickHandler(web.HTMLElement element, void Function() handler) {
  element.onclick = ((web.Event _) => handler()).toJS;
}

void preventContextMenu(web.HTMLElement element) {
  element.oncontextmenu = ((web.Event e) => e.preventDefault()).toJS;
}
