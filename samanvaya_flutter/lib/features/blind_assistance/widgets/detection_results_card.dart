// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/blind_assistance_models.dart';

/// Displays detected objects, people, and obstacles with left/center/right
/// direction hints and approximate proximity labels.
class DetectionResultsCard extends StatelessWidget {
  const DetectionResultsCard({
    super.key,
    required this.result,
  });

  final DetectionResult? result;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final items = result?.items ?? const <DetectedItem>[];

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.sensors_outlined, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Detected Surroundings',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (result?.isSimulated ?? false)
                  Text(
                    'SIMULATED',
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.tertiary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Proximity labels are approximate heuristics only — never rely on '
              'them as exact physical distances or safety-critical guidance.',
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            if (result == null)
              const Text('Tap "Scan Once" or "Start Scan" to analyze a frame.')
            else if (items.isEmpty)
              const Text('No objects or people above the confidence threshold.')
            else
              Column(
                children: items
                    .map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _DetectionRow(item: item),
                      ),
                    )
                    .toList(growable: false),
              ),
          ],
        ),
      ),
    );
  }
}

class _DetectionRow extends StatelessWidget {
  const _DetectionRow({required this.item});

  final DetectedItem item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isNear = item.proximityHint == ProximityLevel.near;

    final icon = switch (item.category) {
      DetectedCategory.person => Icons.person_outline,
      DetectedCategory.obstacle => Icons.warning_amber_rounded,
      DetectedCategory.object => Icons.category_outlined,
    };

    final directionIcon = switch (item.relativePosition) {
      RelativePosition.left => Icons.arrow_back_rounded,
      RelativePosition.center => Icons.arrow_upward_rounded,
      RelativePosition.right => Icons.arrow_forward_rounded,
    };

    final confidencePct = (item.confidence * 100).round();

    return Semantics(
      label: '${item.toAnnouncement()}. Confidence $confidencePct percent.',
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isNear ? scheme.errorContainer : scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isNear ? scheme.error : scheme.outlineVariant,
            width: isNear ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  color: isNear ? scheme.onErrorContainer : scheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.label,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: isNear
                          ? scheme.onErrorContainer
                          : scheme.onSurface,
                    ),
                  ),
                ),
                Text(
                  '$confidencePct%',
                  style: textTheme.labelLarge?.copyWith(
                    color: isNear
                        ? scheme.onErrorContainer
                        : scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _InfoChip(
                  icon: directionIcon,
                  label: item.positionLabel.toUpperCase(),
                ),
                _InfoChip(
                  icon: isNear
                      ? Icons.priority_high_rounded
                      : Icons.straighten_outlined,
                  label: item.proximityLabel,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: scheme.onSurface),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
