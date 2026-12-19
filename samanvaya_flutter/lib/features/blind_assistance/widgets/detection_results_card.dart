// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../blind_assistance_design_tokens.dart';
import '../models/blind_assistance_models.dart';

/// Editorial card displaying detected objects, people, and obstacles with
/// left/center/right direction chips and approximate proximity labels.
class DetectionResultsCard extends StatelessWidget {
  const DetectionResultsCard({super.key, required this.result});

  final DetectionResult? result;

  @override
  Widget build(BuildContext context) {
    final t = SamanvayaDesignTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final items = result?.items ?? const <DetectedItem>[];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: t.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const EditorialEyebrow('Spatial awareness'),
                    const SizedBox(height: 4),
                    Text(
                      'Detected Surroundings',
                      style: textTheme.titleMedium?.copyWith(
                        color: t.primaryText,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ),
              ),
              if (result?.isSimulated ?? false)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: t.accentSoft,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: t.border),
                  ),
                  child: Text(
                    'SIMULATED',
                    style: textTheme.labelSmall?.copyWith(
                      color: t.accentInk,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.9,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Proximity labels are approximate heuristics only — never rely on '
            'them as exact physical distances or safety-critical guidance.',
            style: textTheme.bodySmall?.copyWith(
              color: t.secondaryText,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          Divider(height: 1, color: t.border),
          const SizedBox(height: 16),
          if (result == null)
            _EmptyPanel(
              icon: Icons.radar_rounded,
              message:
                  'Tap "Scan Once" or "Start Live Scan" to analyze a frame.',
            )
          else if (items.isEmpty)
            const _EmptyPanel(
              icon: Icons.check_circle_outline_rounded,
              message: 'No objects or people above the confidence threshold.',
              isSuccess: true,
            )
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
    );
  }
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({
    required this.icon,
    required this.message,
    this.isSuccess = false,
  });

  final IconData icon;
  final String message;
  final bool isSuccess;

  @override
  Widget build(BuildContext context) {
    final t = SamanvayaDesignTokens.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        color: isSuccess ? t.successSoft : t.secondaryBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isSuccess ? t.successBorder : t.border),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: isSuccess ? t.success : t.eyebrowText,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: isSuccess ? t.success : t.secondaryText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetectionRow extends StatelessWidget {
  const _DetectionRow({required this.item});

  final DetectedItem item;

  @override
  Widget build(BuildContext context) {
    final t = SamanvayaDesignTokens.of(context);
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
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isNear ? t.dangerSoft : t.secondaryBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isNear ? t.dangerBorder : t.border,
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: isNear ? t.danger : t.primaryText,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.label,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: isNear ? t.danger : t.primaryText,
                    ),
                  ),
                ),
                Text(
                  '$confidencePct%',
                  style: textTheme.labelLarge?.copyWith(
                    color: isNear ? t.danger : t.secondaryText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: item.confidence.clamp(0.0, 1.0),
                minHeight: 4,
                backgroundColor: t.card,
                valueColor: AlwaysStoppedAnimation<Color>(
                  isNear ? t.danger : t.accent,
                ),
              ),
            ),
            const SizedBox(height: 10),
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
    final t = SamanvayaDesignTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: t.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: t.primaryText),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: t.primaryText,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}
