import 'package:flutter/foundation.dart';

/// Allowed bone transform properties in ISL JSON animation files.
enum IslBoneProperty { rotation }

/// Allowed Cartesian axes for Euler rotation keyframes.
enum IslBoneAxis { x, y, z }

/// Direction sign used by the reference Three.js step interpolator.
enum IslStepDirection {
  positive('+'),
  negative('-');

  const IslStepDirection(this.symbol);
  final String symbol;

  static IslStepDirection parse(String raw) {
    return switch (raw.trim()) {
      '+' => IslStepDirection.positive,
      '-' => IslStepDirection.negative,
      _ => throw FormatException('Invalid animation step direction "$raw".'),
    };
  }
}

/// Single bone-rotation target inside an animation stage.
@immutable
class IslKeyframeStep {
  const IslKeyframeStep({
    required this.bone,
    required this.property,
    required this.axis,
    required this.targetRadians,
    required this.direction,
  });

  factory IslKeyframeStep.fromJson(Map<String, dynamic> json) {
    final bone = (json['bone'] as String?)?.trim() ?? '';
    if (bone.isEmpty) {
      throw const FormatException('Keyframe step requires a non-empty "bone".');
    }

    final rawProp = (json['property'] as String?)?.trim() ?? '';
    if (rawProp != 'rotation') {
      throw FormatException(
        'Unsupported bone property "$rawProp" on bone "$bone".',
      );
    }

    final rawAxis = (json['axis'] as String?)?.trim() ?? '';
    final axis = switch (rawAxis) {
      'x' => IslBoneAxis.x,
      'y' => IslBoneAxis.y,
      'z' => IslBoneAxis.z,
      _ => throw FormatException('Invalid rotation axis "$rawAxis".'),
    };

    final rawRadians = json['targetRadians'];
    if (rawRadians is! num || !rawRadians.isFinite) {
      throw FormatException(
        'Invalid "targetRadians" value "$rawRadians" for bone "$bone".',
      );
    }

    final rawDirection = (json['direction'] as String?)?.trim() ?? '';
    final direction = IslStepDirection.parse(rawDirection);

    return IslKeyframeStep(
      bone: bone,
      property: IslBoneProperty.rotation,
      axis: axis,
      targetRadians: rawRadians.toDouble(),
      direction: direction,
    );
  }

  final String bone;
  final IslBoneProperty property;
  final IslBoneAxis axis;
  final double targetRadians;
  final IslStepDirection direction;

  Map<String, dynamic> toJson() => {
    'bone': bone,
    'property': 'rotation',
    'axis': axis.name,
    'targetRadians': targetRadians,
    'direction': direction.symbol,
  };

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is IslKeyframeStep &&
            runtimeType == other.runtimeType &&
            bone == other.bone &&
            property == other.property &&
            axis == other.axis &&
            targetRadians == other.targetRadians &&
            direction == other.direction;
  }

  @override
  int get hashCode =>
      Object.hash(bone, property, axis, targetRadians, direction);
}

/// Parsed animation clip or neutral resting pose extracted from JSON assets.
@immutable
class IslAnimationClip {
  IslAnimationClip({
    required this.id,
    required this.category,
    required this.durationMs,
    required List<List<IslKeyframeStep>> stages,
    this.isWordTranslation = true,
  }) : stages = List.unmodifiable(
         stages.map((stage) => List<IslKeyframeStep>.unmodifiable(stage)),
       );

  factory IslAnimationClip.fromJson(Map<String, dynamic> json) {
    final rawId =
        (json['gloss'] as String?)?.trim() ??
        (json['id'] as String?)?.trim() ??
        '';
    if (rawId.isEmpty) {
      throw const FormatException(
        'Animation JSON must include a non-empty "gloss" or "id".',
      );
    }

    final category = (json['category'] as String?)?.trim() ?? 'word';
    final durationMs = (json['durationMs'] as num?)?.toInt() ?? 1200;
    if (durationMs <= 0) {
      throw FormatException(
        'Animation "$rawId" has invalid durationMs ($durationMs).',
      );
    }

    final rawStages = json['stages'];
    if (rawStages is! List || rawStages.isEmpty) {
      throw FormatException(
        'Animation "$rawId" must contain at least one keyframe stage.',
      );
    }

    final parsedStages = <List<IslKeyframeStep>>[];
    for (final rawStage in rawStages) {
      if (rawStage is! List) {
        throw FormatException(
          'Animation "$rawId" contains a non-list stage entry.',
        );
      }
      final steps = <IslKeyframeStep>[];
      for (final rawStep in rawStage) {
        if (rawStep is! Map<String, dynamic>) {
          throw FormatException(
            'Animation "$rawId" contains an invalid keyframe step object.',
          );
        }
        steps.add(IslKeyframeStep.fromJson(rawStep));
      }
      parsedStages.add(steps);
    }

    final isWordTranslation = json['isWordTranslation'] as bool? ?? true;

    return IslAnimationClip(
      id: rawId,
      category: category,
      durationMs: durationMs,
      stages: parsedStages,
      isWordTranslation: isWordTranslation,
    );
  }

  final String id;
  final String category;
  final int durationMs;
  final List<List<IslKeyframeStep>> stages;
  final bool isWordTranslation;

  Set<String> get referencedBones => {
    for (final stage in stages)
      for (final step in stage) step.bone,
  };

  Map<String, dynamic> toJson() => {
    'id': id,
    'category': category,
    'durationMs': durationMs,
    'isWordTranslation': isWordTranslation,
    'stages': [
      for (final stage in stages) [for (final step in stage) step.toJson()],
    ],
  };
}
