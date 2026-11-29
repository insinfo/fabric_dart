// Port of fabric.js `src/shapes/Group.ts`.
//
// PORT NOTES:
// * `createCollectionMixin(FabricObject)` -> `Group extends FabricObject with Collection`.
//   Variadic TS methods (`add(...objects)`, `insertAt(index, ...objects)`,
//   `remove(...objects)`) take a `List<FabricObject>` (as in `Collection`).
// * `static fromObject` uses `new this(...)` in TS so that subclasses inherit
//   it; in Dart subclasses call [Group.$fromObjectWith] with their own factory.
// * `_createSVGBgRect` reuses `Rect.prototype._toSVG.call(this)` in TS; the
//   markup is inlined here (with `rx`/`ry` resolving to `undefined`, as TS does
//   since a group has no `rx`/`ry`).

import 'package:web/web.dart' as web;

import '../canvas/canvas.dart';
import '../class_registry.dart';
import '../collection.dart';
import '../layout_manager/constants.dart';
import '../layout_manager/layout_manager.dart';
import '../layout_manager/layout_strategies/layout_strategy.dart';
import '../layout_manager/types.dart';
import '../observable.dart';
import '../typedefs.dart';
import '../util/internals/console.dart';
import '../util/internals/js_compat.dart';
import '../util/lang_string.dart';
import '../util/misc/matrix.dart';
import '../util/misc/object_enlive.dart';
import '../util/misc/object_transforms.dart';
import 'object/fabric_object.dart';
import 'object/object.dart' show DrawContext;

/// This class handles the specific case of creating a group using {@link Group#fromObject} and is not meant to be used in any other case.
/// We could have used a boolean in the constructor, as we did previously, but we think the boolean
/// would stay in the group's constructor interface and create confusion, therefore it was removed.
/// This layout manager doesn't do anything and therefore keeps the exact layout the group had when {@link Group#toObject} was called.
class _NoopLayoutManager extends LayoutManager {
  @override
  void performLayout(LayoutContext context) {}
}

/// TS: `GroupOwnProps` / `GroupProps` / `SerializedGroupProps` are option maps.
typedef GroupProps = Map<String, dynamic>;
typedef SerializedGroupProps = Map<String, dynamic>;

final Map<String, dynamic> groupDefaultValues = <String, dynamic>{
  'strokeWidth': 0,
  'subTargetCheck': false,
  'interactive': false,
};

/// @fires object:added
/// @fires object:removed
/// @fires layout:before
/// @fires layout:after
class Group extends FabricObject with Collection {
  /// Constructor
  ///
  /// @param {FabricObject[]} [objects] instance objects
  /// @param {Object} [options] Options object
  Group([List<FabricObject>? objects, Map<String, dynamic>? options])
      : super() {
    assign(Group.ownDefaults);
    setOptions(options ?? <String, dynamic>{});
    groupInit(objects ?? <FabricObject>[], options ?? <String, dynamic>{});
  }

  static const String classType = 'Group';

  @override
  String get constructorType => classType;

  static Map<String, dynamic> ownDefaults = groupDefaultValues;

  static Map<String, dynamic> getDefaults() => <String, dynamic>{
        ...FabricObject.getDefaults(),
        ...Group.ownDefaults,
      };

  @override
  Map<String, dynamic> constructorGetDefaults() => Group.getDefaults();

  /// Used to optimize performance
  /// set to `false` if you don't need contained objects to be targets of events
  /// @type boolean
  bool subTargetCheck = false;

  /// Used to allow targeting of object inside groups.
  /// set to true if you want to select an object inside a group.\
  /// **REQUIRES** `subTargetCheck` set to true
  /// This will be not removed but slowly replaced with a method setInteractive
  /// that will take care of enabling subTargetCheck and necessary object events.
  /// There is too much attached to group interactivity to just be evaluated by a
  /// boolean in the code
  /// @deprecated
  /// @type boolean
  bool interactive = false;

  LayoutManager? _layoutManager;

  LayoutManager get layoutManager => _layoutManager!;
  set layoutManager(LayoutManager value) => _layoutManager = value;

  /// Used internally to optimize performance
  /// Once an object is selected, instance is rendered without the selected object.
  /// This way instance is cached only once for the entire interaction with the selected object.
  /// @private
  List<FabricObject> $activeObjects = <FabricObject>[];

  /// TS: `private __objectSelectionTracker`
  late final TEventCallback $$objectSelectionTracker =
      (FabricEvent ev) => $$objectSelectionMonitor(true, ev);

  /// TS: `private __objectSelectionDisposer`
  late final TEventCallback $$objectSelectionDisposer =
      (FabricEvent ev) => $$objectSelectionMonitor(false, ev);

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'subTargetCheck':
        return subTargetCheck;
      case 'interactive':
        return interactive;
      case 'layoutManager':
        return _layoutManager;
      case '_activeObjects':
        return $activeObjects;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'subTargetCheck':
        subTargetCheck = identical(value, true);
        break;
      case 'interactive':
        interactive = identical(value, true);
        break;
      case 'layoutManager':
        _layoutManager = value as LayoutManager?;
        break;
      case '_activeObjects':
        $activeObjects =
            (value as List?)?.cast<FabricObject>().toList() ?? <FabricObject>[];
        break;
      default:
        super.setProperty(key, value);
    }
  }

  @override
  bool hasProperty(String key) {
    switch (key) {
      case 'subTargetCheck':
      case 'interactive':
      case 'layoutManager':
      case '_activeObjects':
        return true;
      default:
        return super.hasProperty(key);
    }
  }

  /// Shared code between group and active selection
  /// Meant to be used by the constructor.
  ///
  /// [options] keys used: `layoutManager`, `top`, `left`.
  void groupInit(
    List<FabricObject> objects,
    Map<String, dynamic> options,
  ) {
    // Avoid unwanted mutations of Collection to affect the caller
    $objects = <FabricObject>[...objects];

    forEachObject((object, index, array) {
      enterGroup(object, false);
    });

    // perform initial layout
    layoutManager =
        (options['layoutManager'] as LayoutManager?) ?? LayoutManager();
    layoutManager.performLayout(LayoutContext(
      type: LAYOUT_TYPE_INITIALIZATION,
      target: this,
      targets: <FabricObject>[...objects],
      // @TODO remove this concept from the layout manager.
      // Layout manager will calculate the correct position,
      // group options can override it later.
      x: (options['left'] as num?)?.toDouble(),
      y: (options['top'] as num?)?.toDouble(),
    ));
  }

  /// Checks if object can enter group and logs relevant warnings
  /// @private
  /// @param {FabricObject} object
  /// @returns
  bool canEnterGroup(FabricObject object) {
    if (identical(object, this) || isDescendantOf(object)) {
      //  prevent circular object tree
      log(
        'error',
        'Group: circular object trees are not supported, this call has no effect',
      );
      return false;
    } else if ($objects.contains(object)) {
      // is already in the objects array
      log(
        'error',
        'Group: duplicate objects are not supported inside group, this call has no effect',
      );
      return false;
    }
    return true;
  }

  /// Override this method to enhance performance (for groups with a lot of objects).
  /// If Overriding, be sure not pass illegal objects to group - it will break your app.
  /// @private
  List<FabricObject> $filterObjectsBeforeEnteringGroup(
      List<FabricObject> objects) {
    final result = <FabricObject>[];
    for (var index = 0; index < objects.length; index++) {
      final object = objects[index];
      // can enter AND is the first occurrence of the object in the passed args (to prevent adding duplicates)
      if (canEnterGroup(object) && objects.indexOf(object) == index) {
        result.add(object);
      }
    }
    return result;
  }

  /// Add objects
  /// @param {...FabricObject[]} objects
  @override
  int add(List<FabricObject> objects) {
    final allowedObjects = $filterObjectsBeforeEnteringGroup(objects);
    final size = super.add(allowedObjects);
    $onAfterObjectsChange(LAYOUT_TYPE_ADDED, allowedObjects);
    return size;
  }

  /// Inserts an object into collection at specified index
  /// @param {FabricObject[]} objects Object to insert
  /// @param {Number} index Index to insert object at
  @override
  int insertAt(int index, List<FabricObject> objects) {
    final allowedObjects = $filterObjectsBeforeEnteringGroup(objects);
    final size = super.insertAt(index, allowedObjects);
    $onAfterObjectsChange(LAYOUT_TYPE_ADDED, allowedObjects);
    return size;
  }

  /// Remove objects
  /// @param {...FabricObject[]} objects
  /// @returns {FabricObject[]} removed objects
  @override
  List<FabricObject> remove(List<FabricObject> objects) {
    final removed = super.remove(objects);
    $onAfterObjectsChange(LAYOUT_TYPE_REMOVED, removed);
    return removed;
  }

  @override
  void $onObjectAdded(FabricObject object) {
    enterGroup(object, true);
    fire('object:added', <String, dynamic>{'target': object});
    object.fire('added', <String, dynamic>{'target': this});
  }

  /// @private
  /// @param {FabricObject} object
  /// @param {boolean} [removeParentTransform] true if object should exit group without applying group's transform to it
  @override
  void $onObjectRemoved(FabricObject object, [bool? removeParentTransform]) {
    exitGroup(object, removeParentTransform);
    fire('object:removed', <String, dynamic>{'target': object});
    object.fire('removed', <String, dynamic>{'target': this});
  }

  /// @private
  /// @param {'added'|'removed'} type
  /// @param {FabricObject[]} targets
  void $onAfterObjectsChange(String type, List<FabricObject> targets) {
    layoutManager.performLayout(LayoutContext(
      type: type,
      targets: targets,
      target: this,
    ));
  }

  @override
  void $onStackOrderChanged([FabricObject? object]) {
    $set('dirty', true);
  }

  /// @private
  /// @param {string} key
  /// @param {*} value
  @override
  dynamic $set(String key, Object? value) {
    final prev = getProperty(key);
    super.$set(key, value);
    if (key == 'canvas' && !identical(prev, value)) {
      for (final object in $objects) {
        object.$set(key, value);
      }
    }
    return this;
  }

  /// @private
  bool $shouldSetNestedCoords() {
    return subTargetCheck;
  }

  /// Remove all objects
  /// @returns {FabricObject[]} removed objects
  List<FabricObject> removeAll() {
    $activeObjects = <FabricObject>[];
    return remove(<FabricObject>[...$objects]);
  }

  /// keeps track of the selected objects
  /// @private
  void $$objectSelectionMonitor(bool selected, FabricEvent ev) {
    final object = ev.target as FabricObject;
    final activeObjects = $activeObjects;
    if (selected) {
      activeObjects.add(object);
      $set('dirty', true);
    } else if (activeObjects.isNotEmpty) {
      final index = activeObjects.indexOf(object);
      if (index > -1) {
        activeObjects.removeAt(index);
        $set('dirty', true);
      }
    }
  }

  /// @private
  /// @param {boolean} watch
  /// @param {FabricObject} object
  void $watchObject(bool watch, FabricObject object) {
    //  make sure we listen only once
    if (watch) $watchObject(false, object);
    if (watch) {
      object.on('selected', $$objectSelectionTracker);
      object.on('deselected', $$objectSelectionDisposer);
    } else {
      object.off('selected', $$objectSelectionTracker);
      object.off('deselected', $$objectSelectionDisposer);
    }
  }

  /// @private
  /// @param {FabricObject} object
  /// @param {boolean} [removeParentTransform] true if object is in canvas coordinate plane
  void enterGroup(FabricObject object, [bool? removeParentTransform]) {
    object.group?.remove(<FabricObject>[object]);
    object.$set('parent', this);
    $enterGroup(object, removeParentTransform);
  }

  /// @private
  /// @param {FabricObject} object
  /// @param {boolean} [removeParentTransform] true if object is in canvas coordinate plane
  void $enterGroup(FabricObject object, [bool? removeParentTransform]) {
    if (removeParentTransform == true) {
      // can this be converted to utils (sendObjectToPlane)?
      applyTransformToObject(
        object,
        multiplyTransformMatrices(
          invertTransform(calcTransformMatrix()),
          object.calcTransformMatrix(),
        ),
      );
    }
    if ($shouldSetNestedCoords()) object.setCoords();
    object.$set('group', this);
    object.$set('canvas', canvas);
    $watchObject(true, object);
    final targetCanvas = canvas;
    final activeObject =
        targetCanvas is Canvas ? targetCanvas.getActiveObject() : null;
    // if we are adding the activeObject in a group
    if (activeObject != null &&
        (identical(activeObject, object) ||
            object.isDescendantOf(activeObject))) {
      $activeObjects.add(object);
    }
  }

  /// @private
  /// @param {FabricObject} object
  /// @param {boolean} [removeParentTransform] true if object should exit group without applying group's transform to it
  void exitGroup(FabricObject object, [bool? removeParentTransform]) {
    $exitGroup(object, removeParentTransform);
    object.$set('parent', null);
    object.$set('canvas', null);
  }

  /// Executes the inner fabric logic of exiting a group.
  /// - Stop watching the object
  /// - Remove the object from the optimization map this._activeObjects
  /// - unset the group property of the object
  /// @protected
  /// @param {FabricObject} object
  /// @param {boolean} [removeParentTransform] true if object should exit group without applying group's transform to it
  void $exitGroup(FabricObject object, [bool? removeParentTransform]) {
    object.$set('group', null);
    if (removeParentTransform != true) {
      applyTransformToObject(
        object,
        multiplyTransformMatrices(
          calcTransformMatrix(),
          object.calcTransformMatrix(),
        ),
      );
      object.setCoords();
    }
    $watchObject(false, object);
    final index =
        $activeObjects.isNotEmpty ? $activeObjects.indexOf(object) : -1;
    if (index > -1) {
      $activeObjects.removeAt(index);
    }
  }

  /// Decide if the group should cache or not. Create its own cache level
  /// needsItsOwnCache should be used when the object drawing method requires
  /// a cache step.
  /// Generally you do not cache objects in groups because the group is already cached.
  /// @return {Boolean}
  @override
  bool shouldCache() {
    final ownCache = super.shouldCache();
    if (ownCache && clipPath == null) {
      for (var i = 0; i < $objects.length; i++) {
        if ($objects[i].willDrawShadow()) {
          ownCaching = false;
          return false;
        }
      }
    }
    return ownCache;
  }

  /// Check if this object or a child object will cast a shadow
  /// @return {Boolean}
  @override
  bool willDrawShadow() {
    if (super.willDrawShadow()) {
      return true;
    }
    for (var i = 0; i < $objects.length; i++) {
      if ($objects[i].willDrawShadow()) {
        return true;
      }
    }
    return false;
  }

  /// Check if instance or its group are caching, recursively up
  /// @return {Boolean}
  bool isOnACache() {
    return ownCaching == true || (parent != null && parent!.isOnACache());
  }

  /// Execute the drawing operation for an object on a specified context
  /// @param {CanvasRenderingContext2D} ctx Context to render on
  @override
  void drawObject(
    web.CanvasRenderingContext2D ctx,
    bool? forClipping,
    DrawContext context,
  ) {
    $renderBackground(ctx);
    final canvas = this.canvas;
    for (var i = 0; i < $objects.length; i++) {
      final obj = $objects[i];
      // TODO: handle rendering edge case somehow
      if (canvas is Canvas &&
          canvas.preserveObjectStacking &&
          !identical(obj.group, this)) {
        ctx.save();
        final m = invertTransform(calcTransformMatrix());
        ctx.transform(m[0], m[1], m[2], m[3], m[4], m[5]);
        obj.render(ctx);
        ctx.restore();
      } else if (identical(obj.group, this)) {
        obj.render(ctx);
      }
    }
    $drawClipPath(ctx, clipPath, context);
  }

  /// @override
  /// @return {Boolean}
  @override
  void setCoords() {
    super.setCoords();
    if ($shouldSetNestedCoords()) {
      forEachObject((object, index, array) => object.setCoords());
    }
  }

  void triggerLayout([ImperativeLayoutOptions? options]) {
    layoutManager.performLayout(LayoutContext(
      target: this,
      type: LAYOUT_TYPE_IMPERATIVE,
      strategy: options?.strategy,
      overrides: options?.overrides,
      bubbles: options?.bubbles,
      deep: options?.deep,
    ));
  }

  /// Renders instance on a given context
  /// @param {CanvasRenderingContext2D} ctx context to render instance on
  @override
  void render(web.CanvasRenderingContext2D ctx) {
    $transformDone = true;
    super.render(ctx);
    $transformDone = false;
  }

  /// @private
  /// @param {'toObject'|'toDatalessObject'} [method]
  /// @param {string[]} [propertiesToInclude] Any properties that you might want to additionally include in the output
  /// @returns {FabricObject[]} serialized objects
  List<Map<String, dynamic>> $$serializeObjects(
    String method, [
    List<String>? propertiesToInclude,
  ]) {
    final includeDefaultValues = this.includeDefaultValues;
    return $objects.where((obj) => !obj.excludeFromExport).map((obj) {
      final originalDefaults = obj.includeDefaultValues;
      obj.includeDefaultValues = includeDefaultValues;
      final data = method == 'toDatalessObject'
          ? obj.toDatalessObject(propertiesToInclude ?? const [])
          : obj.toObject(propertiesToInclude ?? const []);
      obj.includeDefaultValues = originalDefaults;
      // delete data.version;
      return data;
    }).toList();
  }

  /// Returns object representation of an instance
  /// @param {string[]} [propertiesToInclude] Any properties that you might want to additionally include in the output
  /// @return {Object} object representation of an instance
  @override
  Map<String, dynamic> toObject([List<String> propertiesToInclude = const []]) {
    final layoutManager = this.layoutManager.toObject();

    // PORT NOTE (perf): the fresh map returned by super is extended in
    // place (same keys and order as the TS spread).
    final object = super.toObject([
      'subTargetCheck',
      'interactive',
      ...propertiesToInclude,
    ]);
    if (layoutManager['strategy'] != 'fit-content' || includeDefaultValues) {
      object['layoutManager'] = layoutManager;
    }
    object['objects'] = $$serializeObjects('toObject', propertiesToInclude);
    return object;
  }

  @override
  String toString() {
    return '#<Group: (${complexity()})>';
  }

  @override
  void dispose() {
    layoutManager.unsubscribeTargets(RegistrationContext(
      targets: getObjects(),
      target: this,
    ));
    $activeObjects = <FabricObject>[];
    forEachObject((object, index, array) {
      $watchObject(false, object);
      object.dispose();
    });
    super.dispose();
  }

  /// @private
  String $createSVGBgRect([TSVGReviver? reviver]) {
    if (backgroundColor.isEmpty) {
      return '';
    }
    // TS: `Rect.prototype._toSVG.call(this)`
    final fillStroke = <String>[
      '<rect ',
      'COMMON_PARTS',
      'x="${jsNumberToString(-width / 2)}" y="${jsNumberToString(-height / 2)}" rx="${escapeXml('undefined')}" ry="${escapeXml('undefined')}" width="${escapeXml(jsNumberToString(width))}" height="${escapeXml(jsNumberToString(height))}" />\n',
    ];
    final commons = fillStroke.indexOf('COMMON_PARTS');
    fillStroke[commons] = 'for="group" ';
    final markup = fillStroke.join('');
    return reviver != null ? reviver(markup) : markup;
  }

  /// Returns svg representation of an instance
  /// @param {TSVGReviver} [reviver] Method for further parsing of svg representation.
  /// @return {String} svg representation of an instance
  @override
  List<String> $toSVG([TSVGReviver? reviver]) {
    final svgString = <String>['<g ', 'COMMON_PARTS', ' >\n'];
    final bg = $createSVGBgRect(reviver);
    if (bg.isNotEmpty) svgString.addAll(['\t\t', bg]);
    for (var i = 0; i < $objects.length; i++) {
      svgString.addAll(['\t\t', $objects[i].toSVG(reviver)]);
    }
    svgString.add('</g>\n');
    return svgString;
  }

  /// Returns styles-string for svg-export, specific version for group
  /// @return {String}
  @override
  String getSvgStyles([bool skipShadow = false]) {
    final opacity = this.opacity != 1
            ? 'opacity: ${escapeXml(jsNumberToString(this.opacity))};'
            : '',
        visibility = visible ? '' : ' visibility: hidden;';
    return [opacity, getSvgFilter(), visibility].join('');
  }

  /// Returns svg clipPath representation of an instance
  /// @param {Function} [reviver] Method for further parsing of svg representation.
  /// @return {String} svg representation of an instance
  @override
  String toClipPathSVG([TSVGReviver? reviver]) {
    final svgString = <String>[];
    final bg = $createSVGBgRect(reviver);
    if (bg.isNotEmpty) svgString.addAll(['\t', bg]);
    for (var i = 0; i < $objects.length; i++) {
      svgString.addAll(['\t', $objects[i].toClipPathSVG(reviver)]);
    }
    return $createBaseClipPathSVGMarkup(svgString, reviver: reviver);
  }

  /// @todo support loading from svg
  /// @private
  /// @param {Object} object Object to create a group from
  /// @returns {Promise<Group>}
  ///
  /// PORT NOTE: reassignable like the TS static (the data-updaters extension
  /// wraps it). Default: [$defaultFromObject]. The class registry keeps the
  /// value read at registration: whoever reassigns it must also update the
  /// registry entries (TS registers the class itself).
  static Future<Group> Function(
    Map<String, dynamic> object, [
    Map<String, dynamic>? abortable,
  ]) fromObject = $defaultFromObject;

  /// Default implementation of [fromObject].
  static Future<Group> $defaultFromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? abortable,
  ]) =>
      $fromObjectWith<Group>(
          object, abortable, (objects, options) => Group(objects, options));

  /// PORT NOTE: implementation of TS `static fromObject` parametrized on the
  /// constructor (TS `new this(objects, options)`).
  static Future<T> $fromObjectWith<T extends Group>(
    Map<String, dynamic> object,
    Map<String, dynamic>? abortable,
    T Function(List<FabricObject> objects, Map<String, dynamic> options) create,
  ) async {
    final options = Map<String, dynamic>.of(object)
      ..remove('type')
      ..remove('objects')
      ..remove('layoutManager');
    final serializedObjects = (object['objects'] as List?) ?? const [];
    final layoutManager = object['layoutManager'] as Map?;
    final results = await Future.wait<Object>([
      enlivenObjects<FabricObject>(serializedObjects, abortable),
      enlivenObjectEnlivables(options, abortable),
    ]);
    final objects = results[0] as List<FabricObject>;
    final hydratedOptions = results[1] as Map<String, dynamic>;
    final group = create(objects, <String, dynamic>{
      ...options,
      ...hydratedOptions,
      'layoutManager': _NoopLayoutManager(),
    });
    if (layoutManager != null) {
      final layoutClass =
          classRegistry.getClass(layoutManager['type'] as String);
      final strategyClass =
          classRegistry.getClass(layoutManager['strategy'] as String);
      final strategy =
          Function.apply(strategyClass.create!, const []) as LayoutStrategy;
      group.layoutManager =
          Function.apply(layoutClass.create!, [strategy]) as LayoutManager;
    } else {
      group.layoutManager = LayoutManager();
    }
    group.layoutManager.subscribeTargets(LayoutContext(
      type: LAYOUT_TYPE_INITIALIZATION,
      target: group,
      targets: group.getObjects(),
    ));
    group.setCoords();
    return group;
  }
}
