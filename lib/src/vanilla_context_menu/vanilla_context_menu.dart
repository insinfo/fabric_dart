// Port of vanilla-context-menu 1.4.2 (MIT, Stan Georgian) — VanillaContextMenu.
import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import 'context_menu_core.dart';
import 'interfaces.dart';
import 'normalize_position.dart';
import 'style.dart';

/// Custom context menu opened by the `contextmenu` event of
/// [ConfigurableOptions.scope].
///
/// ```dart
/// VanillaContextMenu(ConfigurableOptions(
///   scope: web.document.querySelector('main')!,
///   menuItems: [
///     MenuOption(label: 'Copy', callback: (ev) {/* ... */}),
///     MenuItem.hr,
///     MenuOption(label: 'Cut', iconClass: 'fa fa-scissors', callback: cut),
///   ],
/// ));
/// ```
///
/// PORT NOTE: unlike the JS build, no stylesheet is injected (see
/// `package:fabric_dart/vanilla_context_menu_css.dart`).
class VanillaContextMenu extends ContextMenuCore {
  VanillaContextMenu(ConfigurableOptions configurableOptions) {
    updateOptions(configurableOptions);

    // bind the required event listeners
    (options.scope! as JSObject)['oncontextmenu'] = _onShowContextMenuJs;

    // add a click event listener to create a modal effect for the context menu
    // and close it if the user clicks outside of it
    web.document.addEventListener('click', _onDocumentClickJs);
  }

  late final JSFunction _onShowContextMenuJs =
      ((web.MouseEvent event) => _onShowContextMenu(event)).toJS;

  late final JSFunction _onDocumentClickJs =
      ((web.Event event) => _onDocumentClick(event)).toJS;

  /// Removes the nested menus and the (first) context menu of the document.
  void _closeContextMenu() {
    _closeNestedContextMenus();
    web.document.querySelector('.${style['context-menu']}')?.remove();
  }

  void _closeNestedContextMenus() {
    final nested = web.document
        .querySelectorAll('.${style['context-menu']}.nested-context-menu');
    for (var i = 0; i < nested.length; i++) {
      (nested.item(i) as web.Element?)?.remove();
    }
  }

  void _bindCallbacks(web.HTMLElement htmlEl) {
    final menuItems = options.menuItems;
    for (var index = 0; index < menuItems.length; index++) {
      final menuItem = menuItems[index];
      if (menuItem is! MenuOption || menuItem.callback == null) continue;
      setClickHandler(htmlEl.children.item(index)! as web.HTMLElement, () {
        menuItem.callback!(initialContextMenuEvent!);

        // do not close the menu if set
        final preventCloseOnClick = preventCloseOnClickOf(menuItem);
        if (!preventCloseOnClick) _closeContextMenu();
      });
    }
  }

  void _onShowContextMenu(web.MouseEvent event) {
    event.preventDefault();
    event.stopPropagation();

    // store the context event for later use
    initialContextMenuEvent = event;

    // the current context menu should disappear when a new one is displayed
    _closeContextMenu();

    final contextMenu = buildContextMenu();

    // the context menu needs to be in the DOM to compute its size
    web.document.querySelector('body')!.append(contextMenu);

    final mouseX = event.clientX.toDouble();
    final mouseY = event.clientY.toDouble();

    final normalized =
        normalizePozition((x: mouseX, y: mouseY), contextMenu, options.scope!);
    final normalizedX = normalized.normalizedX;
    final normalizedY = normalized.normalizedY;

    contextMenu.style.top = '${jsNumberToString(normalizedY)}px';
    contextMenu.style.left = '${jsNumberToString(normalizedX)}px';

    // apply the theme, the transition and the transform origin
    applyStyleOnContextMenu(
        contextMenu, mouseX != normalizedX, mouseY != normalizedY);

    // disable the default context menu on the menu itself
    preventContextMenu(contextMenu);

    _bindCallbacks(contextMenu);

    // the visibility class is added after the element is rendered so the
    // transition runs
    Timer(Duration.zero, () {
      contextMenu.classList.add(style['visible']!);
    });
  }

  void _onDocumentClick(web.Event event) {
    final target = event.target;
    // PORT NOTE: the JS calls `event.target.closest(...)` directly (throws
    // for non-element targets); non-element targets close the menu here.
    final clickedInside = target != null &&
        (target as JSObject).instanceOfString('Element') &&
        (target as web.Element).closest('.${style['context-menu']}') != null;
    if (!clickedInside) _closeContextMenu();
  }

  /// Removes the event listeners (the menu no longer opens on the scope).
  void off() {
    web.document.removeEventListener('click', _onDocumentClickJs);
    (options.scope! as JSObject)['oncontextmenu'] = null;
  }
}
