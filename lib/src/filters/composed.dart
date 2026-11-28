// Port of fabric.js `src/filters/Composed.ts`.

import '../class_registry.dart';
import 'base_filter.dart';
import 'typedefs.dart';

/// A container class that knows how to apply a sequence of filters to an input image.
class Composed extends BaseFilter {
  /// A non sparse array of filters to apply
  List<BaseFilter> subFilters = <BaseFilter>[];

  static const String classType = 'Composed';
  @override
  String get constructorType => classType;

  Composed([Map<String, dynamic>? options]) : super(options) {
    final optSubFilters = options?['subFilters'];
    subFilters = optSubFilters != null
        ? List<BaseFilter>.from(optSubFilters as List)
        : <BaseFilter>[];
  }

  /// Apply this container's filters to the input image provided.
  ///
  /// @param {Object} options
  /// @param {Number} options.passes The number of filters remaining to be applied.
  @override
  void applyTo(TPipelineState options) {
    if (options is TWebGLPipelineState) {
      options.passes += subFilters.length - 1;
    }
    for (final filter in subFilters) {
      filter.applyTo(options);
    }
  }

  /// Serialize this filter into JSON.
  /// @returns {Object} A JSON representation of this filter.
  @override
  Map<String, dynamic> toObject() {
    return {
      'type': type,
      'subFilters': subFilters.map((filter) => filter.toObject()).toList(),
    };
  }

  @override
  bool isNeutralState([Object? options]) {
    return !subFilters.any((filter) => !filter.isNeutralState());
  }

  @override
  Object? getProperty(String key) {
    switch (key) {
      case 'subFilters':
        return subFilters;
      default:
        return super.getProperty(key);
    }
  }

  @override
  void setProperty(String key, Object? value) {
    switch (key) {
      case 'subFilters':
        subFilters = value == null
            ? <BaseFilter>[]
            : List<BaseFilter>.from(value as List);
        break;
      default:
        super.setProperty(key, value);
    }
  }

  /// Deserialize a JSON definition of a ComposedFilter into a concrete instance.
  /// @param {oject} object Object to create an instance from
  /// @param {object} [options]
  /// @param {AbortSignal} [options.signal] handle aborting `BlendImage` filter loading, see https://developer.mozilla.org/en-US/docs/Web/API/AbortController/signal
  /// @returns {Promise<Composed>}
  static Future<Composed> fromObject(
    Map<String, dynamic> object, [
    Map<String, dynamic>? options,
  ]) async {
    final subFilters = (object['subFilters'] as List?) ?? const [];
    final enlivedFilters = await Future.wait(
      subFilters.map((filter) {
        final f = Map<String, dynamic>.from(filter as Map);
        return classRegistry.getClass(f['type'] as String).fromObject!(
            f, options);
      }),
    );
    return Composed({
      'subFilters': enlivedFilters.cast<BaseFilter>().toList(),
    });
  }
}
