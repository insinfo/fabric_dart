// Port of vanilla-context-menu 1.4.2 (MIT, Stan Georgian) — the compiled pug
// template (context-menu.pug) and the pug runtime helpers it uses
// (`attr`, `classes`, `escape`).
import 'interfaces.dart';

final RegExp _matchHtml = RegExp(r'["&<>]');

/// pug runtime `escape`.
String pugEscape(String html) {
  final match = _matchHtml.firstMatch(html);
  if (match == null) return html;

  final result = StringBuffer();
  var lastIndex = 0;
  int i;
  String escape;
  for (i = match.start; i < html.length; i++) {
    switch (html.codeUnitAt(i)) {
      case 34:
        escape = '&quot;';
        break;
      case 38:
        escape = '&amp;';
        break;
      case 60:
        escape = '&lt;';
        break;
      case 62:
        escape = '&gt;';
        break;
      default:
        continue;
    }
    if (lastIndex != i) result.write(html.substring(lastIndex, i));
    lastIndex = i + 1;
    result.write(escape);
  }
  if (lastIndex != i) {
    result.write(html.substring(lastIndex, i));
  }
  return result.toString();
}

/// pug runtime `classes` (array form with an `escaping` array).
String pugClasses(List<String> val, List<bool> escaping) {
  var classString = '';
  var padding = '';
  for (var i = 0; i < val.length; i++) {
    var className = val[i];
    if (className.isEmpty) continue;
    if (i < escaping.length && escaping[i]) className = pugEscape(className);
    classString = classString + padding + className;
    padding = ' ';
  }
  return classString;
}

/// pug runtime `attr` for string values.
String pugAttr(String key, String? val, bool escaped, bool terse) {
  if (val == null || (val.isEmpty && (key == 'class' || key == 'style'))) {
    return '';
  }
  return ' $key="${escaped ? pugEscape(val) : val}"';
}

/// Renders the menu markup (`template({menuItems, style})`).
String contextMenuTemplate(
    List<MenuItem> menuItems, Map<String, String> style) {
  final buf = StringBuffer();
  buf
    ..write('<div')
    ..write(pugAttr(
        'class', pugClasses(['${style['context-menu']}'], [true]), false, true))
    ..write('> ');
  for (final item in menuItems) {
    switch (item) {
      case MenuSeparator():
        buf.write('<hr>');
      case MenuOption():
        buf
          ..write('<div')
          ..write(pugAttr('id', 'context-menu-item-${item.$id}', true, true))
          ..write('> ');
        if (_truthy(item.iconClass) || _truthy(item.iconHTML)) {
          buf
            ..write('<span')
            ..write(pugAttr(
                'class',
                pugClasses(['${style['menu-item-icon']}'], [true]),
                false,
                true))
            ..write('>');
          if (_truthy(item.iconClass)) {
            buf
              ..write('<i')
              ..write(pugAttr(
                  'class', pugClasses([item.iconClass!], [true]), false, true))
              ..write('></i>');
          }
          if (_truthy(item.iconHTML)) buf.write(item.iconHTML);
          buf.write('</span>');
        }
        buf.write('<span>${pugEscape(item.label)}</span>');
        if (item.nestedMenu != null) {
          buf
            ..write('<span')
            ..write(pugAttr(
                'class',
                pugClasses(['${style['nested-menu-arrow']}'], [true]),
                false,
                true))
            ..write('>&#x203A;</span>');
        }
        buf.write('</div>');
    }
  }
  buf.write('</div>');
  return buf.toString();
}

bool _truthy(String? s) => s != null && s.isNotEmpty;
