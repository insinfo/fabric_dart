// Port of DOMPurify 2.4.0 (Apache-2.0 OR MPL-2.0, Cure53 and other
// contributors), as bundled by vanilla-context-menu 1.4.2 (MIT, Stan Georgian)
// to sanitize `iconHTML`.
//
// PORT NOTE: only what vanilla-context-menu uses is ported: `sanitize(dirty)`
// with a string input and the DEFAULT configuration (no config object, no
// hooks, no `removed` list, no RETURN_DOM / IN_PLACE / WHOLE_DOCUMENT /
// SAFE_FOR_TEMPLATES / custom element handling, no Trusted Types policy —
// that one only changes value types, not values). The allow-lists, regular
// expressions and the element / attribute / namespace checks are the ones of
// the 2.4.0 build.
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

const List<String> _html = [
  'a', 'abbr', 'acronym', 'address', 'area', 'article', 'aside', 'audio',
  'b', //
  'bdi', 'bdo', 'big', 'blink', 'blockquote', 'body', 'br', 'button', 'canvas',
  'caption', 'center', 'cite', 'code', 'col', 'colgroup', 'content', 'data',
  'datalist', 'dd', 'decorator', 'del', 'details', 'dfn', 'dialog', 'dir',
  'div', 'dl', 'dt', 'element', 'em', 'fieldset', 'figcaption', 'figure',
  'font', 'footer', 'form', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'head',
  'header', 'hgroup', 'hr', 'html', 'i', 'img', 'input', 'ins', 'kbd', 'label',
  'legend', 'li', 'main', 'map', 'mark', 'marquee', 'menu', 'menuitem',
  'meter', 'nav', 'nobr', 'ol', 'optgroup', 'option', 'output', 'p', 'picture',
  'pre', 'progress', 'q', 'rp', 'rt', 'ruby', 's', 'samp', 'section', 'select',
  'shadow', 'small', 'source', 'spacer', 'span', 'strike', 'strong', 'style',
  'sub', 'summary', 'sup', 'table', 'tbody', 'td', 'template', 'textarea',
  'tfoot', 'th', 'thead', 'time', 'tr', 'track', 'tt', 'u', 'ul', 'var',
  'video', 'wbr',
];

const List<String> _svg = [
  'svg', 'a', 'altglyph', 'altglyphdef', 'altglyphitem', 'animatecolor', //
  'animatemotion', 'animatetransform', 'circle', 'clippath', 'defs', 'desc',
  'ellipse', 'filter', 'font', 'g', 'glyph', 'glyphref', 'hkern', 'image',
  'line', 'lineargradient', 'marker', 'mask', 'metadata', 'mpath', 'path',
  'pattern', 'polygon', 'polyline', 'radialgradient', 'rect', 'stop', 'style',
  'switch', 'symbol', 'text', 'textpath', 'title', 'tref', 'tspan', 'view',
  'vkern',
];

const List<String> _svgFilters = [
  'feBlend', 'feColorMatrix', 'feComponentTransfer', 'feComposite', //
  'feConvolveMatrix', 'feDiffuseLighting', 'feDisplacementMap',
  'feDistantLight', 'feFlood', 'feFuncA', 'feFuncB', 'feFuncG', 'feFuncR',
  'feGaussianBlur', 'feImage', 'feMerge', 'feMergeNode', 'feMorphology',
  'feOffset', 'fePointLight', 'feSpecularLighting', 'feSpotLight', 'feTile',
  'feTurbulence',
];

const List<String> _svgDisallowed = [
  'animate', 'color-profile', 'cursor', 'discard', 'fedropshadow', //
  'font-face', 'font-face-format', 'font-face-name', 'font-face-src',
  'font-face-uri', 'foreignobject', 'hatch', 'hatchpath', 'mesh',
  'meshgradient', 'meshpatch', 'meshrow', 'missing-glyph', 'script', 'set',
  'solidcolor', 'unknown', 'use',
];

const List<String> _mathMl = [
  'math', 'menclose', 'merror', 'mfenced', 'mfrac', 'mglyph', 'mi', //
  'mlabeledtr', 'mmultiscripts', 'mn', 'mo', 'mover', 'mpadded', 'mphantom',
  'mroot', 'mrow', 'ms', 'mspace', 'msqrt', 'mstyle', 'msub', 'msup',
  'msubsup', 'mtable', 'mtd', 'mtext', 'mtr', 'munder', 'munderover',
];

const List<String> _mathMlDisallowed = [
  'maction', 'maligngroup', 'malignmark', 'mlongdiv', 'mscarries', 'mscarry', //
  'msgroup', 'mstack', 'msline', 'msrow', 'semantics', 'annotation',
  'annotation-xml', 'mprescripts', 'none',
];

const List<String> _text = ['#text'];

const List<String> _htmlAttrs = [
  'accept', 'action', 'align', 'alt', 'autocapitalize', 'autocomplete', //
  'autopictureinpicture', 'autoplay', 'background', 'bgcolor', 'border',
  'capture', 'cellpadding', 'cellspacing', 'checked', 'cite', 'class', 'clear',
  'color', 'cols', 'colspan', 'controls', 'controlslist', 'coords',
  'crossorigin', 'datetime', 'decoding', 'default', 'dir', 'disabled',
  'disablepictureinpicture', 'disableremoteplayback', 'download', 'draggable',
  'enctype', 'enterkeyhint', 'face', 'for', 'headers', 'height', 'hidden',
  'high', 'href', 'hreflang', 'id', 'inputmode', 'integrity', 'ismap', 'kind',
  'label', 'lang', 'list', 'loading', 'loop', 'low', 'max', 'maxlength',
  'media', 'method', 'min', 'minlength', 'multiple', 'muted', 'name', 'nonce',
  'noshade', 'novalidate', 'nowrap', 'open', 'optimum', 'pattern',
  'placeholder', 'playsinline', 'poster', 'preload', 'pubdate', 'radiogroup',
  'readonly', 'rel', 'required', 'rev', 'reversed', 'role', 'rows', 'rowspan',
  'spellcheck', 'scope', 'selected', 'shape', 'size', 'sizes', 'span',
  'srclang', 'start', 'src', 'srcset', 'step', 'style', 'summary', 'tabindex',
  'title', 'translate', 'type', 'usemap', 'valign', 'value', 'width', 'xmlns',
  'slot',
];

const List<String> _svgAttrs = [
  'accent-height', 'accumulate', 'additive', 'alignment-baseline', 'ascent', //
  'attributename', 'attributetype', 'azimuth', 'basefrequency',
  'baseline-shift', 'begin', 'bias', 'by', 'class', 'clip', 'clippathunits',
  'clip-path', 'clip-rule', 'color', 'color-interpolation',
  'color-interpolation-filters', 'color-profile', 'color-rendering', 'cx',
  'cy', 'd', 'dx', 'dy', 'diffuseconstant', 'direction', 'display', 'divisor',
  'dur', 'edgemode', 'elevation', 'end', 'fill', 'fill-opacity', 'fill-rule',
  'filter', 'filterunits', 'flood-color', 'flood-opacity', 'font-family',
  'font-size', 'font-size-adjust', 'font-stretch', 'font-style',
  'font-variant', 'font-weight', 'fx', 'fy', 'g1', 'g2', 'glyph-name',
  'glyphref', 'gradientunits', 'gradienttransform', 'height', 'href', 'id',
  'image-rendering', 'in', 'in2', 'k', 'k1', 'k2', 'k3', 'k4', 'kerning',
  'keypoints', 'keysplines', 'keytimes', 'lang', 'lengthadjust',
  'letter-spacing', 'kernelmatrix', 'kernelunitlength', 'lighting-color',
  'local', 'marker-end', 'marker-mid', 'marker-start', 'markerheight',
  'markerunits', 'markerwidth', 'maskcontentunits', 'maskunits', 'max',
  'mask', 'media', 'method', 'mode', 'min', 'name', 'numoctaves', 'offset',
  'operator', 'opacity', 'order', 'orient', 'orientation', 'origin',
  'overflow', 'paint-order', 'path', 'pathlength', 'patterncontentunits',
  'patterntransform', 'patternunits', 'points', 'preservealpha',
  'preserveaspectratio', 'primitiveunits', 'r', 'rx', 'ry', 'radius', 'refx',
  'refy', 'repeatcount', 'repeatdur', 'restart', 'result', 'rotate', 'scale',
  'seed', 'shape-rendering', 'specularconstant', 'specularexponent',
  'spreadmethod', 'startoffset', 'stddeviation', 'stitchtiles', 'stop-color',
  'stop-opacity', 'stroke-dasharray', 'stroke-dashoffset', 'stroke-linecap',
  'stroke-linejoin', 'stroke-miterlimit', 'stroke-opacity', 'stroke',
  'stroke-width', 'style', 'surfacescale', 'systemlanguage', 'tabindex',
  'targetx', 'targety', 'transform', 'transform-origin', 'text-anchor',
  'text-decoration', 'text-rendering', 'textlength', 'type', 'u1', 'u2',
  'unicode', 'values', 'viewbox', 'visibility', 'version', 'vert-adv-y',
  'vert-origin-x', 'vert-origin-y', 'width', 'word-spacing', 'wrap',
  'writing-mode', 'xchannelselector', 'ychannelselector', 'x', 'x1', 'x2',
  'xmlns', 'y', 'y1', 'y2', 'z', 'zoomandpan',
];

const List<String> _mathMlAttrs = [
  'accent', 'accentunder', 'align', 'bevelled', 'close', 'columnsalign', //
  'columnlines', 'columnspan', 'denomalign', 'depth', 'dir', 'display',
  'displaystyle', 'encoding', 'fence', 'frame', 'height', 'href', 'id',
  'largeop', 'length', 'linethickness', 'lspace', 'lquote', 'mathbackground',
  'mathcolor', 'mathsize', 'mathvariant', 'maxsize', 'minsize',
  'movablelimits', 'notation', 'numalign', 'open', 'rowalign', 'rowlines',
  'rowspacing', 'rowspan', 'rspace', 'rquote', 'scriptlevel',
  'scriptminsize', 'scriptsizemultiplier', 'selection', 'separator',
  'separators', 'stretchy', 'subscriptshift', 'supscriptshift', 'symmetric',
  'voffset', 'width', 'xmlns',
];

const List<String> _xmlAttrs = [
  'xlink:href', 'xml:id', 'xlink:title', 'xml:space', 'xmlns:xlink', //
];

final RegExp _dataAttr = RegExp(r'^data-[\-\w.·-￿]');
final RegExp _ariaAttr = RegExp(r'^aria-[\-\w]+$');
final RegExp _isAllowedUri = RegExp(
    r'^(?:(?:(?:f|ht)tps?|mailto|tel|callto|cid|xmpp):|[^a-z]|[a-z+.\-]+(?:[^a-z+.\-:]|$))',
    caseSensitive: false);
final RegExp _attrWhitespace = RegExp('[\u0000-   ᠎ -  　]');

const String _mathmlNamespace = 'http://www.w3.org/1998/Math/MathML';
const String _svgNamespace = 'http://www.w3.org/2000/svg';
const String _htmlNamespace = 'http://www.w3.org/1999/xhtml';

/// `addToSet` (lower-cases every entry, like `transformCaseFunc`).
Set<String> _addToSet(Iterable<String> list) =>
    {for (final e in list) e.toLowerCase()};

/// DOMPurify (default configuration) — `DOMPurify.sanitize(dirty)`.
abstract final class DOMPurify {
  static const String version = '2.4.0';

  static final Set<String> _allowedTags =
      _addToSet([..._html, ..._svg, ..._svgFilters, ..._mathMl, ..._text])
        // KEEP_CONTENT
        ..add('#text')
        // `table` allowed → add `tbody`
        ..add('tbody');

  static final Set<String> _allowedAttr =
      _addToSet([..._htmlAttrs, ..._svgAttrs, ..._mathMlAttrs, ..._xmlAttrs]);

  static final Set<String> _forbidContents = _addToSet([
    'annotation-xml', 'audio', 'colgroup', 'desc', 'foreignobject', 'head', //
    'iframe', 'math', 'mi', 'mn', 'mo', 'ms', 'mtext', 'noembed', 'noframes',
    'noscript', 'plaintext', 'script', 'style', 'svg', 'template', 'thead',
    'title', 'video', 'xmp',
  ]);

  static final Set<String> _dataUriTags =
      _addToSet(['audio', 'video', 'img', 'source', 'image', 'track']);

  static final Set<String> _uriSafeAttributes = _addToSet([
    'alt', 'class', 'for', 'id', 'label', 'name', 'pattern', 'placeholder', //
    'role', 'summary', 'title', 'value', 'style', 'xmlns',
  ]);

  static final Set<String> _mathMlTextIntegrationPoints =
      _addToSet(['mi', 'mo', 'mn', 'ms', 'mtext']);

  static final Set<String> _htmlIntegrationPoints =
      _addToSet(['foreignobject', 'desc', 'title', 'annotation-xml']);

  static final Set<String> _commonSvgAndHtmlElements =
      _addToSet(['title', 'style', 'font', 'a', 'script']);

  static final Set<String> _allSvgTags =
      _addToSet([..._svg, ..._svgFilters, ..._svgDisallowed]);

  static final Set<String> _allMathMlTags =
      _addToSet([..._mathMl, ..._mathMlDisallowed]);

  /// Document of an inert `<template>` (`document` inside DOMPurify).
  static final web.Document _document = () {
    final template =
        web.document.createElement('template') as web.HTMLTemplateElement;
    return template.content.ownerDocument ?? web.document;
  }();

  static final web.Element _formElement = _document.createElement('form');

  /// Sanitizes [dirty] HTML with the default configuration and returns the
  /// sanitized HTML.
  static String sanitize(String dirty) {
    // Make sure we have a string to sanitize.
    if (dirty.isEmpty) dirty = '<!-->';

    // Exit directly if we have nothing to do
    if (!dirty.contains('<')) return dirty;

    // Initialize the document to work on
    final body = _initDocument(dirty);
    if (body == null) return '';

    // Get node iterator
    final nodeIterator = _createIterator(body);
    web.Node? oldNode;

    // Now start iterating over the created document
    for (var currentNode = nodeIterator.nextNode();
        currentNode != null;
        currentNode = nodeIterator.nextNode()) {
      // Fix IE's strange behavior with manipulated textNodes #89
      if (currentNode.nodeType == 3 && currentNode == oldNode) continue;

      // Sanitize tags and elements
      if (_sanitizeElements(currentNode)) continue;

      // Shadow DOM detected, sanitize it
      final content = _prop(currentNode, 'content');
      if (content != null && content.instanceOfString('DocumentFragment')) {
        _sanitizeShadowDOM(content as web.DocumentFragment);
      }

      // Check attributes, sanitize if necessary
      _sanitizeAttributes(currentNode);

      oldNode = currentNode;
    }

    return (body.innerHTML as JSString).toDart;
  }

  static web.Element? _initDocument(String dirty) {
    final matches = RegExp(r'^[\r\n\t ]+').firstMatch(dirty);
    final leadingWhitespace = matches?.group(0);

    final doc = web.DOMParser().parseFromString(dirty.toJS, 'text/html');

    final body = doc.body ?? doc.documentElement!;

    if (dirty.isNotEmpty && leadingWhitespace != null) {
      body.insertBefore(_document.createTextNode(leadingWhitespace),
          body.childNodes.length > 0 ? body.childNodes.item(0) : null);
    }

    return doc.getElementsByTagName('body').item(0);
  }

  static web.NodeIterator _createIterator(web.Node root) {
    final owner = root.ownerDocument ?? (root as web.Document);
    // SHOW_ELEMENT | SHOW_COMMENT | SHOW_TEXT
    return owner.createNodeIterator(root, 1 | 128 | 4, null);
  }

  static JSAny? _prop(web.Node node, String name) =>
      (node as JSObject).getProperty<JSAny?>(name.toJS);

  static bool _typeofIs(JSAny? v, String type) =>
      v != null && v.typeofEquals(type);

  static bool _isClobbered(web.Node elm) {
    if (!(elm as JSObject).instanceOfString('HTMLFormElement')) return false;
    return !_typeofIs(_prop(elm, 'nodeName'), 'string') ||
        !_typeofIs(_prop(elm, 'textContent'), 'string') ||
        !_typeofIs(_prop(elm, 'removeChild'), 'function') ||
        !(_prop(elm, 'attributes')?.instanceOfString('NamedNodeMap') ??
            false) ||
        !_typeofIs(_prop(elm, 'removeAttribute'), 'function') ||
        !_typeofIs(_prop(elm, 'setAttribute'), 'function') ||
        !_typeofIs(_prop(elm, 'namespaceURI'), 'string') ||
        !_typeofIs(_prop(elm, 'insertBefore'), 'function');
  }

  static bool _isNode(JSAny? object) =>
      _typeofIs(object, 'object') &&
      _typeofIs((object as JSObject).getProperty<JSAny?>('nodeType'.toJS),
          'number') &&
      _typeofIs(object.getProperty<JSAny?>('nodeName'.toJS), 'string');

  static String _str(JSAny? v) => v == null
      ? 'undefined'
      : (v.typeofEquals('string') ? (v as JSString).toDart : 'object');

  static void _forceRemove(web.Node node) {
    final parent = node.parentNode;
    if (parent != null) {
      parent.removeChild(node);
    } else if ((node as JSObject).instanceOfString('Element')) {
      try {
        (node as web.Element).outerHTML = ''.toJS;
      } catch (_) {
        (node as web.Element).remove();
      }
    }
  }

  static void _removeAttribute(String name, web.Element node) {
    node.removeAttribute(name);

    // We void attribute values for unremovable "is"" attributes
    if (name == 'is' && !_allowedAttr.contains(name)) {
      try {
        node.setAttribute(name, '');
      } catch (_) {}
    }
  }

  static bool _checkValidNamespace(web.Element element) {
    var parentNamespace = _htmlNamespace;
    var parentTagNameRaw = 'template';
    final parent = element.parentNode;
    final parentTagName0 = parent == null ? null : _prop(parent, 'tagName');
    if (parent != null &&
        parentTagName0 != null &&
        _str(parentTagName0).isNotEmpty) {
      parentTagNameRaw = _str(parentTagName0);
      parentNamespace = _str(_prop(parent, 'namespaceURI'));
    }

    final tagName = element.tagName.toLowerCase();
    final parentTagName = parentTagNameRaw.toLowerCase();
    final namespaceURI = element.namespaceURI;

    if (namespaceURI == _svgNamespace) {
      // The only way to switch from HTML namespace to SVG
      // is via <svg>. If it happens via any other tag, then
      // it should be killed.
      if (parentNamespace == _htmlNamespace) {
        return tagName == 'svg';
      }

      // The only way to switch from MathML to SVG is via`
      // svg if parent is either <annotation-xml> or MathML
      // text integration points.
      if (parentNamespace == _mathmlNamespace) {
        return tagName == 'svg' &&
            (parentTagName == 'annotation-xml' ||
                _mathMlTextIntegrationPoints.contains(parentTagName));
      }

      // We only allow elements that are defined in SVG
      // spec. All others are disallowed in SVG namespace.
      return _allSvgTags.contains(tagName);
    }

    if (namespaceURI == _mathmlNamespace) {
      // The only way to switch from HTML namespace to MathML
      // is via <math>. If it happens via any other tag, then
      // it should be killed.
      if (parentNamespace == _htmlNamespace) {
        return tagName == 'math';
      }

      // The only way to switch from SVG to MathML is via
      // <math> and HTML integration points
      if (parentNamespace == _svgNamespace) {
        return tagName == 'math' &&
            _htmlIntegrationPoints.contains(parentTagName);
      }

      // We only allow elements that are defined in MathML
      // spec. All others are disallowed in MathML namespace.
      return _allMathMlTags.contains(tagName);
    }

    if (namespaceURI == _htmlNamespace) {
      // The only way to switch from SVG to HTML is via
      // HTML integration points, and from MathML to HTML
      // is via MathML text integration points
      if (parentNamespace == _svgNamespace &&
          !_htmlIntegrationPoints.contains(parentTagName)) {
        return false;
      }

      if (parentNamespace == _mathmlNamespace &&
          !_mathMlTextIntegrationPoints.contains(parentTagName)) {
        return false;
      }

      // We disallow tags that are specific for MathML
      // or SVG and should never appear in HTML namespace
      return !_allMathMlTags.contains(tagName) &&
          (_commonSvgAndHtmlElements.contains(tagName) ||
              !_allSvgTags.contains(tagName));
    }

    // The code should never reach this place (this means
    // that the element somehow got namespace that is not
    // HTML, SVG or MathML). Return false just in case.
    return false;
  }

  /// @return true if the node was removed.
  static bool _sanitizeElements(web.Node currentNode) {
    // Check if element is clobbered or can clobber
    if (_isClobbered(currentNode)) {
      _forceRemove(currentNode);
      return true;
    }

    // Check if tagname contains Unicode
    if (RegExp('[\u0080-￿]').hasMatch(currentNode.nodeName)) {
      _forceRemove(currentNode);
      return true;
    }

    // Now let's check the element's type and name
    final tagName = currentNode.nodeName.toLowerCase();

    // Detect mXSS attempts abusing namespace confusion
    final content = _prop(currentNode, 'content');
    if (currentNode.hasChildNodes() &&
        !_isNode(_prop(currentNode, 'firstElementChild')) &&
        (!_isNode(content) ||
            !_isNode((content as JSObject)
                .getProperty<JSAny?>('firstElementChild'.toJS))) &&
        RegExp(r'<[/\w]').hasMatch(_str(_prop(currentNode, 'innerHTML'))) &&
        RegExp(r'<[/\w]').hasMatch(_str(_prop(currentNode, 'textContent')))) {
      _forceRemove(currentNode);
      return true;
    }

    // Mitigate a problem with templates inside select
    if (tagName == 'select' &&
        RegExp('<template', caseSensitive: false)
            .hasMatch(_str(_prop(currentNode, 'innerHTML')))) {
      _forceRemove(currentNode);
      return true;
    }

    // Remove element if anything forbids its presence
    if (!_allowedTags.contains(tagName)) {
      // Keep content except for bad-listed elements
      if (!_forbidContents.contains(tagName)) {
        final parentNode = currentNode.parentNode;
        final childNodes = currentNode.childNodes;

        if (parentNode != null) {
          final childCount = childNodes.length;

          for (var i = childCount - 1; i >= 0; --i) {
            parentNode.insertBefore(
                childNodes.item(i)!.cloneNode(true), currentNode.nextSibling);
          }
        }
      }

      _forceRemove(currentNode);
      return true;
    }

    // Check whether element has a valid namespace
    if ((currentNode as JSObject).instanceOfString('Element') &&
        !_checkValidNamespace(currentNode as web.Element)) {
      _forceRemove(currentNode);
      return true;
    }

    if ((tagName == 'noscript' || tagName == 'noembed') &&
        RegExp(r'<\/no(script|embed)', caseSensitive: false)
            .hasMatch(_str(_prop(currentNode, 'innerHTML')))) {
      _forceRemove(currentNode);
      return true;
    }

    return false;
  }

  static bool _isValidAttribute(String lcTag, String lcName, String value) {
    // Make sure attribute cannot clobber
    if ((lcName == 'id' || lcName == 'name') &&
        ((_document as JSObject).has(value) ||
            (_formElement as JSObject).has(value))) {
      return false;
    }

    // Allow valid data-* attributes: At least one character after "-"
    // (https://html.spec.whatwg.org/multipage/dom.html#embedding-custom-non-visible-data-with-the-data-*-attributes)
    // XML-compatible (https://html.spec.whatwg.org/multipage/infrastructure.html#xml-compatible and http://www.w3.org/TR/xml/#d0e804)
    // We don't need to check the value; it's always URI safe.
    if (_dataAttr.hasMatch(lcName)) {
      // This attribute is safe
    } else if (_ariaAttr.hasMatch(lcName)) {
      // This attribute is safe
    } else if (!_allowedAttr.contains(lcName)) {
      return false;
      // Check value is safe. First, is attr inert? If so, is safe
    } else if (_uriSafeAttributes.contains(lcName)) {
      // This attribute is safe
      // Check no script, data or unknown possibly unsafe URI
      // unless we know URI values are safe for that attribute
    } else if (_isAllowedUri.hasMatch(value.replaceAll(_attrWhitespace, ''))) {
      // This attribute is safe
      // Keep image data URIs alive if src/xlink:href is allowed
      // Further prevent gadget XSS for dynamically built script tags
    } else if ((lcName == 'src' ||
            lcName == 'xlink:href' ||
            lcName == 'href') &&
        lcTag != 'script' &&
        value.indexOf('data:') == 0 &&
        _dataUriTags.contains(lcTag)) {
      // This attribute is safe
      // Allow unknown protocols: This provides support for links that
      // are handled by protocol handlers which may be unknown ahead of
      // time, e.g. fb:, spotify:
    } else if (value.isNotEmpty) {
      return false;
    }

    return true;
  }

  static void _sanitizeAttributes(web.Node currentNode) {
    if (!(currentNode as JSObject).instanceOfString('Element')) return;
    final element = currentNode as web.Element;
    final attributes = element.attributes;

    // Go backwards over all attributes; safely remove bad ones
    var l = attributes.length;
    while (l-- > 0) {
      final attr = attributes.item(l);
      if (attr == null) continue;
      final name = attr.name;
      final namespaceURI = attr.namespaceURI;
      final value = name == 'value' ? attr.value : attr.value.trim();
      final lcName = name.toLowerCase();

      // Remove attribute
      _removeAttribute(name, element);

      // Work around a security issue in jQuery 3.0
      if (RegExp(r'\/>', caseSensitive: false).hasMatch(value)) {
        _removeAttribute(name, element);
        continue;
      }

      // Is `value` valid for this attribute?
      final lcTag = element.nodeName.toLowerCase();
      if (!_isValidAttribute(lcTag, lcName, value)) continue;

      // Handle invalid data-* attribute set by try-catching it
      try {
        if (namespaceURI != null) {
          element.setAttributeNS(namespaceURI, name, value);
        } else {
          // Fallback to setAttribute() for browser-unrecognized namespaces
          // e.g. "x-schema".
          element.setAttribute(name, value);
        }
      } catch (_) {}
    }
  }

  static void _sanitizeShadowDOM(web.DocumentFragment fragment) {
    final shadowIterator = _createIterator(fragment);

    for (var shadowNode = shadowIterator.nextNode();
        shadowNode != null;
        shadowNode = shadowIterator.nextNode()) {
      // Sanitize tags and elements
      if (_sanitizeElements(shadowNode)) continue;

      // Deep shadow DOM detected
      final content = _prop(shadowNode, 'content');
      if (content != null && content.instanceOfString('DocumentFragment')) {
        _sanitizeShadowDOM(content as web.DocumentFragment);
      }

      // Check attributes, sanitize if necessary
      _sanitizeAttributes(shadowNode);
    }
  }
}
