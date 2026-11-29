/// Pure-Dart (package:web) port of
/// [Font Face Observer](https://github.com/bramstein/fontfaceobserver) 2.3.0
/// (BSD-2-Clause, Bram Stein).
///
/// Independent from the Fabric port: it is not exported by
/// `package:fabric_dart/fabric_dart.dart`.
///
/// ```dart
/// import 'package:fabric_dart/font_face_observer.dart';
///
/// final font = FontFaceObserver(
///     'Roboto', const FontFaceObserverDescriptors(weight: 'bold'));
/// await font.load(null, 15000);
/// ```
library;

export 'src/font_face_observer/observer.dart'
    show FontFaceObserver, FontFaceObserverDescriptors;
