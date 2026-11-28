// Default class registrations.
//
// In fabric.js every module registers its class as an import side effect
// (`classRegistry.setClass(Rect); classRegistry.setSVGClass(Rect);`). Dart has
// no module side effects, so all of them are collected here and executed the
// first time the global `classRegistry` is read (see class_registry.dart).

import 'class_registry.dart';
import 'filters/blend_color.dart';
import 'filters/blend_image.dart';
import 'filters/blur.dart';
import 'filters/brightness.dart';
import 'filters/color_matrix.dart';
import 'filters/color_matrix_filters.dart';
import 'filters/composed.dart';
import 'filters/contrast.dart';
import 'filters/convolute.dart';
import 'filters/gamma.dart';
import 'filters/grayscale.dart';
import 'filters/hue_rotation.dart';
import 'filters/invert.dart';
import 'filters/noise.dart';
import 'filters/pixelate.dart';
import 'filters/remove_color.dart';
import 'filters/resize.dart';
import 'filters/saturation.dart';
import 'filters/vibrance.dart';
import 'gradient/gradient.dart';
import 'layout_manager/layout_manager.dart';
import 'layout_manager/layout_strategies/clip_path_layout.dart';
import 'layout_manager/layout_strategies/fit_content_layout.dart';
import 'layout_manager/layout_strategies/fixed_layout.dart';
import 'pattern/pattern.dart';
import 'shadow.dart';
import 'shapes/active_selection.dart';
import 'shapes/circle.dart';
import 'shapes/ellipse.dart';
import 'shapes/group.dart';
import 'shapes/i_text/i_text.dart';
import 'shapes/image.dart';
import 'shapes/line.dart';
import 'shapes/object/fabric_object.dart';
import 'shapes/path.dart';
import 'shapes/polygon.dart';
import 'shapes/polyline.dart';
import 'shapes/rect.dart';
import 'shapes/text/text.dart';
import 'shapes/textbox.dart';
import 'shapes/triangle.dart';

ClassRegistry registerDefaultClasses(ClassRegistry r) {
  // ---- shapes -------------------------------------------------------------
  const fabricObject = FabricClassEntry(
    type: FabricObject.classType,
    fromObject: FabricObject.fromObject,
    create: FabricObject.new,
  );
  r.setClass(fabricObject);
  r.setClass(fabricObject, 'object');

  final rect = FabricClassEntry(
    type: Rect.classType,
    fromObject: Rect.fromObject,
    fromElement: Rect.fromElement,
    create: Rect.new,
  );
  r.setClass(rect);
  r.setSVGClass(rect);

  final circle = FabricClassEntry(
    type: Circle.classType,
    fromObject: Circle.fromObject,
    fromElement: Circle.fromElement,
    create: Circle.new,
  );
  r.setClass(circle);
  r.setSVGClass(circle);

  final ellipse = FabricClassEntry(
    type: Ellipse.classType,
    fromObject: Ellipse.fromObject,
    fromElement: Ellipse.fromElement,
    create: Ellipse.new,
  );
  r.setClass(ellipse);
  r.setSVGClass(ellipse);

  final line = FabricClassEntry(
    type: Line.classType,
    fromObject: Line.fromObject,
    fromElement: Line.fromElement,
    create: Line.new,
  );
  r.setClass(line);
  r.setSVGClass(line);

  final triangle = FabricClassEntry(
    type: Triangle.classType,
    fromObject: Triangle.fromObject,
    fromElement: Triangle.fromElement,
    create: Triangle.new,
  );
  r.setClass(triangle);
  r.setSVGClass(triangle);

  final polyline = FabricClassEntry(
    type: Polyline.classType,
    fromObject: Polyline.fromObject,
    fromElement: Polyline.fromElement,
    create: Polyline.new,
  );
  r.setClass(polyline);
  r.setSVGClass(polyline);

  final polygon = FabricClassEntry(
    type: Polygon.classType,
    fromObject: Polygon.fromObject,
    fromElement: Polygon.fromElement,
    create: Polygon.new,
  );
  r.setClass(polygon);
  r.setSVGClass(polygon);

  final path = FabricClassEntry(
    type: Path.classType,
    fromObject: Path.fromObject,
    fromElement: Path.fromElement,
    create: Path.new,
  );
  r.setClass(path);
  r.setSVGClass(path);

  final image = FabricClassEntry(
    type: FabricImage.classType,
    fromObject: FabricImage.fromObject,
    fromElement: FabricImage.fromElement,
    create: FabricImage.new,
  );
  r.setClass(image);
  r.setSVGClass(image);

  final group = FabricClassEntry(
    type: Group.classType,
    fromObject: Group.fromObject,
    create: Group.new,
  );
  r.setClass(group);

  final activeSelection = FabricClassEntry(
    type: ActiveSelection.classType,
    fromObject: ActiveSelection.fromObject,
    create: ActiveSelection.new,
  );
  r.setClass(activeSelection);
  r.setClass(activeSelection, 'activeSelection');

  final text = FabricClassEntry(
    type: FabricText.classType,
    fromObject: FabricText.fromObject,
    fromElement: FabricText.fromElement,
    create: FabricText.new,
  );
  r.setClass(text);
  r.setSVGClass(text);

  final iText = FabricClassEntry(
    type: IText.classType,
    fromObject: IText.fromObject,
    create: IText.new,
  );
  r.setClass(iText);
  r.setClass(iText, 'i-text');

  r.setClass(FabricClassEntry(
    type: Textbox.classType,
    fromObject: Textbox.fromObject,
    create: Textbox.new,
  ));

  // ---- paint / misc -------------------------------------------------------
  final gradient = FabricClassEntry(
    type: Gradient.classType,
    fromObject: Gradient.fromObject,
    create: Gradient.new,
  );
  r.setClass(gradient, 'gradient');
  r.setClass(gradient, 'linear');
  r.setClass(gradient, 'radial');

  final pattern = FabricClassEntry(
    type: Pattern.classType,
    fromObject: Pattern.fromObject,
    create: Pattern.new,
  );
  r.setClass(pattern);
  r.setClass(pattern, 'pattern');

  r.setClass(
    FabricClassEntry(
      type: Shadow.classType,
      fromObject: Shadow.fromObject,
      create: Shadow.new,
    ),
    'shadow',
  );

  // ---- layout -------------------------------------------------------------
  r.setClass(
    FabricClassEntry(type: LayoutManager.classType, create: LayoutManager.new),
    LAYOUT_MANAGER,
  );
  r.setClass(FabricClassEntry(
      type: ClipPathLayout.classType, create: ClipPathLayout.new));
  r.setClass(FabricClassEntry(
      type: FitContentLayout.classType, create: FitContentLayout.new));
  r.setClass(
      FabricClassEntry(type: FixedLayout.classType, create: FixedLayout.new));

  // ---- filters ------------------------------------------------------------
  void filter(String type, FromObjectFn fromObject, Function create,
      [String? key]) {
    r.setClass(
      FabricClassEntry(type: type, fromObject: fromObject, create: create),
      key,
    );
  }

  filter(BlendColor.classType, BlendColor.fromObject, BlendColor.new);
  filter(BlendImage.classType, BlendImage.fromObject, BlendImage.new);
  filter(Blur.classType, Blur.fromObject, Blur.new);
  filter(Brightness.classType, Brightness.fromObject, Brightness.new);
  filter(ColorMatrix.classType, ColorMatrix.fromObject, ColorMatrix.new);
  filter(Composed.classType, Composed.fromObject, Composed.new);
  filter(Contrast.classType, Contrast.fromObject, Contrast.new);
  filter(Convolute.classType, Convolute.fromObject, Convolute.new);
  filter(Gamma.classType, Gamma.fromObject, Gamma.new);
  filter(Grayscale.classType, Grayscale.fromObject, Grayscale.new);
  filter(HueRotation.classType, HueRotation.fromObject, HueRotation.new);
  filter(Invert.classType, Invert.fromObject, Invert.new);
  filter(Noise.classType, Noise.fromObject, Noise.new);
  filter(Pixelate.classType, Pixelate.fromObject, Pixelate.new);
  filter(RemoveColor.classType, RemoveColor.fromObject, RemoveColor.new);
  filter(Resize.classType, Resize.fromObject, Resize.new);
  filter(Saturation.classType, Saturation.fromObject, Saturation.new);
  filter(Vibrance.classType, Vibrance.fromObject, Vibrance.new);
  // createColorMatrixFilter(...) classes (registered with key == type).
  filter(Brownie.classType, Brownie.fromObject, Brownie.new, Brownie.classType);
  filter(Vintage.classType, Vintage.fromObject, Vintage.new, Vintage.classType);
  filter(Kodachrome.classType, Kodachrome.fromObject, Kodachrome.new,
      Kodachrome.classType);
  filter(Technicolor.classType, Technicolor.fromObject, Technicolor.new,
      Technicolor.classType);
  filter(Polaroid.classType, Polaroid.fromObject, Polaroid.new,
      Polaroid.classType);
  filter(Sepia.classType, Sepia.fromObject, Sepia.new, Sepia.classType);
  filter(BlackWhite.classType, BlackWhite.fromObject, BlackWhite.new,
      BlackWhite.classType);

  return r;
}
