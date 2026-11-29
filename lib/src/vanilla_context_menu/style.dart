// Port of vanilla-context-menu 1.4.2 (MIT, Stan Georgian) — CSS module locals.
//
// PORT NOTE: the JS build injects its stylesheet (a `<style>` appended to
// `document.head` by style-loader) as soon as the script is loaded. This port
// does NOT inject anything: the CSS is opt-in, so applications using their own
// styles do not ship it. Use `lib/css/vanilla_context_menu.css` (served at
// `packages/fabric_dart/css/vanilla_context_menu.css`) with a `<link>`, or call
// `injectVanillaContextMenuCss()` from
// `package:fabric_dart/vanilla_context_menu_css.dart`.

/// Class names of the CSS module (`locals`), identical to the JS build so
/// existing stylesheets keep matching.
const Map<String, String> style = {
  'context-menu': 'PJsSKU2kCXjeIsVSdFoI',
  'context-menu--black-theme': 'novl09c_yWe4MBqKpWyN',
  'context-menu--white-theme': 'F5LtzLqHVYZuI1H_SR9q',
  'visible': 'ibAEWR3dINCWDsWq1G2P',
  'menu-item-icon': 'gfl6YXq1tuGnYKHXwDHP',
  'nested-menu-arrow': 'QkRci5U3hKz5RODdOkco',
};
