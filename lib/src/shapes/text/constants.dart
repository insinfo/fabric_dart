// Port of fabric.js `src/shapes/Text/constants.ts`.
// ignore_for_file: constant_identifier_names

import '../../constants.dart';

const String TEXT_DECORATION_THICKNESS = 'textDecorationThickness';
const String TEXT_DECORATION_COLOR = 'textDecorationColor';

const List<String> _fontProperties = <String>[
  'fontSize',
  'fontWeight',
  'fontFamily',
  'fontStyle',
];

const List<String> textDecorationProperties = <String>[
  'underline',
  'overline',
  'linethrough',
];

List<String> textLayoutProperties = <String>[
  ..._fontProperties,
  'lineHeight',
  'text',
  'charSpacing',
  'textAlign',
  'styles',
  'path',
  'pathStartOffset',
  'pathSide',
  'pathAlign',
];

final List<String> additionalProps = List<String>.unmodifiable(<String>[
  ...textLayoutProperties,
  ...textDecorationProperties,
  'textBackgroundColor',
  'direction',
  TEXT_DECORATION_THICKNESS,
  TEXT_DECORATION_COLOR,
]);

/// TS: `type StylePropertiesType = 'fill' | 'stroke' | ...` (a `String` in Dart).
typedef StylePropertiesType = String;

const List<StylePropertiesType> styleProperties = <StylePropertiesType>[
  ..._fontProperties,
  ...textDecorationProperties,
  STROKE,
  'strokeWidth',
  FILL,
  'deltaY',
  'textBackgroundColor',
  TEXT_DECORATION_THICKNESS,
  TEXT_DECORATION_COLOR,
];

// @TODO: Many things here are configuration related and shouldn't be on the class nor prototype
// regexes, list of properties that are not suppose to change by instances, magic consts.
// this will be a separated effort
Map<String, dynamic> textDefaultValues = <String, dynamic>{
  '_reNewline': reNewline,
  '_reSpacesAndTabs': RegExp(r'[ \t\r]'),
  '_reSpaceAndTab': RegExp(r'[ \t\r]'),
  '_reWords': RegExp(r'\S+'),
  'fontSize': 40.0,
  'fontWeight': NORMAL,
  'fontFamily': 'Times New Roman',
  'underline': false,
  'overline': false,
  'linethrough': false,
  'textAlign': LEFT,
  'fontStyle': NORMAL,
  'lineHeight': 1.16,
  'textBackgroundColor': '',
  'stroke': null,
  'shadow': null,
  'path': null,
  'pathStartOffset': 0.0,
  'pathSide': LEFT,
  'pathAlign': 'baseline',
  'charSpacing': 0.0,
  'deltaY': 0.0,
  'direction': LTR,
  'CACHE_FONT_SIZE': 400.0,
  'MIN_TEXT_WIDTH': 2.0,
  // Text magic numbers
  'superscript': <String, double>{
    'size': 0.6, // fontSize factor
    'baseline': -0.35, // baseline-shift factor (upwards)
  },
  'subscript': <String, double>{
    'size': 0.6, // fontSize factor
    'baseline': 0.11, // baseline-shift factor (downwards)
  },
  '_fontSizeFraction': 0.222,
  'offsets': <String, double>{
    'underline': 0.1,
    'linethrough': -0.28167, // added 1/30 to original number
    'overline': -0.81333, // added 1/15 to original number
  },
  '_fontSizeMult': 1.13,
  TEXT_DECORATION_THICKNESS: 66.667, // before implementation was 1/15
};

const String JUSTIFY = 'justify';
const String JUSTIFY_LEFT = 'justify-left';
const String JUSTIFY_RIGHT = 'justify-right';
const String JUSTIFY_CENTER = 'justify-center';
