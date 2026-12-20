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
import '../services/bundled_text_to_sign_service.dart';
import '../services/communication_tts_service.dart';
import '../services/coordinated_communication_tts_service.dart';
import '../services/humanoid_avatar_config.dart';
import '../services/keyframed_sign_avatar_service.dart';
import '../services/mock_communication_tts_service.dart';
import '../services/mock_sign_recognition_service.dart';
import '../services/sign_avatar_service.dart';
import '../services/sign_recognition_service.dart';
import '../services/speech_to_text_factory.dart';
import '../services/speech_to_text_service.dart';
import '../services/text_to_sign_service.dart';
import '../services/webview_avatar_renderer_adapter.dart';
import '../theme/sign_editorial_theme.dart';
import '../widgets/live_captions_panel.dart';
import '../widgets/text_to_sign_panel.dart';

/// Communication workspace modes exposed on [SignCommunicationScreen].
enum SignCommunicationMode { liveCaptions, textToSign, signToSpeech }

/// Profile-aware panel visibility for [SignCommunicationScreen].
///
/// - [full] renders both Live Captions and the 3D Text-to-Sign studio
///   (legacy standalone previews/tests only).
/// - [liveCaptionsOnly] renders solely the spacious Live Captions & Typed Reply
///   conversation page without instantiating the 3D avatar pipeline.
/// - [textToSignOnly] renders solely the 3D Text-to-Sign studio without
///   instantiating microphone / speech-to-text services (shared by Hearing and
///   Speech Assistance).
enum SignWorkspaceMode { full, liveCaptionsOnly, textToSignOnly }

/// Entry screen for Member 3 (Deaf & Sign Communication) mapped to
/// `/sign-communication`.
class SignCommunicationScreen extends StatefulWidget {
  const SignCommunicationScreen({
    super.key,
    this.initialMode = SignCommunicationMode.liveCaptions,
    this.workspaceMode = SignWorkspaceMode.full,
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
  final SignWorkspaceMode workspaceMode;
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
  late SignCommunicationConfig _activeConfig;
  SpeechToTextService? _ownedStt;
  CoordinatedCommunicationTtsService? _ownedCoordinatedTts;
  MockCommunicationTtsService? _ownedMockTts;
  MockSignRecognitionService? _ownedSignRecognition;
  KeyframedSignAvatarService? _ownedSignAvatar;
  ValueListenable<PreferencesState>? _boundPreferencesState;
  bool _dependenciesBound = false;
  bool _avatarAutoInitAttempted = false;

  CaptionsController? _captionsController;
  TextToSignController? _textToSignController;
  SignToSpeechController? _signToSpeechController;

  bool get _isLiveCaptionsOnly =>
      widget.workspaceMode == SignWorkspaceMode.liveCaptionsOnly;
  bool get _isTextToSignOnly =>
      widget.workspaceMode == SignWorkspaceMode.textToSignOnly;

  @override
  void initState() {
    super.initState();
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
      if (!_isTextToSignOnly) {
        final stt =
            widget.speechToTextService ??
            (_ownedStt = createDefaultSpeechToTextService());
        final recognition =
            widget.signRecognitionService ??
            (_ownedSignRecognition = MockSignRecognitionService());
        _captionsController = CaptionsController(
          speechToTextService: stt,
          ttsService: tts,
          config: _activeConfig,
        );
        _signToSpeechController = SignToSpeechController(
          signRecognitionService: recognition,
          ttsService: tts,
          config: _activeConfig,
        );
      }
      if (!_isLiveCaptionsOnly) {
        final textToSign =
            widget.textToSignService ??
            BundledTextToSignService.unavailable(
              availabilityMessage:
                  'No verified ISL animation clips are currently bundled (excluded pending licensing verification). Unsupported words show explicit text fallback while the 3D avatar remains ready for the technical test pose.',
            );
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
        _textToSignController = TextToSignController(
          textToSignService: textToSign,
          signAvatarService: avatar,
          config: _activeConfig,
        );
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
    final textCtrl = _textToSignController;
    if (!mounted ||
        _avatarAutoInitAttempted ||
        avatar == null ||
        textCtrl == null ||
        avatar.isRendererReady ||
        avatar.playbackState.value.status != SignAvatarPlaybackStatus.idle) {
      return;
    }
    _avatarAutoInitAttempted = true;
    unawaited(textCtrl.initialize());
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
    _captionsController?.updateConfig(next);
    _textToSignController?.updateConfig(next);
    _signToSpeechController?.updateConfig(next);
  }

  @override
  void dispose() {
    widget.configListenable?.removeListener(_onConfigChanged);
    _boundPreferencesState?.removeListener(_onPreferencesChanged);
    _captionsController?.dispose();
    _textToSignController?.dispose();
    _signToSpeechController?.dispose();
    if (_ownedStt != null) {
      disposeSpeechToTextService(_ownedStt!);
    }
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
                workspaceMode: widget.workspaceMode,
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (_isLiveCaptionsOnly ||
                        (_textToSignController == null &&
                            _captionsController != null)) {
                      final isCompact = constraints.maxWidth < 600;
                      return SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                          horizontal: isCompact ? 14 : palette.pagePadding,
                          vertical: isCompact ? 12 : palette.pagePadding,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1180),
                            child: LiveCaptionsPanel(
                              controller: _captionsController!,
                              embedded: true,
                              stackConversationLayout: true,
                            ),
                          ),
                        ),
                      );
                    }

                    final textToSignPanel = TextToSignPanel(
                      controller: _textToSignController!,
                      embedded: true,
                      twoColumnStudio: _isTextToSignOnly,
                    );

                    if (_isTextToSignOnly || _captionsController == null) {
                      final isCompact = constraints.maxWidth < 600;
                      return SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                          horizontal: isCompact ? 14 : palette.pagePadding,
                          vertical: isCompact ? 12 : palette.pagePadding,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1380),
                            child: textToSignPanel,
                          ),
                        ),
                      );
                    }

                    final isTwoColumn = constraints.maxWidth >= 980;
                    final captionsPanel = LiveCaptionsPanel(
                      controller: _captionsController!,
                      embedded: true,
                    );

                    return SingleChildScrollView(
                      padding: EdgeInsets.all(palette.pagePadding),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1420),
                          child: isTwoColumn
                              ? Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(flex: 5, child: captionsPanel),
                                    SizedBox(width: palette.sectionSpacing),
                                    Expanded(flex: 6, child: textToSignPanel),
                                  ],
                                )
                              : Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    captionsPanel,
                                    SizedBox(height: palette.sectionSpacing),
                                    textToSignPanel,
                                  ],
                                ),
                        ),
                      ),
                    );
                  },
                ),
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
    required this.workspaceMode,
  });

  final SignEditorialPalette palette;
  final double textScale;
  final SignWorkspaceMode workspaceMode;

  @override
  Widget build(BuildContext context) {
    final (
      String eyebrow,
      String title,
      String? subtitle,
    ) = switch (workspaceMode) {
      SignWorkspaceMode.liveCaptionsOnly => (
        'SAMANVAYA · CONVERSATION SUPPORT',
        'Live Captions',
        'Understand conversations and respond with confidence.',
      ),
      SignWorkspaceMode.textToSignOnly => (
        'SAMANVAYA · 3D SIGN STUDIO',
        'Text-to-Sign',
        'Explore sign communication through an interactive 3D avatar.',
      ),
      SignWorkspaceMode.full => (
        'SAMANVAYA · HEARING ASSISTANCE',
        'Deaf & Sign Communication',
        null,
      ),
    };

    final isCompact = MediaQuery.sizeOf(context).width < 600;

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
          constraints: BoxConstraints(
            maxWidth: workspaceMode == SignWorkspaceMode.liveCaptionsOnly
                ? 1180
                : 1380,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isCompact ? 16 : palette.pagePadding,
              vertical: isCompact ? 10 : (palette.simplifiedLayout ? 14 : 18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!isCompact) ...[
                  Text(
                    eyebrow,
                    style: SignEditorialTheme.eyebrowStyle(palette, textScale),
                  ),
                  const SizedBox(height: 4),
                ],
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: SignEditorialTheme.displayHeadingStyle(
                      palette,
                      textScale,
                      size: isCompact ? 24 : 28,
                    ),
                  ),
                ),
                if (subtitle != null) ...[
                  SizedBox(height: isCompact ? 2 : 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: (isCompact ? 13.5 : 14.5) * textScale,
                      height: 1.35,
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
