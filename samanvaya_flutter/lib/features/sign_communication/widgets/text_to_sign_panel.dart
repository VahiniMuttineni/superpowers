// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../providers/text_to_sign_controller.dart';
import 'communication_status_banner.dart';
import 'sign_avatar_view_contract.dart';

/// Text-to-ISL sign sequence conversion and 3D avatar playback panel.
class TextToSignPanel extends StatefulWidget {
  const TextToSignPanel({super.key, required this.controller});

  final TextToSignController controller;

  @override
  State<TextToSignPanel> createState() => _TextToSignPanelState();
}

class _TextToSignPanelState extends State<TextToSignPanel> {
  static const List<String> _samplePhrases = [
    'Namaste',
    'Thank you help',
    'Water please',
    'Doctor pain',
    'Hello appointment',
  ];

  late final TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.controller.inputText);
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _triggerPhrase(String phrase) {
    _textController.value = TextEditingValue(
      text: phrase,
      selection: TextSelection.collapsed(offset: phrase.length),
    );
    widget.controller.convertAndPlay(phrase);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final cfg = ctrl.config;
        final scale = cfg.clampedTextScale;

        final avatarSection = SignAvatarViewContract(
          avatarService: ctrl.avatarService,
          reduceMotion: cfg.reduceMotion,
          highContrast: cfg.highContrast,
          sensoryFriendlyMode: cfg.sensoryFriendlyMode,
          textScale: scale,
          sourceText: ctrl.lastResult?.sourceText,
          fingerspellingActive: ctrl.usedFingerspellingFallback,
          onUnsupportedToken: ctrl.recordUnsupportedToken,
          onRetry: ctrl.initialize,
        );

        final composerSection = _buildComposerSection(context, ctrl, scale);

        return LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 820;
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CommunicationStatusBanner(
                    stateInfo: ctrl.statusInfo,
                    highContrast: cfg.highContrast,
                    textScale: scale,
                    onRetry: ctrl.initialize,
                  ),
                  if (ctrl.statusInfo.message != null &&
                      ctrl.statusInfo.message!.isNotEmpty)
                    const SizedBox(height: 12),
                  if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 5, child: avatarSection),
                        const SizedBox(width: 16),
                        Expanded(flex: 6, child: composerSection),
                      ],
                    )
                  else ...[
                    avatarSection,
                    const SizedBox(height: 16),
                    composerSection,
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildComposerSection(
    BuildContext context,
    TextToSignController ctrl,
    double scale,
  ) {
    final cfg = ctrl.config;
    final colors = Theme.of(context).colorScheme;
    final borderColor = cfg.highContrast
        ? colors.onSurface
        : colors.outlineVariant;
    final result = ctrl.lastResult;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cfg.highContrast ? colors.surface : colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: cfg.highContrast ? 2 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Text-to-ISL Sign Demo',
            style: TextStyle(fontSize: 16 * scale, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _textController,
            minLines: 1,
            maxLines: 3,
            textInputAction: TextInputAction.done,
            onChanged: ctrl.setInputText,
            onSubmitted: (value) => ctrl.convertAndPlay(value),
            decoration: const InputDecoration(
              labelText: 'English phrase for ISL avatar',
              hintText: 'Try: Namaste, thank you, water please',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () => ctrl.convertAndPlay(_textController.text),
                style: FilledButton.styleFrom(minimumSize: const Size(160, 48)),
                icon: const Icon(Icons.sign_language),
                label: const Text('Convert & Sign'),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  _textController.clear();
                  ctrl.clear();
                },
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(100, 48),
                ),
                icon: const Icon(Icons.clear),
                label: const Text('Clear'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Starter ISL Sample Phrases',
            style: TextStyle(
              fontSize: 13 * scale,
              fontWeight: FontWeight.w600,
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final phrase in _samplePhrases)
                ActionChip(
                  label: Text(phrase),
                  onPressed: () => _triggerPhrase(phrase),
                ),
            ],
          ),
          if (result != null && result.tokens.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'ISL Gloss Sequence',
              style: TextStyle(
                fontSize: 14 * scale,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final token in result.tokens)
                  Chip(
                    avatar: Icon(
                      token.isSupported
                          ? Icons.check_circle_outline
                          : Icons.text_fields,
                      size: 16,
                    ),
                    label: Text(
                      token.isSupported
                          ? token.gloss
                          : '${token.gloss} (Fallback)',
                    ),
                  ),
              ],
            ),
            if (result.hasUnsupportedWords) ...[
              const SizedBox(height: 10),
              Text(
                ctrl.usedFingerspellingFallback
                    ? 'Unsupported word(s) shown via A–Z fingerspelling fallback '
                          '(letter spelling only, not a grammatical ISL sentence): '
                          '${result.unsupportedWords.join(', ')}'
                    : 'Unsupported words (text fallback only): '
                          '${result.unsupportedWords.join(', ')}',
                style: TextStyle(
                  fontSize: 13 * scale,
                  fontWeight: FontWeight.w600,
                  color: cfg.highContrast ? colors.onSurface : colors.tertiary,
                ),
              ),
            ],
          ],
          const SizedBox(height: 12),
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Fingerspell unsupported words (A–Z fallback)',
                style: TextStyle(fontSize: 13 * scale),
              ),
              subtitle: Text(
                'Spells unsupported words letter-by-letter; not an ISL word or grammar translation.',
                style: TextStyle(fontSize: 11 * scale),
              ),
              value: ctrl.allowFingerspellingFallback,
              onChanged: ctrl.setAllowFingerspellingFallback,
            ),
          ),
        ],
      ),
    );
  }
}
