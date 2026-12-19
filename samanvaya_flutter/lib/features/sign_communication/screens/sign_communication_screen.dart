import 'package:flutter/foundation.dart';
// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../core/config/app_dependencies.dart';
import '../../../core/services/app_shell_contract.dart';
import '../../../core/services/preferences_service.dart';
import '../../../core/services/speech_coordinator.dart';
import '../models/sign_communication_config.dart';
import '../providers/captions_controller.dart';
import '../providers/sign_to_speech_controller.dart';
import '../providers/text_to_sign_controller.dart';
import '../services/communication_tts_service.dart';
import '../services/coordinated_communication_tts_service.dart';
import '../services/mock_communication_tts_service.dart';
import '../services/mock_sign_avatar_service.dart';
import '../services/mock_sign_recognition_service.dart';
import '../services/mock_speech_to_text_service.dart';
import '../services/mock_text_to_sign_service.dart';
import '../services/sign_avatar_service.dart';
import '../services/sign_recognition_service.dart';
import '../services/speech_to_text_service.dart';
import '../services/text_to_sign_service.dart';
import '../widgets/live_captions_panel.dart';
import '../widgets/sign_recognition_panel.dart';
import '../widgets/text_to_sign_panel.dart';

/// Communication workspace modes exposed on [SignCommunicationScreen].
enum SignCommunicationMode { liveCaptions, textToSign, signToSpeech }

/// Entry screen for Member 3 (Deaf & Sign Communication) mapped to
/// `/sign-communication`.
class SignCommunicationScreen extends StatefulWidget {
  const SignCommunicationScreen({
    super.key,
    this.initialMode = SignCommunicationMode.liveCaptions,
    this.speechToTextService,
    this.ttsService,
    this.speechCoordinator,
    this.signRecognitionService,
    this.textToSignService,
    this.signAvatarService,
    this.config = const SignCommunicationConfig(),
    this.configListenable,
  });

  final SignCommunicationMode initialMode;
  final SpeechToTextService? speechToTextService;
  final CommunicationTtsService? ttsService;
  final SpeechCoordinator? speechCoordinator;
  final SignRecognitionService? signRecognitionService;
  final TextToSignService? textToSignService;
  final SignAvatarService? signAvatarService;
  final SignCommunicationConfig config;
  final ValueListenable<SignCommunicationConfig>? configListenable;

  @override
  State<SignCommunicationScreen> createState() =>
      _SignCommunicationScreenState();
}

class _SignCommunicationScreenState extends State<SignCommunicationScreen> {
  late SignCommunicationMode _mode;
  late SignCommunicationConfig _activeConfig;

  MockSpeechToTextService? _ownedStt;
  CoordinatedCommunicationTtsService? _ownedCoordinatedTts;
  MockCommunicationTtsService? _ownedMockTts;
  MockSignRecognitionService? _ownedSignRecognition;
  MockSignAvatarService? _ownedSignAvatar;
  ValueListenable<PreferencesState>? _boundPreferencesState;
  bool _dependenciesBound = false;

  late final CaptionsController _captionsController;
  late final TextToSignController _textToSignController;
  late final SignToSpeechController _signToSpeechController;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _activeConfig = widget.configListenable?.value ?? widget.config;
    widget.configListenable?.addListener(_onConfigChanged);
  }

  AppDependencies? _maybeScopeDependencies(BuildContext context) {
    if (context.getInheritedWidgetOfExactType<AppDependenciesScope>() == null) {
      return null;
    }
    return AppDependenciesScope.of(context);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scopeDeps = _maybeScopeDependencies(context);

    if (!_dependenciesBound) {
      _dependenciesBound = true;
      if (widget.configListenable == null &&
          scopeDeps != null &&
          widget.config == const SignCommunicationConfig()) {
        _boundPreferencesState = scopeDeps.preferencesService.state;
        _activeConfig = SignCommunicationConfig.fromPreferencesDraft(
          _boundPreferencesState!.value.current,
        );
        _boundPreferencesState!.addListener(_onPreferencesChanged);
      }

      final stt =
          widget.speechToTextService ?? (_ownedStt = MockSpeechToTextService());
      final resolvedCoordinator =
          widget.speechCoordinator ?? scopeDeps?.speechCoordinator;
      final tts =
          widget.ttsService ??
          (resolvedCoordinator != null
              ? (_ownedCoordinatedTts = CoordinatedCommunicationTtsService(
                  speechCoordinator: resolvedCoordinator,
                  defaultLocale: _activeConfig.effectiveLocale,
                ))
              : (_ownedMockTts = MockCommunicationTtsService(
                  defaultLocale: _activeConfig.effectiveLocale,
                )));
      final recognition =
          widget.signRecognitionService ??
          (_ownedSignRecognition = MockSignRecognitionService());
      final textToSign =
          widget.textToSignService ?? const MockTextToSignService();
      final avatar =
          widget.signAvatarService ??
          (_ownedSignAvatar = MockSignAvatarService(
            reduceMotion: _activeConfig.reduceMotion,
          ));

      _captionsController = CaptionsController(
        speechToTextService: stt,
        ttsService: tts,
        config: _activeConfig,
      );
      _textToSignController = TextToSignController(
        textToSignService: textToSign,
        signAvatarService: avatar,
        config: _activeConfig,
      );
      _signToSpeechController = SignToSpeechController(
        signRecognitionService: recognition,
        ttsService: tts,
        config: _activeConfig,
      );
      return;
    }

    if (scopeDeps != null) {
      final updatedCoordinator = scopeDeps.speechCoordinator;
      if (widget.ttsService == null &&
          widget.speechCoordinator == null &&
          updatedCoordinator != null &&
          _ownedCoordinatedTts != null) {
        _ownedCoordinatedTts!.updateCoordinator(updatedCoordinator);
      }
      if (widget.configListenable == null &&
          widget.config == const SignCommunicationConfig() &&
          !identical(
            _boundPreferencesState,
            scopeDeps.preferencesService.state,
          )) {
        _boundPreferencesState?.removeListener(_onPreferencesChanged);
        _boundPreferencesState = scopeDeps.preferencesService.state;
        _boundPreferencesState!.addListener(_onPreferencesChanged);
        _applyConfig(
          SignCommunicationConfig.fromPreferencesDraft(
            _boundPreferencesState!.value.current,
          ),
        );
      }
    }
  }

  @override
  void didUpdateWidget(covariant SignCommunicationScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.configListenable != widget.configListenable) {
      oldWidget.configListenable?.removeListener(_onConfigChanged);
      if (widget.configListenable != null) {
        _boundPreferencesState?.removeListener(_onPreferencesChanged);
        _boundPreferencesState = null;
        widget.configListenable!.addListener(_onConfigChanged);
        _applyConfig(widget.configListenable!.value);
      } else {
        _applyConfig(widget.config);
      }
    } else if (widget.configListenable == null &&
        oldWidget.config != widget.config) {
      _applyConfig(widget.config);
    }
  }

  void _onConfigChanged() {
    final next = widget.configListenable?.value;
    if (next != null) {
      _applyConfig(next);
    }
  }

  void _onPreferencesChanged() {
    final prefDraft = _boundPreferencesState?.value.current;
    if (prefDraft != null) {
      _applyConfig(SignCommunicationConfig.fromPreferencesDraft(prefDraft));
    }
  }

  void _applyConfig(SignCommunicationConfig next) {
    if (!mounted) {
      return;
    }
    setState(() {
      _activeConfig = next;
    });
    _ownedSignAvatar?.reduceMotion = next.reduceMotion;
    _captionsController.updateConfig(next);
    _textToSignController.updateConfig(next);
    _signToSpeechController.updateConfig(next);
  }

  @override
  void dispose() {
    widget.configListenable?.removeListener(_onConfigChanged);
    _boundPreferencesState?.removeListener(_onPreferencesChanged);
    _captionsController.dispose();
    _textToSignController.dispose();
    _signToSpeechController.dispose();
    _ownedStt?.dispose();
    _ownedCoordinatedTts?.dispose();
    _ownedMockTts?.dispose();
    _ownedSignRecognition?.dispose();
    _ownedSignAvatar?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = _activeConfig.clampedTextScale;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Deaf & Sign Communication',
          style: TextStyle(fontSize: 19 * scale),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Chip(
                label: Text(
                  (_ownedCoordinatedTts != null ||
                          widget.ttsService
                              is CoordinatedCommunicationTtsService)
                      ? 'ISL · Coordinated'
                      : 'ISL · Mock',
                  style: TextStyle(fontSize: 12 * scale),
                ),
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              decoration: BoxDecoration(
                color: _activeConfig.highContrast
                    ? colors.surface
                    : colors.surfaceContainerLow,
                border: Border(
                  bottom: BorderSide(
                    color: _activeConfig.highContrast
                        ? colors.onSurface
                        : colors.outlineVariant,
                    width: _activeConfig.highContrast ? 2 : 1,
                  ),
                ),
              ),
              child: _ModeSelector(
                selectedMode: _mode,
                highContrast: _activeConfig.highContrast,
                textScale: scale,
                onChanged: (nextMode) {
                  setState(() {
                    _mode = nextMode;
                  });
                },
              ),
            ),
            Expanded(
              child: switch (_mode) {
                SignCommunicationMode.liveCaptions => LiveCaptionsPanel(
                  controller: _captionsController,
                ),
                SignCommunicationMode.textToSign => TextToSignPanel(
                  controller: _textToSignController,
                ),
                SignCommunicationMode.signToSpeech => SignRecognitionPanel(
                  controller: _signToSpeechController,
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeSelector extends StatelessWidget {
  const _ModeSelector({
    required this.selectedMode,
    required this.highContrast,
    required this.textScale,
    required this.onChanged,
  });

  final SignCommunicationMode selectedMode;
  final bool highContrast;
  final double textScale;
  final ValueChanged<SignCommunicationMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _ModeButton(
          label: 'Live Captions',
          icon: Icons.closed_caption_outlined,
          selected: selectedMode == SignCommunicationMode.liveCaptions,
          highContrast: highContrast,
          textScale: textScale,
          colors: colors,
          onTap: () => onChanged(SignCommunicationMode.liveCaptions),
        ),
        _ModeButton(
          label: 'Text-to-Sign',
          icon: Icons.accessibility_new,
          selected: selectedMode == SignCommunicationMode.textToSign,
          highContrast: highContrast,
          textScale: textScale,
          colors: colors,
          onTap: () => onChanged(SignCommunicationMode.textToSign),
        ),
        _ModeButton(
          label: 'Sign-to-Speech',
          icon: Icons.sign_language,
          selected: selectedMode == SignCommunicationMode.signToSpeech,
          highContrast: highContrast,
          textScale: textScale,
          colors: colors,
          onTap: () => onChanged(SignCommunicationMode.signToSpeech),
        ),
      ],
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.highContrast,
    required this.textScale,
    required this.colors,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool highContrast;
  final double textScale;
  final ColorScheme colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = selected
        ? FilledButton.styleFrom(
            minimumSize: const Size(124, 48),
            side: highContrast
                ? BorderSide(color: colors.onSurface, width: 2)
                : null,
          )
        : OutlinedButton.styleFrom(
            minimumSize: const Size(124, 48),
            side: highContrast
                ? BorderSide(color: colors.onSurface, width: 1.5)
                : null,
          );

    if (selected) {
      return Semantics(
        selected: true,
        button: true,
        child: FilledButton.icon(
          onPressed: onTap,
          style: style,
          icon: Icon(icon),
          label: Text(label, style: TextStyle(fontSize: 13 * textScale)),
        ),
      );
    }

    return Semantics(
      selected: false,
      button: true,
      child: OutlinedButton.icon(
        onPressed: onTap,
        style: style,
        icon: Icon(icon),
        label: Text(label, style: TextStyle(fontSize: 13 * textScale)),
      ),
    );
  }
}
