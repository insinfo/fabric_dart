// Port of vanilla-context-menu 1.4.2 (MIT, Stan Georgian) — NestedContextMenu.
import 'dart:async';

import 'package:web/web.dart' as web;

import 'context_menu_core.dart';
import 'interfaces.dart';
import 'normalize_position.dart';
import 'style.dart';

/// Sub menu opened next to an option that has a `nestedMenu`.
class NestedContextMenu extends ContextMenuCore {
  /// [initialContextMenuEvent] is the event that opened the root menu;
  /// [parentEl] the option element the sub menu is opened next to.
  NestedContextMenu(ConfigurableOptions configurableOptions,
      web.MouseEvent initialContextMenuEvent, web.Element parentEl) {
    updateOptions(configurableOptions);
    _renderContextMenu(initialContextMenuEvent, parentEl);
  }

  /// Removes the (first) nested menu of the document.
  void _closeNestedContextMenu() {
    web.document
        .querySelector('.${style['context-menu']}.nested-context-menu')
        ?.remove();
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
        if (!preventCloseOnClick) {
          _closeNestedContextMenu();
          // close the root menu too
          web.document.querySelector('.${style['context-menu']}')?.remove();
        }
      });
    }
  }

  void _renderContextMenu(web.MouseEvent event, web.Element parentEl) {
    initialContextMenuEvent = event;

    // close any other nested context menu that may be open
    _closeNestedContextMenu();

    final contextMenu = buildContextMenu();
    contextMenu.classList.add('nested-context-menu');

    web.document.querySelector('body')!.append(contextMenu);

    applyStyleOnContextMenu(contextMenu, false, false);

    final rect = parentEl.getBoundingClientRect();
    final normalized =
        normalizePozition((x: rect.x, y: rect.y), contextMenu, options.scope!);
    var normalizedX = normalized.normalizedX;
    final normalizedY = normalized.normalizedY;

    // place the nested menu next to its parent option
    normalizedX += contextMenu.clientWidth;

    contextMenu.style.top = '${jsNumberToString(normalizedY)}px';
    contextMenu.style.left = '${jsNumberToString(normalizedX)}px';

    // disable the default context menu on the menu itself
    preventContextMenu(contextMenu);

    _bindCallbacks(contextMenu);

    // the visibility class is added after the element is rendered so the
    // transition runs
    Timer(Duration.zero, () {
      contextMenu.classList.add(style['visible']!);
    });
  }
}
