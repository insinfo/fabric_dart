// Port of fabric.js `src/controls/pathControl.ts`.

import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../constants.dart';
import '../event_type_defs.dart';
import '../point.dart';
import '../shapes/object/fabric_object.dart';
import '../shapes/path.dart';
import '../typedefs.dart';
import '../util/misc/matrix.dart';
import '../util/misc/plane_change.dart';
import 'control.dart';
import 'control_rendering.dart';
import 'fire_event.dart';
import 'util.dart';

// ignore_for_file: constant_identifier_names

const TModificationEvents _ACTION_NAME = MODIFY_PATH;

/// TS: `{ controlFill?: string; controlStroke?: string; connectionDashArray?: number[] }`
/// (a map with those keys).
typedef PathPointControlStyle = Map<String, dynamic>;

double _cmdNum(List<Object> command, int index) =>
    (command[index] as num).toDouble();

Point _calcPathPointPosition(
  Path pathObject,
  int commandIndex,
  int pointIndex,
) {
  final path = pathObject.path, pathOffset = pathObject.pathOffset;
  final command = path[commandIndex];
  return Point(
    _cmdNum(command, pointIndex) - pathOffset.x,
    _cmdNum(command, pointIndex + 1) - pathOffset.y,
  ).transform(
    multiplyTransformMatrices(
      pathObject.getViewportTransform(),
      pathObject.calcTransformMatrix(),
    ),
  );
}

bool _movePathPoint(
  Path pathObject,
  double x,
  double y,
  int commandIndex,
  int pointIndex,
) {
  final path = pathObject.path, pathOffset = pathObject.pathOffset;

  final anchorCommand =
      path[(commandIndex > 0 ? commandIndex : path.length) - 1];
  // PORT NOTE: the anchor command may be shorter than `pointIndex + 1` (e.g.
  // a previous `M` command for a `C` end point). In JS that reads `undefined`
  // and `new Point(undefined, undefined)` falls back to the defaults `0, 0`.
  double anchorCoord(int index) =>
      index < anchorCommand.length ? _cmdNum(anchorCommand, index) : 0;
  final anchorPoint = Point(
    anchorCoord(pointIndex),
    anchorCoord(pointIndex + 1),
  );

  final anchorPointInParentPlane =
      anchorPoint.subtract(pathOffset).transform(pathObject.calcOwnMatrix());

  final mouseLocalPosition = sendPointToPlane(
    Point(x, y),
    iMatrix,
    pathObject.calcOwnMatrix(),
  );

  path[commandIndex][pointIndex] = mouseLocalPosition.x + pathOffset.x;
  path[commandIndex][pointIndex + 1] = mouseLocalPosition.y + pathOffset.y;
  pathObject.setDimensions();

  final newAnchorPointInParentPlane = anchorPoint
      .subtract(pathObject.pathOffset)
      .transform(pathObject.calcOwnMatrix());

  final diff = newAnchorPointInParentPlane.subtract(anchorPointInParentPlane);
  pathObject.left -= diff.x;
  pathObject.top -= diff.y;
  pathObject.set('dirty', true);
  return true;
}

/// This function locates the controls.
/// It'll be used both for drawing and for interaction.
///
/// PORT NOTE: TS `this: PathPointControl` is the explicit first parameter.
Point _pathPositionHandler(
  Control control,
  Point dim,
  TMat2D finalMatrix,
  FabricObject pathObject,
  Control currentControl,
) {
  final self = control as PathPointControl;
  return _calcPathPointPosition(
      pathObject as Path, self.commandIndex, self.pointIndex);
}

/// This function defines what the control does.
/// It'll be called on every mouse move after a control has been clicked and is being dragged.
/// The function receives as argument the mouse event, the current transform object
/// and the current position in canvas coordinate `transform.target` is a reference to the
/// current object being transformed.
///
/// PORT NOTE: TS `this: PathPointControl` is the explicit first parameter.
bool _pathActionHandler(
  Control control,
  TPointerEvent eventData,
  Transform transform,
  double x,
  double y,
) {
  final self = control as PathPointControl;
  final target = transform.target;
  final commandIndex = self.commandIndex, pointIndex = self.pointIndex;
  final actionPerformed = _movePathPoint(
    target as Path,
    x,
    y,
    commandIndex,
    pointIndex,
  );
  if (actionPerformed) {
    fireEvent(self.actionName, <String, dynamic>{
      ...commonEventInfo(eventData, transform, x, y),
      'commandIndex': commandIndex,
      'pointIndex': pointIndex,
    });
  }
  return actionPerformed;
}

int _indexFromPrevCommand(String previousCommandType) =>
    previousCommandType == 'C'
        ? 5
        : previousCommandType == 'Q'
            ? 3
            : 1;

class PathPointControl extends Control {
  PathPointControl([super.options]);

  int commandIndex = 0;
  int pointIndex = 0;
  String? controlFill;
  String? controlStroke;

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'commandIndex':
        return commandIndex;
      case 'pointIndex':
        return pointIndex;
      case 'controlFill':
        return controlFill;
      case 'controlStroke':
        return controlStroke;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'commandIndex':
        commandIndex = (value as num).toInt();
        break;
      case 'pointIndex':
        pointIndex = (value as num).toInt();
        break;
      case 'controlFill':
        controlFill = value as String?;
        break;
      case 'controlStroke':
        controlStroke = value as String?;
        break;
      default:
        super.setProperty(key, value);
    }
  }

  @override
  void defaultRender(
    web.CanvasRenderingContext2D ctx,
    double left,
    double top,
    ControlRenderingStyleOverride? styleOverride,
    FabricObject fabricObject,
  ) {
    final ControlRenderingStyleOverride overrides = <String, dynamic>{
      ...?styleOverride,
      'cornerColor': controlFill,
      'cornerStrokeColor': controlStroke,
      'transparentCorners': controlFill == null || controlFill!.isEmpty,
    };
    super.defaultRender(ctx, left, top, overrides, fabricObject);
  }
}

class PathControlPointControl extends PathPointControl {
  PathControlPointControl([super.options]);

  List<double>? connectionDashArray;
  int? connectToCommandIndex;
  int? connectToPointIndex;

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'connectionDashArray':
        return connectionDashArray;
      case 'connectToCommandIndex':
        return connectToCommandIndex;
      case 'connectToPointIndex':
        return connectToPointIndex;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'connectionDashArray':
        connectionDashArray = value == null
            ? null
            : (value as List).map((e) => (e as num).toDouble()).toList();
        break;
      case 'connectToCommandIndex':
        connectToCommandIndex = (value as num?)?.toInt();
        break;
      case 'connectToPointIndex':
        connectToPointIndex = (value as num?)?.toInt();
        break;
      default:
        super.setProperty(key, value);
    }
  }

  @override
  void defaultRender(
    web.CanvasRenderingContext2D ctx,
    double left,
    double top,
    ControlRenderingStyleOverride? styleOverride,
    FabricObject fabricObject,
  ) {
    final path = (fabricObject as Path).path;
    ctx.save();
    ctx.strokeStyle = (controlStroke ?? 'undefined').toJS;
    if (connectionDashArray != null) {
      ctx.setLineDash(connectionDashArray!.map((e) => e.toJS).toList().toJS);
    }
    final commandType = path[commandIndex][0];
    final point = _calcPathPointPosition(
      fabricObject,
      connectToCommandIndex!,
      connectToPointIndex!,
    );

    if (commandType == 'Q') {
      // one control point connects to 2 points
      final point2 = _calcPathPointPosition(
        fabricObject,
        commandIndex,
        pointIndex + 2,
      );
      ctx.moveTo(point2.x, point2.y);
      ctx.lineTo(left, top);
    } else {
      ctx.moveTo(left, top);
    }
    ctx.lineTo(point.x, point.y);
    ctx.stroke();
    ctx.restore();

    super.defaultRender(ctx, left, top, styleOverride, fabricObject);
  }
}

Control _createControl(
  int commandIndexPos,
  int pointIndexPos,
  bool isControlPoint,
  Map<String, dynamic> options, [
  int? connectToCommandIndex,
  int? connectToPointIndex,
]) {
  final Map<String, dynamic> controlOptions = {
    'commandIndex': commandIndexPos,
    'pointIndex': pointIndexPos,
    'actionName': _ACTION_NAME,
    'positionHandler': _pathPositionHandler,
    'actionHandler': _pathActionHandler,
    'connectToCommandIndex': connectToCommandIndex,
    'connectToPointIndex': connectToPointIndex,
    ...options,
    ...?((isControlPoint ? options['controlPointStyle'] : options['pointStyle'])
        as Map<String, dynamic>?),
  };
  return isControlPoint
      ? PathControlPointControl(controlOptions)
      : PathPointControl(controlOptions);
}

/// [options] may contain any [Control] option plus `controlPointStyle` and
/// `pointStyle` ([PathPointControlStyle]).
Map<String, Control> createPathControls(
  Path path, [
  Map<String, dynamic>? options,
]) {
  options ??= <String, dynamic>{};
  final controls = <String, Control>{};
  var previousCommandType = 'M';
  final commands = path.path;
  for (var commandIndex = 0; commandIndex < commands.length; commandIndex++) {
    final command = commands[commandIndex];
    final commandType = command[0] as String;

    if (commandType != 'Z') {
      controls['c_${commandIndex}_$commandType'] = _createControl(
        commandIndex,
        command.length - 2,
        false,
        options,
      );
    }
    switch (commandType) {
      case 'C':
        controls['c_${commandIndex}_C_CP_1'] = _createControl(
          commandIndex,
          1,
          true,
          options,
          commandIndex - 1,
          _indexFromPrevCommand(previousCommandType),
        );
        controls['c_${commandIndex}_C_CP_2'] = _createControl(
          commandIndex,
          3,
          true,
          options,
          commandIndex,
          5,
        );
        break;
      case 'Q':
        controls['c_${commandIndex}_Q_CP_1'] = _createControl(
          commandIndex,
          1,
          true,
          options,
          commandIndex,
          3,
        );
        break;
    }
    previousCommandType = commandType;
  }
  return controls;
}
