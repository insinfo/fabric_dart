// Port of fabric.js `src/util/applyMixins.ts`.
//
// PORT NOTE: Dart has no runtime prototype manipulation. Mixins are applied
// statically with the `with` clause (see doc/PORTING_GUIDE.md §9), e.g.
// `class FabricObject extends InteractiveFabricObject with FabricObjectSVGExportMixin`.
// This function is kept as a documented no-op for API parity.

/// https://www.typescriptlang.org/docs/handbook/mixins.html#alternative-pattern
///
/// No-op in Dart: returns [derivedCtor] unchanged.
T applyMixins<T>(T derivedCtor, List<Object> constructors) => derivedCtor;
