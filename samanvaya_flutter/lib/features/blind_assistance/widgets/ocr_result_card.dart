// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../blind_assistance_design_tokens.dart';
import '../models/blind_assistance_models.dart';

/// Editorial card displaying recognized document/signboard text with pill
/// Read Aloud / Stop Audio actions and clear ephemeral privacy note.
class OcrResultCard extends StatelessWidget {
  const OcrResultCard({
    super.key,
    required this.result,
    required this.onReadAloud,
    required this.onStopSpeech,
  });

  final OcrResult? result;
  final VoidCallback onReadAloud;
  final VoidCallback onStopSpeech;

  @override
  Widget build(BuildContext context) {
    final t = SamanvayaDesignTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: t.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const EditorialEyebrow('Document & signboard reader'),
                    const SizedBox(height: 4),
                    Text(
                      'Recognized Text (OCR)',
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
            'OCR text stays ephemeral in memory and is never saved.',
            style: textTheme.bodySmall?.copyWith(color: t.secondaryText),
          ),
          const SizedBox(height: 16),
          Divider(height: 1, color: t.border),
          const SizedBox(height: 16),
          if (result == null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                color: t.secondaryBackground,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: t.border),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.document_scanner_outlined,
                    size: 20,
                    color: t.eyebrowText,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Tap "Read Text (OCR)" below to capture and inspect a '
                      'signboard or document.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: t.secondaryText,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else if (result!.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                color: t.secondaryBackground,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: t.border),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.text_fields_rounded,
                    size: 20,
                    color: t.eyebrowText,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'No readable text detected in the captured frame.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: t.secondaryText,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            Semantics(
              liveRegion: true,
              label: 'Recognized text: ${result!.fullText}',
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: t.secondaryBackground,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: t.border),
                ),
                child: SelectableText(
                  result!.fullText,
                  style: textTheme.bodyLarge?.copyWith(
                    color: t.primaryText,
                    height: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  onPressed: onReadAloud,
                  icon: const Icon(Icons.volume_up_outlined, size: 18),
                  label: const Text('Read Aloud'),
                  style: FilledButton.styleFrom(
                    backgroundColor: t.primaryButton,
                    foregroundColor: t.primaryButtonText,
                    shape: const StadiumBorder(),
                    minimumSize: const Size(152, 48),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: onStopSpeech,
                  icon: const Icon(Icons.stop_circle_outlined, size: 18),
                  label: const Text('Stop Audio'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: t.primaryText,
                    backgroundColor: t.card,
                    side: BorderSide(color: t.border),
                    shape: const StadiumBorder(),
                    minimumSize: const Size(140, 48),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
