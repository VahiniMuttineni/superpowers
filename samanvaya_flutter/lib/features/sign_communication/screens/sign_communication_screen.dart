import 'dart:async';

import 'package:flutter/foundation.dart';
// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../core/config/app_dependencies.dart';
import '../../../core/services/app_shell_contract.dart';
import '../../../core/services/preferences_service.dart';
import '../../../core/services/speech_coordinator.dart';
import '../models/sign_avatar_playback_state.dart';
import '../models/sign_communication_config.dart';
import '../providers/captions_controller.dart';
import '../providers/sign_to_speech_controller.dart';
import '../providers/text_to_sign_controller.dart';
import '../services/communication_tts_service.dart';
import '../services/coordinated_communication_tts_service.dart';
import '../services/humanoid_avatar_config.dart';
import '../services/keyframed_sign_avatar_service.dart';
import '../services/mock_communication_tts_service.dart';
import '../services/mock_sign_recognition_service.dart';
import '../services/mock_speech_to_text_service.dart';
import '../services/mock_text_to_sign_service.dart';
import '../services/sign_avatar_service.dart';
import '../services/sign_recognition_service.dart';
import '../services/speech_to_text_service.dart';
import '../services/text_to_sign_service.dart';
import '../services/webview_avatar_renderer_adapter.dart';
import '../theme/sign_editorial_theme.dart';
import '../widgets/editorial_ui_primitives.dart';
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
  KeyframedSignAvatarService? _ownedSignAvatar;
  ValueListenable<PreferencesState>? _boundPreferencesState;
  bool _dependenciesBound = false;
  bool _avatarAutoInitAttempted = false;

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
          (_ownedSignAvatar = KeyframedSignAvatarService(
            rendererAdapter: WebViewAvatarRendererAdapter(
              allowTemporaryFixtureFallback: false,
            ),
            avatarAssetPath: HumanoidAvatarAssets.realisticAvatarPath,
            preloadedDefaultPose: HumanoidAvatarAssets.neutralPoseClip(),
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
      if (_mode == SignCommunicationMode.textToSign) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _maybeAutoInitAvatar();
        });
      }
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

  void _maybeAutoInitAvatar() {
    final avatar = _ownedSignAvatar;
    if (!mounted ||
        _avatarAutoInitAttempted ||
        avatar == null ||
        avatar.isRendererReady ||
        avatar.playbackState.value.status != SignAvatarPlaybackStatus.idle) {
      return;
    }
    _avatarAutoInitAttempted = true;
    unawaited(_textToSignController.initialize());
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
    _ownedSignAvatar?.syncPreferences(
      highContrast: next.highContrast,
      reduceMotion: next.reduceMotion,
    );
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
    final hostTheme = Theme.of(context);
    final brightness = hostTheme.brightness;
    final palette = SignEditorialPalette.resolve(
      config: _activeConfig,
      brightness: brightness,
    );
    final scopedTheme = SignEditorialTheme.build(
      config: _activeConfig,
      brightness: brightness,
      baseTheme: hostTheme,
    );
    final isCoordinated =
        _ownedCoordinatedTts != null ||
        widget.ttsService is CoordinatedCommunicationTtsService;

    return Theme(
      data: scopedTheme,
      child: Scaffold(
        backgroundColor: palette.background,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _WorkspaceHeader(
                palette: palette,
                textScale: scale,
                isCoordinated: isCoordinated,
                selectedMode: _mode,
                onModeChanged: (nextMode) {
                  setState(() {
                    _mode = nextMode;
                  });
                  if (nextMode == SignCommunicationMode.textToSign) {
                    _maybeAutoInitAvatar();
                  }
                },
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
      ),
    );
  }
}

class _WorkspaceHeader extends StatelessWidget {
  const _WorkspaceHeader({
    required this.palette,
    required this.textScale,
    required this.isCoordinated,
    required this.selectedMode,
    required this.onModeChanged,
  });

  final SignEditorialPalette palette;
  final double textScale;
  final bool isCoordinated;
  final SignCommunicationMode selectedMode;
  final ValueChanged<SignCommunicationMode> onModeChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: palette.background,
        border: Border(
          bottom: BorderSide(
            color: palette.border,
            width: palette.borderWidth,
          ),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              palette.pagePadding,
              palette.simplifiedLayout ? 14 : 16,
              palette.pagePadding,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!palette.simplifiedLayout) ...[
                          Text(
                            'SAMANVAYA · ACCESSIBLE COMMUNICATION',
                            style: SignEditorialTheme.eyebrowStyle(
                              palette,
                              textScale,
                            ),
                          ),
                          const SizedBox(height: 4),
                        ],
                        Semantics(
                          header: true,
                          child: Text(
                            'Deaf & Sign Communication',
                            style: SignEditorialTheme.displayHeadingStyle(
                              palette,
                              textScale,
                              size: 23,
                            ),
                          ),
                        ),
                      ],
                    ),
                    EditorialPillBadge(
                      label: isCoordinated ? 'ISL · Coordinated' : 'ISL · Mock',
                      backgroundColor: palette.highContrast
                          ? palette.cardBackground
                          : isCoordinated
                          ? palette.successSurface
                          : palette.cardBackground,
                      foregroundColor: palette.highContrast
                          ? palette.textPrimary
                          : isCoordinated
                          ? palette.onSuccessSurface
                          : palette.textPrimary,
                      borderColor: palette.highContrast
                          ? palette.border
                          : isCoordinated
                          ? palette.successBorder
                          : palette.border,
                      borderWidth: palette.borderWidth,
                      dotColor: palette.highContrast
                          ? palette.textPrimary
                          : isCoordinated
                          ? palette.successAccent
                          : palette.accent,
                      textScale: textScale,
                    ),
                  ],
                ),
                SizedBox(height: palette.simplifiedLayout ? 10 : 12),
                _HorizontalModeNav(
                  palette: palette,
                  textScale: textScale,
                  selectedMode: selectedMode,
                  onChanged: onModeChanged,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HorizontalModeNav extends StatelessWidget {
  const _HorizontalModeNav({
    required this.palette,
    required this.textScale,
    required this.selectedMode,
    required this.onChanged,
  });

  final SignEditorialPalette palette;
  final double textScale;
  final SignCommunicationMode selectedMode;
  final ValueChanged<SignCommunicationMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _HorizontalNavTab(
          label: 'Live Captions',
          icon: Icons.closed_caption_outlined,
          selected: selectedMode == SignCommunicationMode.liveCaptions,
          palette: palette,
          textScale: textScale,
          onTap: () => onChanged(SignCommunicationMode.liveCaptions),
        ),
        _HorizontalNavTab(
          label: 'Text-to-Sign',
          icon: Icons.accessibility_new_rounded,
          selected: selectedMode == SignCommunicationMode.textToSign,
          palette: palette,
          textScale: textScale,
          onTap: () => onChanged(SignCommunicationMode.textToSign),
        ),
        _HorizontalNavTab(
          label: 'Sign-to-Speech',
          icon: Icons.sign_language_rounded,
          selected: selectedMode == SignCommunicationMode.signToSpeech,
          palette: palette,
          textScale: textScale,
          onTap: () => onChanged(SignCommunicationMode.signToSpeech),
        ),
      ],
    );
  }
}

class _HorizontalNavTab extends StatelessWidget {
  const _HorizontalNavTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.palette,
    required this.textScale,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final SignEditorialPalette palette;
  final double textScale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final underlineColor = selected ? palette.textPrimary : Colors.transparent;
    final foregroundColor = selected
        ? palette.textPrimary
        : palette.textSecondary;

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          hoverColor: palette.secondaryBackground.withAlpha(140),
          focusColor: palette.secondaryBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
          child: Container(
            constraints: BoxConstraints(minHeight: palette.minTouchTarget),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: underlineColor,
                  width: selected ? 2.2 : 2.0,
                ),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 17, color: foregroundColor),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13.5 * textScale,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: foregroundColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
