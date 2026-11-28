// Port of fabric.js `src/Pattern/types.ts`.

/// TS: `'repeat' | 'repeat-x' | 'repeat-y' | 'no-repeat'`
typedef PatternRepeat = String;

/// TS: `Partial<Pick<Pattern, ExportedKeys>> & { source: CanvasImageSource }`.
/// Keys: `crossOrigin`, `offsetX`, `offsetY`, `patternTransform`, `repeat`,
/// `source`.
typedef PatternOptions = Map<String, dynamic>;

/// TS: `Omit<PatternOptions, 'source'> & { type: 'pattern'; source: string }`.
typedef SerializedPatternOptions = Map<String, dynamic>;
