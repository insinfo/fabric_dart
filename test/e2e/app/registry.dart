// Runs in the BROWSER. Registry of the e2e interaction apps: test id (path of
// the test folder relative to test/e2e) → port of its `index.ts`/`index.html`.
//
// To add a test: create `test/e2e/<path>/app.dart` with `void setup()` (and an
// optional `const String html`), import it here and add an entry. Keep the
// entries sorted by id.
import '../controls/cropping/app.dart' as cropping;
import '../controls/cropping_flipped/app.dart' as cropping_flipped;
import '../controls/edge_resize/app.dart' as edge_resize;
import '../controls/hit_regions/app.dart' as hit_regions;
import '../controls/linear_gradient/app.dart' as linear_gradient;
import '../controls/path_controls/app.dart' as path_controls;
import '../controls/polygon_controls/app.dart' as polygon_controls;
import '../controls/rendering/app.dart' as rendering;
import '../controls/touch_scrolling/app.dart' as touch_scrolling;
import '../controls/viewport_rotation/app.dart' as viewport_rotation;
import '../extensions/westures_integration/app.dart' as westures_integration;
import '../guidelines/align_between_objects/app.dart' as align_between_objects;
import '../issues/issue_7056_spray_brush_dots_jump_on_mouseup/app.dart'
    as issue_7056;
import '../issues/issue_7085_limited_to_canvas_size_zoom/app.dart'
    as issue_7085;
import '../selection/drag_selection_style/app.dart' as drag_selection_style;
import '../selection/multi_selection_by_dragging/app.dart'
    as multi_selection_by_dragging;
import '../selection/multi_selection_in_groups/app.dart'
    as multi_selection_in_groups;
import '../selection/selection_hit_region/app.dart' as selection_hit_region;
import '../selection/stale_state/app.dart' as stale_state;
import '../template/app.dart' as template;
import '../template_with_node/app.dart' as template_with_node;
import '../text/adding_text/app.dart' as adding_text;
import '../text/drag_and_drop/app.dart' as drag_and_drop;
import '../text/text_editing/app.dart' as text_editing;
import 'test.dart';

final Map<String, E2EApp> e2eApps = {
  'controls/cropping': const E2EApp(cropping.setup),
  'controls/cropping_flipped': const E2EApp(cropping_flipped.setup),
  'controls/edge_resize': const E2EApp(edge_resize.setup),
  'controls/hit_regions': const E2EApp(hit_regions.setup),
  'controls/linear_gradient': const E2EApp(linear_gradient.setup),
  'controls/path_controls': const E2EApp(path_controls.setup),
  'controls/polygon_controls': const E2EApp(polygon_controls.setup),
  'controls/rendering': const E2EApp(rendering.setup),
  'controls/touch_scrolling': const E2EApp(touch_scrolling.setup),
  'controls/viewport_rotation': const E2EApp(viewport_rotation.setup),
  'extensions/westures_integration': const E2EApp(westures_integration.setup),
  'guidelines/align_between_objects': const E2EApp(align_between_objects.setup),
  'issues/issue_7056_spray_brush_dots_jump_on_mouseup':
      const E2EApp(issue_7056.setup),
  'issues/issue_7085_limited_to_canvas_size_zoom':
      const E2EApp(issue_7085.setup),
  'selection/drag_selection_style': const E2EApp(drag_selection_style.setup),
  'selection/multi_selection_by_dragging':
      const E2EApp(multi_selection_by_dragging.setup),
  'selection/multi_selection_in_groups':
      const E2EApp(multi_selection_in_groups.setup),
  'selection/selection_hit_region': const E2EApp(selection_hit_region.setup),
  'selection/stale_state': const E2EApp(stale_state.setup),
  'template': const E2EApp(template.setup, html: template.html),
  'template_with_node': const E2EApp(template_with_node.setup),
  'text/adding_text': const E2EApp(adding_text.setup),
  'text/drag_and_drop':
      const E2EApp(drag_and_drop.setup, html: drag_and_drop.html),
  'text/text_editing': const E2EApp(text_editing.setup),
};
