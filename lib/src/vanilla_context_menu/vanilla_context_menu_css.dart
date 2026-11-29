// Port of vanilla-context-menu 1.4.2 (MIT, Stan Georgian) — the CSS module
// (context-menu styles) that the JS build injects through style-loader.

import 'package:web/web.dart' as web;

/// Id of the `<style>` element created by [injectVanillaContextMenuCss].
const String vanillaContextMenuCssStyleId = 'vanilla-context-menu-css';

/// The stylesheet that vanilla-context-menu 1.4.2 injects (CSS module with the
/// hashed class names of the build, see `style` in
/// `package:fabric_dart/vanilla_context_menu.dart`).
///
/// Identical to the file `lib/css/vanilla_context_menu.css` of this package, which a web build
/// serves at `packages/fabric_dart/css/vanilla_context_menu.css` (use it with a `<link rel="stylesheet">`
/// instead of this constant if you prefer).
const String vanillaContextMenuCss = r'''
/* vanilla-context-menu 1.4.2 (MIT, Stan Georgian) — the stylesheet the JS build
   injects at load time (CSS module, hashed class names kept as in the build). */
.PJsSKU2kCXjeIsVSdFoI {
  font-family: "Open Sans", sans-serif;
  position: fixed;
  z-index: 10000;
  width: 150px;
  transform: scale(0);
  transition-property: transform;
  transition-timing-function: ease-in-out;
}
.novl09c_yWe4MBqKpWyN {
  background: #1b1a1a;
}
.novl09c_yWe4MBqKpWyN hr {
  background-color: #555;
}
.novl09c_yWe4MBqKpWyN > *:not(hr) {
  color: #eee;
}
.novl09c_yWe4MBqKpWyN > *:not(hr):hover {
  background: #555;
}
.F5LtzLqHVYZuI1H_SR9q {
  background: #fff;
}
.F5LtzLqHVYZuI1H_SR9q hr {
  background-color: #e4e4e4;
}
.F5LtzLqHVYZuI1H_SR9q > *:not(hr) {
  color: #262626;
}
.F5LtzLqHVYZuI1H_SR9q > *:not(hr):hover {
  background: #e4e4e4;
}
.PJsSKU2kCXjeIsVSdFoI.ibAEWR3dINCWDsWq1G2P {
  transform: scale(1);
}
.PJsSKU2kCXjeIsVSdFoI hr {
  margin: 2px 0;
  height: 1px;
  border: 0;
}
.PJsSKU2kCXjeIsVSdFoI > *:not(hr) {
  padding: 8px 10px;
  font-size: 15px;
  cursor: pointer;
  display: flex;
  align-items: center;
  gap: 5px;
}
.PJsSKU2kCXjeIsVSdFoI .gfl6YXq1tuGnYKHXwDHP {
  display: flex;
  align-items: center;
  justify-content: center;
}
.PJsSKU2kCXjeIsVSdFoI .gfl6YXq1tuGnYKHXwDHP > * {
  margin: 0;
  padding: 0;
  font-size: 16px;
}
.PJsSKU2kCXjeIsVSdFoI .QkRci5U3hKz5RODdOkco {
  line-height: 21px;
  font-size: 26px;
  position: relative;
  margin-left: auto;
}
''';

/// Injects [vanillaContextMenuCss] into `document.head` as a
/// `<style id="vanilla-context-menu-css">` element (appended, like style-loader does).
/// Idempotent: does nothing when an element with that id already exists.
/// [nonce] is set as the `nonce` attribute (Content-Security-Policy).
void injectVanillaContextMenuCss({String? nonce}) {
  if (web.document.getElementById(vanillaContextMenuCssStyleId) != null) return;
  final style = web.document.createElement('style') as web.HTMLStyleElement;
  style.id = vanillaContextMenuCssStyleId;
  if (nonce != null) style.setAttribute('nonce', nonce);
  style.append(web.document.createTextNode(vanillaContextMenuCss));
  (web.document.head ?? web.document.documentElement!).append(style);
}
