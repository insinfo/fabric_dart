// Port of fabric.js `src/shapes/Image.ts`.

import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

import '../common_methods.dart';
import '../constants.dart';
import '../env/index.dart';
import '../filters/base_filter.dart';
import '../filters/filter_backend.dart';
import '../filters/resize.dart';
import '../filters/web_gl_filter_backend.dart';
import '../parser/attributes.dart';
import '../parser/js_compat.dart';
import '../parser/parse_attributes.dart';
import '../parser/typedefs.dart';
import '../typedefs.dart';
import '../util/dom_misc.dart';
import '../util/internals/console.dart';
import '../util/internals/uid.dart';
import '../util/lang_string.dart';
import '../util/misc/dom.dart';
import '../util/misc/find_scale_to.dart';
import '../util/misc/object_enlive.dart';
import '../util/misc/svg_parsing.dart' as svg_parsing;
import 'object/fabric_object.dart';

// @todo Would be nice to have filtering code not imported directly.

/// TS: `HTMLImageElement | HTMLVideoElement | HTMLCanvasElement`.
///
/// PORT NOTE: Dart has no union types; the common supertype
/// `web.HTMLElement` is used and the members that differ between the three
/// element kinds (`naturalWidth`, `toDataURL`, `src`, `crossOrigin`, ...) are
/// read dynamically, exactly like the duck typing of the TS source.
typedef ImageSource = web.HTMLElement;

/// TS: `type ParsedPAROffsets`
class ParsedPAROffsets {
  ParsedPAROffsets({
    required this.width,
    required this.height,
    required this.scaleX,
    required this.scaleY,
    required this.offsetLeft,
    required this.offsetTop,
    required this.cropX,
    required this.cropY,
  });

  double width;
  double height;
  double scaleX;
  double scaleY;
  double offsetLeft;
  double offsetTop;
  double cropX;
  double cropY;
}

final Map<String, dynamic> imageDefaultValues = <String, dynamic>{
  'strokeWidth': 0.0,
  'srcFromAttribute': false,
  'minimumScaleTrigger': 0.5,
  'cropX': 0.0,
  'cropY': 0.0,
  'imageSmoothing': true,
  'objectCaching': false,
};

const List<String> IMAGE_PROPS = ['cropX', 'cropY'];

/// @see {@link http://fabric5.fabricjs.com/fabric-intro-part-1#images}
class FabricImage extends FabricObject {
  /// When calling {@link FabricImage.getSrc}, return value from element src with `element.getAttribute('src')`.
  /// This allows for relative urls as image src.
  /// @since 2.7.0
  /// @type Boolean
  /// @default false
  bool srcFromAttribute = false;

  /// private
  /// contains last value of scaleX to detect
  /// if the Image got resized after the last Render
  /// @type Number
  double $lastScaleX = 1;

  /// private
  /// contains last value of scaleY to detect
  /// if the Image got resized after the last Render
  /// @type Number
  double $lastScaleY = 1;

  /// private
  /// contains last value of scaling applied by the apply filter chain
  /// @type Number
  double $filterScalingX = 1;

  /// private
  /// contains last value of scaling applied by the apply filter chain
  /// @type Number
  double $filterScalingY = 1;

  /// minimum scale factor under which any resizeFilter is triggered to resize the image
  /// 0 will disable the automatic resize. 1 will trigger automatically always.
  /// number bigger than 1 are not implemented yet.
  /// @type Number
  double minimumScaleTrigger = 0.5;

  /// key used to retrieve the texture representing this image
  /// @since 2.0.0
  /// @type String
  String cacheKey = '';

  /// Image crop in pixels from original image size.
  /// @since 2.0.0
  /// @type Number
  double cropX = 0;

  /// Image crop in pixels from original image size.
  /// @since 2.0.0
  /// @type Number
  double cropY = 0;

  /// Indicates whether this canvas will use image smoothing when painting this image.
  /// Also influence if the cacheCanvas for this image uses imageSmoothing
  /// @since 4.0.0-beta.11
  /// @type Boolean
  bool imageSmoothing = true;

  String? preserveAspectRatio;

  /// TS: `protected src: string`
  String? src;

  List<BaseFilter> filters = <BaseFilter>[];
  Resize? resizeFilter;

  ImageSource? $element;
  web.HTMLCanvasElement? $filteredEl;
  ImageSource? $originalElement;

  static const String classType = 'Image';
  @override
  String get constructorType => classType;

  static List<String> cacheProperties = [
    ...FabricObject.cacheProperties,
    ...IMAGE_PROPS,
  ];
  @override
  List<String> get constructorCacheProperties => FabricImage.cacheProperties;

  static Map<String, dynamic> ownDefaults = imageDefaultValues;
  @override
  Map<String, dynamic> get constructorOwnDefaults => FabricImage.ownDefaults;

  static Map<String, dynamic> getDefaults() => {
        ...FabricObject.getDefaults(),
        ...FabricImage.ownDefaults,
      };
  @override
  Map<String, dynamic> constructorGetDefaults() => FabricImage.getDefaults();

  /// Constructor
  /// Image can be initialized with any canvas drawable or a string.
  /// The string should be a url and will be loaded as an image.
  /// Canvas and Image element work out of the box, while videos require extra code to work.
  /// Please check video element events for seeking.
  /// @param {ImageSource | string} element Image element
  /// @param {Object} [options] Options object
  ///
  /// [element] is a `web.HTMLImageElement`, `web.HTMLCanvasElement`,
  /// `web.HTMLVideoElement` or the `String` id of one of them.
  FabricImage(Object element, [Map<String, dynamic>? options]) : super() {
    filters = <BaseFilter>[];
    assign(FabricImage.ownDefaults);
    setOptions(options);
    cacheKey = 'texture${uid()}';
    final canvas = this.canvas;
    setElement(
      element is String
          ? (((canvas != null
                      ? getDocumentFromElement(canvas.getElement())
                      : null) ??
                  getFabricDocument())
              .getElementById(element) as ImageSource?)
          : element as ImageSource,
      options,
    );
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'srcFromAttribute':
        return srcFromAttribute;
      case '_lastScaleX':
        return $lastScaleX;
      case '_lastScaleY':
        return $lastScaleY;
      case '_filterScalingX':
        return $filterScalingX;
      case '_filterScalingY':
        return $filterScalingY;
      case 'minimumScaleTrigger':
        return minimumScaleTrigger;
      case 'cacheKey':
        return cacheKey;
      case 'cropX':
        return cropX;
      case 'cropY':
        return cropY;
      case 'imageSmoothing':
        return imageSmoothing;
      case 'preserveAspectRatio':
        return preserveAspectRatio;
      case 'src':
        return src;
      case 'filters':
        return filters;
      case 'resizeFilter':
        return resizeFilter;
      case '_element':
        return $element;
      case '_filteredEl':
        return $filteredEl;
      case '_originalElement':
        return $originalElement;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'srcFromAttribute':
        srcFromAttribute = identical(value, true);
        break;
      case '_lastScaleX':
        $lastScaleX = toDouble(value, 1);
        break;
      case '_lastScaleY':
        $lastScaleY = toDouble(value, 1);
        break;
      case '_filterScalingX':
        $filterScalingX = toDouble(value, 1);
        break;
      case '_filterScalingY':
        $filterScalingY = toDouble(value, 1);
        break;
      case 'minimumScaleTrigger':
        minimumScaleTrigger = toDouble(value);
        break;
      case 'cacheKey':
        cacheKey = value as String? ?? '';
        break;
      case 'cropX':
        cropX = toDouble(value);
        break;
      case 'cropY':
        cropY = toDouble(value);
        break;
      case 'imageSmoothing':
        imageSmoothing = identical(value, true);
        break;
      case 'preserveAspectRatio':
        preserveAspectRatio = value as String?;
        break;
      case 'src':
        src = value as String?;
        break;
      case 'filters':
        filters = value == null
            ? <BaseFilter>[]
            : List<BaseFilter>.from(
                (value as List).where((e) => e != null).cast<BaseFilter>());
        break;
      case 'resizeFilter':
        resizeFilter = value as Resize?;
        break;
      case '_element':
        $element = value as ImageSource?;
        break;
      case '_filteredEl':
        $filteredEl = value as web.HTMLCanvasElement?;
        break;
      case '_originalElement':
        $originalElement = value as ImageSource?;
        break;
      default:
        super.setProperty(key, value);
    }
  }

  /// Returns image element which this instance if based on
  ImageSource? getElement() {
    return $element;
  }

  /// Sets image element for this instance to a specified one.
  /// If filters defined they are applied to new image.
  /// You might need to call `canvas.renderAll` and `object.setCoords` after replacing, to render new image and update controls area.
  /// @param {HTMLImageElement} element
  /// @param {Partial<TSize>} [size] Options object (`{width, height}`)
  void setElement(ImageSource? element, [Map<String, dynamic>? size]) {
    removeTexture(cacheKey);
    removeTexture('${cacheKey}_filtered');
    $element = element;
    $originalElement = element;
    $setWidthHeight(size);
    if (filters.isNotEmpty) {
      applyFilters();
    }
    // resizeFilters work on the already filtered copy.
    // we need to apply resizeFilters AFTER normal filters.
    // applyResizeFilters is run more often than normal filters
    // and is triggered by user interactions rather than dev code
    if (resizeFilter != null) {
      applyResizeFilters();
    }
  }

  /// Delete a single texture if in webgl mode
  void removeTexture(String key) {
    final backend = getFilterBackend(false);
    if (backend is WebGLFilterBackend) {
      backend.evictCachesForKey(key);
    }
  }

  /// Delete textures, reference to elements and eventually JSDOM cleanup
  @override
  void dispose() {
    super.dispose();
    removeTexture(cacheKey);
    removeTexture('${cacheKey}_filtered');
    $cacheContext = null;
    for (final elementKey in const [
      '_originalElement',
      '_element',
      '_filteredEl',
      '_cacheCanvas',
    ]) {
      final el = getProperty(elementKey);
      if (el != null) getEnv().dispose(el as web.Element);
      setProperty(elementKey, null);
    }
  }

  /// Get the crossOrigin value (of the corresponding image element)
  String? getCrossOrigin() {
    final el = $originalElement;
    if (el == null) return null;
    final value = (el as JSObject).getProperty<JSAny?>('crossOrigin'.toJS);
    if (value == null || !value.typeofEquals('string')) return null;
    final str = (value as JSString).toDart;
    return str.isEmpty ? null : str;
  }

  /// Returns original size of an image
  TSize getOriginalSize() {
    final element = getElement();
    if (element == null) {
      return TSize(width: 0, height: 0);
    }
    final naturalWidth = _naturalWidth(element),
        naturalHeight = _naturalHeight(element);
    return TSize(
      width: naturalWidth != 0 ? naturalWidth : _width(element),
      height: naturalHeight != 0 ? naturalHeight : _height(element),
    );
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  void $stroke(web.CanvasRenderingContext2D ctx) {
    if (!jsTruthy(stroke) || strokeWidth == 0) {
      return;
    }
    final w = width / 2, h = height / 2;
    ctx.beginPath();
    ctx.moveTo(-w, -h);
    ctx.lineTo(w, -h);
    ctx.lineTo(w, h);
    ctx.lineTo(-w, h);
    ctx.lineTo(-w, -h);
    ctx.closePath();
  }

  /// Returns object representation of an instance
  /// @param {Array} [propertiesToInclude] Any properties that you might want to additionally include in the output
  /// @return {Object} Object representation of an instance
  @override
  Map<String, dynamic> toObject([List<String> propertiesToInclude = const []]) {
    final filters = <Map<String, dynamic>>[];
    for (final filterObj in this.filters) {
      filters.add(filterObj.toObject());
    }
    final resizeFilter = this.resizeFilter;
    // PORT NOTE (perf): the fresh map returned by super is extended in
    // place (same keys and order as the TS spread).
    final object = super.toObject([...IMAGE_PROPS, ...propertiesToInclude]);
    object['src'] = getSrc();
    object['crossOrigin'] = getCrossOrigin();
    object['filters'] = filters;
    if (resizeFilter != null) object['resizeFilter'] = resizeFilter.toObject();
    return object;
  }

  /// Returns true if an image has crop applied, inspecting values of cropX,cropY,width,height.
  /// @return {Boolean}
  bool hasCrop() {
    return jsTruthy(cropX) ||
        jsTruthy(cropY) ||
        width < _width($element!) ||
        height < _height($element!);
  }

  /// Returns svg representation of an instance
  /// @return {string[]} an array of strings with the specific svg representation
  /// of the instance
  @override
  List<String> $toSVG([TSVGReviver? reviver]) {
    final imageMarkup = <String>[],
        element = $element,
        x = -width / 2,
        y = -height / 2;
    var svgString = <String>[], strokeSvg = <String>[];
    var clipPath = '', imageRendering = '';
    if (element == null) {
      return [];
    }
    if (hasCrop()) {
      final clipPathId = uid();
      svgString.addAll([
        '<clipPath id="imageCrop_$clipPathId">\n',
        '\t<rect x="${jsNumToString(x)}" y="${jsNumToString(y)}" width="${escapeXml(jsNumToString(width))}" height="${escapeXml(jsNumToString(height))}" />\n',
        '</clipPath>\n',
      ]);
      clipPath = ' clip-path="url(#imageCrop_$clipPathId)" ';
    }
    if (!imageSmoothing) {
      imageRendering = ' image-rendering="optimizeSpeed"';
    }
    final elWidth = _width(element), elHeight = _height(element);
    imageMarkup.addAll([
      '\t<image ',
      'COMMON_PARTS',
      // we're essentially moving origin of transformation from top/left corner to the center of the shape
      // by wrapping it in container <g> element with actual transformation, then offsetting object to the top/left
      // so that object's center aligns with container's left/top
      'xlink:href="${escapeXml(getSrc(true))}" x="${jsNumToString(x - cropX)}" y="${jsNumToString(y - cropY)}" width="${jsNumToString(elWidth != 0 ? elWidth : _naturalWidth(element))}" height="${jsNumToString(elHeight != 0 ? elHeight : _naturalHeight(element))}"$imageRendering$clipPath></image>\n',
    ]);

    if (jsTruthy(stroke) || strokeDashArray != null) {
      final origFill = fill;
      fill = null;
      strokeSvg = [
        '\t<rect x="${jsNumToString(x)}" y="${jsNumToString(y)}" width="${escapeXml(jsNumToString(width))}" height="${escapeXml(jsNumToString(height))}" style="${getSvgStyles()}" />\n',
      ];
      fill = origFill;
    }
    if (paintFirst == FILL) {
      svgString = [...svgString, ...imageMarkup, ...strokeSvg];
    } else {
      svgString = [...svgString, ...strokeSvg, ...imageMarkup];
    }
    return svgString;
  }

  /// Returns source of an image
  /// @param {Boolean} filtered indicates if the src is needed for svg
  /// @return {String} Source of an image
  String getSrc([bool filtered = false]) {
    final element = filtered ? $element : $originalElement;
    if (element != null) {
      if ((element as JSObject).has('toDataURL')) {
        return (element as web.HTMLCanvasElement).toDataURL();
      }

      if (srcFromAttribute) {
        return element.getAttribute('src') ?? '';
      } else {
        return (element as JSObject)
                .getProperty<JSString?>('src'.toJS)
                ?.toDart ??
            '';
      }
    } else {
      return src ?? '';
    }
  }

  /// Alias for getSrc
  /// @param filtered
  /// @deprecated
  String getSvgSrc([bool filtered = false]) {
    return getSrc(filtered);
  }

  /// Loads and sets source of an image\
  /// **IMPORTANT**: It is recommended to abort loading tasks before calling this method to prevent race conditions and unnecessary networking
  /// @param {String} src Source string (URL)
  /// @param {LoadImageOptions} [options] Options object
  /// (`{signal, crossOrigin, resourceValidator}`)
  Future<void> setSrc(String src, [Map<String, dynamic>? options]) {
    options ??= <String, dynamic>{};
    final hasCrossOrigin = options.containsKey('crossOrigin');
    final crossOrigin = options['crossOrigin'];
    return loadImage(src, options).then((img) {
      if (hasCrossOrigin) set({'crossOrigin': crossOrigin});
      setElement(img);
    });
  }

  /// Returns string representation of an instance
  /// @return {String} String representation of an instance
  @override
  String toString() {
    return '#<Image: { src: "${getSrc()}" }>';
  }

  void applyResizeFilters() {
    final filter = resizeFilter,
        minimumScale = minimumScaleTrigger,
        objectScale = getTotalObjectScaling(),
        scaleX = objectScale.x,
        scaleY = objectScale.y;
    final ImageSource elementToFilter = $filteredEl ?? $originalElement!;
    if (group != null) {
      set('dirty', true);
    }
    if (filter == null || (scaleX > minimumScale && scaleY > minimumScale)) {
      $element = elementToFilter;
      $filterScalingX = 1;
      $filterScalingY = 1;
      $lastScaleX = scaleX;
      $lastScaleY = scaleY;
      return;
    }
    final width = _width(elementToFilter), height = _height(elementToFilter);
    final canvasEl =
        createCanvasElementFor(TSize(width: width, height: height));
    $element = canvasEl;
    $lastScaleX = filter.scaleX = scaleX;
    $lastScaleY = filter.scaleY = scaleY;
    getFilterBackend()!.applyFilters(
      [filter],
      elementToFilter,
      width,
      height,
      canvasEl,
    );
    $filterScalingX = canvasEl.width / _width($originalElement!);
    $filterScalingY = canvasEl.height / _height($originalElement!);
  }

  /// Applies filters assigned to this image (from "filters" array) or from filter param
  /// @param {Array} filters to be applied
  /// @param {Boolean} forResizing specify if the filter operation is a resize operation
  void applyFilters([List<BaseFilter>? filters]) {
    filters ??= this.filters;
    filters = filters.where((filter) => !filter.isNeutralState()).toList();
    set('dirty', true);

    // needs to clear out or WEBGL will not resize correctly
    removeTexture('${cacheKey}_filtered');

    if (filters.isEmpty) {
      $element = $originalElement;
      // this is unsafe and needs to be rethinkend
      $filteredEl = null;
      $filterScalingX = 1;
      $filterScalingY = 1;
      return;
    }

    final imgElement = $originalElement!,
        naturalWidth = _naturalWidth(imgElement),
        naturalHeight = _naturalHeight(imgElement),
        sourceWidth = naturalWidth != 0 ? naturalWidth : _width(imgElement),
        sourceHeight = naturalHeight != 0 ? naturalHeight : _height(imgElement);

    if (identical($element, $originalElement) || $element == $originalElement) {
      // if the _element a reference to _originalElement
      // we need to create a new element to host the filtered pixels
      final canvasEl = createCanvasElementFor(
          TSize(width: sourceWidth, height: sourceHeight));
      $element = canvasEl;
      $filteredEl = canvasEl;
    } else if ($filteredEl != null) {
      // if the _element is it own element,
      // and we also have a _filteredEl, then we clean up _filteredEl
      // and we assign it to _element.
      // in this way we invalidate the eventual old resize filtered element
      $element = $filteredEl;
      ($filteredEl!.getContext('2d')! as web.CanvasRenderingContext2D)
          .clearRect(0, 0, sourceWidth, sourceHeight);
      // we also need to resize again at next renderAll, so remove saved _lastScaleX/Y
      $lastScaleX = 1;
      $lastScaleY = 1;
    }
    getFilterBackend()!.applyFilters(
      filters,
      $originalElement!,
      sourceWidth,
      sourceHeight,
      $element! as web.HTMLCanvasElement,
      cacheKey,
    );
    if (_width($originalElement!) != _width($element!) ||
        _height($originalElement!) != _height($element!)) {
      $filterScalingX = _width($element!) / _width($originalElement!);
      $filterScalingY = _height($element!) / _height($originalElement!);
    }
  }

  /// @private
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  @override
  void $render(web.CanvasRenderingContext2D ctx) {
    ctx.imageSmoothingEnabled = imageSmoothing;
    if (isMoving != true && resizeFilter != null && $needsResize()) {
      applyResizeFilters();
    }
    $stroke(ctx);
    $renderPaintInOrder(ctx);
  }

  /// Paint the cached copy of the object on the target context.
  /// it will set the imageSmoothing for the draw operation
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  @override
  void drawCacheOnCanvas(web.CanvasRenderingContext2D ctx) {
    ctx.imageSmoothingEnabled = imageSmoothing;
    super.drawCacheOnCanvas(ctx);
  }

  @override
  void $renderFill(web.CanvasRenderingContext2D ctx) {
    final elementToDraw = $element;
    if (elementToDraw == null) {
      return;
    }
    final naturalWidth = _naturalWidth(elementToDraw),
        naturalHeight = _naturalHeight(elementToDraw);
    final scaleX = $filterScalingX,
        scaleY = $filterScalingY,
        w = width,
        h = height,
        // crop values cannot be lesser than 0.
        cropX = math.max(this.cropX, 0.0),
        cropY = math.max(this.cropY, 0.0),
        elWidth = naturalWidth != 0 ? naturalWidth : _width(elementToDraw),
        elHeight = naturalHeight != 0 ? naturalHeight : _height(elementToDraw),
        sX = cropX * scaleX,
        sY = cropY * scaleY,
        // the width height cannot exceed element width/height, starting from the crop offset.
        sW = math.min(w * scaleX, elWidth - sX),
        sH = math.min(h * scaleY, elHeight - sY),
        x = -w / 2,
        y = -h / 2,
        maxDestW = math.min(w, elWidth / scaleX - cropX),
        maxDestH = math.min(h, elHeight / scaleY - cropY);

    ctx.drawImage(elementToDraw, sX, sY, sW, sH, x, y, maxDestW, maxDestH);
  }

  /// needed to check if image needs resize
  /// @private
  bool $needsResize() {
    final scale = getTotalObjectScaling();
    return scale.x != $lastScaleX || scale.y != $lastScaleY;
  }

  /// @private
  /// @deprecated unused
  void $resetWidthHeight() {
    set(getOriginalSize().toMap());
  }

  /// @private
  /// Set the width and the height of the image object, using the element or the
  /// options.
  void $setWidthHeight([Map<String, dynamic>? size]) {
    final width = size?['width'], height = size?['height'];
    final originalSize = getOriginalSize();
    this.width = jsTruthy(width) ? toDouble(width) : originalSize.width;
    this.height = jsTruthy(height) ? toDouble(height) : originalSize.height;
  }

  /// Calculate offset for center and scale factor for the image in order to respect
  /// the preserveAspectRatio attribute
  /// @private
  ParsedPAROffsets parsePreserveAspectRatioAttribute() {
    final pAR = svg_parsing
            .parsePreserveAspectRatioAttribute(preserveAspectRatio ?? ''),
        pWidth = width,
        pHeight = height,
        parsedAttributes = TSize(width: pWidth, height: pHeight);
    final element = $element!;
    var rWidth = _width(element),
        rHeight = _height(element),
        scaleX = 1.0,
        scaleY = 1.0,
        offsetLeft = 0.0,
        offsetTop = 0.0,
        cropX = 0.0,
        cropY = 0.0;
    double offset;
    final elementSize = TSize(width: rWidth, height: rHeight);

    if (pAR.alignX != NONE || pAR.alignY != NONE) {
      if (pAR.meetOrSlice == 'meet') {
        scaleX = scaleY = findScaleToFit(elementSize, parsedAttributes);
        offset = (pWidth - rWidth * scaleX) / 2;
        if (pAR.alignX == 'Min') {
          offsetLeft = -offset;
        }
        if (pAR.alignX == 'Max') {
          offsetLeft = offset;
        }
        offset = (pHeight - rHeight * scaleY) / 2;
        if (pAR.alignY == 'Min') {
          offsetTop = -offset;
        }
        if (pAR.alignY == 'Max') {
          offsetTop = offset;
        }
      }
      if (pAR.meetOrSlice == 'slice') {
        scaleX = scaleY = findScaleToCover(elementSize, parsedAttributes);
        offset = rWidth - pWidth / scaleX;
        if (pAR.alignX == 'Mid') {
          cropX = offset / 2;
        }
        if (pAR.alignX == 'Max') {
          cropX = offset;
        }
        offset = rHeight - pHeight / scaleY;
        if (pAR.alignY == 'Mid') {
          cropY = offset / 2;
        }
        if (pAR.alignY == 'Max') {
          cropY = offset;
        }
        rWidth = pWidth / scaleX;
        rHeight = pHeight / scaleY;
      }
    } else {
      scaleX = pWidth / rWidth;
      scaleY = pHeight / rHeight;
    }
    return ParsedPAROffsets(
      width: rWidth,
      height: rHeight,
      scaleX: scaleX,
      scaleY: scaleY,
      offsetLeft: offsetLeft,
      offsetTop: offsetTop,
      cropX: cropX,
      cropY: cropY,
    );
  }

  /// List of attribute names to account for when parsing SVG element (used by {@link FabricImage.fromElement})
  /// @see {@link http://www.w3.org/TR/SVG/struct.html#ImageElement}
  static List<String> ATTRIBUTE_NAMES = [
    ...SHARED_ATTRIBUTES,
    'x',
    'y',
    'width',
    'height',
    'preserveAspectRatio',
    'xlink:href',
    'href',
    'crossOrigin',
    'image-rendering',
  ];

  /// Creates an instance of FabricImage from its object representation
  /// @param {Object} object Object to create an instance from
  /// @param {object} [options] Options object
  /// @param {AbortSignal} [options.signal] handle aborting, see https://developer.mozilla.org/en-US/docs/Web/API/AbortController/signal
  /// @returns {Promise<FabricImage>}
  ///
  /// PORT NOTE: reassignable like the TS static (the data-updaters extension
  /// wraps it). Default: [$defaultFromObject]. The class registry keeps the
  /// value read at registration: whoever reassigns it must also update the
  /// registry entries (TS registers the class itself).
  static Future<FabricImage> Function(Map<String, dynamic> object,
      [Map<String, dynamic>? options]) fromObject = $defaultFromObject;

  /// Default implementation of [fromObject].
  static Future<FabricImage> $defaultFromObject(Map<String, dynamic> object,
      [Map<String, dynamic>? options]) async {
    final rest = Map<String, dynamic>.of(object);
    final f = rest.remove('filters'),
        rf = rest.remove('resizeFilter'),
        src = rest.remove('src') as String?,
        crossOrigin = rest.remove('crossOrigin');
    rest.remove('type');
    final results = await Future.wait<Object?>([
      loadImage(src ?? '', {...?options, 'crossOrigin': crossOrigin}),
      f != null
          ? enlivenObjects<BaseFilter>(List<Object?>.from(f as List), options)
          : Future<Object?>.value(null),
      // redundant - handled by enlivenObjectEnlivables, but nicely explicit
      rf != null
          ? enlivenObjects<Resize>([rf], options)
          : Future<Object?>.value(<Resize>[]),
      enlivenObjectEnlivables(rest, options),
    ]);
    final el = results[0] as web.HTMLImageElement,
        filters = (results[1] as List?) ?? <BaseFilter>[],
        resizeFilters = results[2] as List,
        hydratedProps =
            (results[3] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return FabricImage(el, {
      ...rest,
      // TODO: passing src creates a difference between image creation and restoring from JSON
      'src': src,
      'filters': filters,
      'resizeFilter': resizeFilters.isNotEmpty ? resizeFilters[0] : null,
      ...hydratedProps,
    });
  }

  /// Creates an instance of Image from an URL string
  /// @param {String} url URL to create an image from
  /// @param {LoadImageOptions} [options] Options object
  /// (`{signal, crossOrigin, resourceValidator}`)
  /// @returns {Promise<FabricImage>}
  static Future<FabricImage> fromURL(
    String url, [
    Map<String, dynamic>? options,
    Map<String, dynamic>? imageOptions,
  ]) {
    options ??= <String, dynamic>{};
    final crossOrigin = options['crossOrigin'];
    return loadImage(url, {...options, 'crossOrigin': crossOrigin})
        .then((img) => FabricImage(img, imageOptions));
  }

  /// Returns {@link FabricImage} instance from an SVG element
  /// @param {HTMLElement | SVGElement} element Element to parse
  /// @param {Object} [options] Options object
  /// @param {AbortSignal} [options.signal] handle aborting, see https://developer.mozilla.org/en-US/docs/Web/API/AbortController/signal
  /// @param {Function} callback Callback to execute when Image object is created
  static Future<FabricImage?> fromElement(
    web.Element element, [
    Map<String, dynamic>? options,
    Map<String, dynamic>? cssRules,
  ]) async {
    options ??= <String, dynamic>{};
    final parsedAttributes = parseAttributes(
        element, FabricImage.ATTRIBUTE_NAMES, _cssRules(cssRules));
    final href = jsTruthy(parsedAttributes['xlink:href'])
        ? parsedAttributes['xlink:href']
        : parsedAttributes['href'];
    try {
      return await FabricImage.fromURL(
        (href as String?) ?? '',
        options,
        parsedAttributes,
      );
    } catch (err) {
      log('log', 'Unable to parse Image', err);
      return null;
    }
  }
}

/// `element.width` (HTMLImageElement / HTMLCanvasElement / HTMLVideoElement).
double _width(ImageSource element) => _numProp(element, 'width');

/// `element.height`.
double _height(ImageSource element) => _numProp(element, 'height');

/// TS: `('naturalWidth' in element && element.naturalWidth)` (0 when absent).
double _naturalWidth(ImageSource element) => _numProp(element, 'naturalWidth');

/// TS: `('naturalHeight' in element && element.naturalHeight)`.
double _naturalHeight(ImageSource element) =>
    _numProp(element, 'naturalHeight');

double _numProp(ImageSource element, String name) {
  final value = (element as JSObject).getProperty<JSAny?>(name.toJS);
  if (value != null && value.typeofEquals('number')) {
    return (value as JSNumber).toDartDouble;
  }
  return 0;
}

CSSRules? _cssRules(Map<String, dynamic>? rules) {
  if (rules == null || rules is CSSRules) return rules as CSSRules?;
  return rules.map((k, v) => MapEntry(k, Map<String, String>.from(v as Map)));
}
