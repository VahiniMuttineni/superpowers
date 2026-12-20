// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:samanvaya/core/services/app_shell_contract.dart';
import 'package:samanvaya/core/services/preferences_service.dart';
import 'package:samanvaya/core/services/speech_coordinator.dart';

import '../blind_assistance_design_tokens.dart';
import '../models/blind_assistance_models.dart';
import '../providers/blind_assistance_controller.dart';
import '../widgets/camera_preview_panel.dart';
import '../widgets/detection_results_card.dart';
import '../widgets/ocr_result_card.dart';
import '../widgets/status_banner.dart';

/// Entry screen for **Member 2 — Blind & Visual Assistance**
/// (Route contract: `/blind-assistance`).
///
/// Styled with the Samanvaya warm-ivory / dark-espresso editorial design system,
/// responsive across mobile, tablet, and desktop (`>= 780px` two-column brief).
/// Preserves all business logic, `SpeechCoordinator` integration,
/// `PreferencesService` wiring, camera lifecycle handling, and accessibility.
class BlindAssistanceScreen extends StatefulWidget {
  const BlindAssistanceScreen({
    super.key,
    this.controller,
    this.preferencesService,
    this.speechCoordinator,
    this.showPreviewStateMenu = true,
  });

  final BlindAssistanceController? controller;
  final PreferencesService? preferencesService;
  final SpeechCoordinator? speechCoordinator;
  final bool showPreviewStateMenu;

  @override
  State<BlindAssistanceScreen> createState() => _BlindAssistanceScreenState();
}

class _BlindAssistanceScreenState extends State<BlindAssistanceScreen>
    with WidgetsBindingObserver {
  late final BlindAssistanceController _controller;
  late final bool _ownsController;
  bool _controllerReady = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controllerReady) return;
    _controllerReady = true;

    if (widget.controller != null) {
      _controller = widget.controller!;
      _ownsController = false;
    } else {
      final scope = context
          .dependOnInheritedWidgetOfExactType<AppDependenciesScope>();
      final sharedPrefs =
          widget.preferencesService ?? scope?.dependencies.preferencesService;
      final sharedSpeech =
          widget.speechCoordinator ?? scope?.dependencies.speechCoordinator;
      _controller = BlindAssistanceController.mock(
        preferencesService: sharedPrefs,
        speechCoordinator: sharedSpeech,
      );
      _ownsController = true;
    }
    _controller.initialize();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_controllerReady) {
      _controller.handleAppLifecycleState(state);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_controllerReady && _ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = SamanvayaDesignTokens.of(context);

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final state = _controller.state;
        final isDetectMode =
            state.mode == BlindAssistanceMode.detectSurroundings;
        final canScan = state.loadState == FeatureLoadState.success;

        return Scaffold(
          backgroundColor: t.background,
          appBar: AppBar(
            backgroundColor: t.background,
            foregroundColor: t.primaryText,
            elevation: 0,
            scrolledUnderElevation: 0,
            surfaceTintColor: Colors.transparent,
            titleSpacing: 20,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Divider(height: 1, color: t.border),
            ),
            title: Text(
              'Blind & Visual Assistance',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: t.primaryText,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
              ),
            ),
            actions: [
              if (widget.showPreviewStateMenu)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: PopupMenuButton<FeatureLoadState>(
                    tooltip: 'Preview UI state',
                    color: t.card,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: t.border),
                    ),
                    icon: Icon(Icons.tune_outlined, color: t.primaryText),
                    onSelected: _controller.previewLoadState,
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: FeatureLoadState.success,
                        child: Text('Preview: Ready / Demo'),
                      ),
                      PopupMenuItem(
                        value: FeatureLoadState.loading,
                        child: Text('Preview: Loading'),
                      ),
                      PopupMenuItem(
                        value: FeatureLoadState.error,
                        child: Text('Preview: Error / Denied'),
                      ),
                      PopupMenuItem(
                        value: FeatureLoadState.unavailable,
                        child: Text('Preview: Unavailable'),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 820;

                final headerSection = _EditorialHeader(
                  state: state,
                  onModeChanged: _controller.setMode,
                );

                final viewportColumn = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CameraPreviewPanel(
                      state: state,
                      onRetry: _controller.retry,
                      previewWidget: _controller.cameraPreviewWidget,
                    ),
                    const SizedBox(height: 16),
                    _PrimaryControlsBar(
                      isBusy: state.isBusy,
                      isScanning: state.isScanning,
                      isDetectMode: isDetectMode,
                      enabled: canScan,
                      showCameraPowerToggle: !state.isCameraSimulated,
                      isCameraLive: _controller.isCameraLive,
                      onToggleScan: _controller.toggleContinuousScan,
                      onScanOnce: _controller.scanOnce,
                      onCaptureOcr: _controller.captureAndReadText,
                      onRepeatAlert: _controller.repeatLastAlert,
                      onToggleCameraPower: _controller.isCameraLive
                          ? _controller.pauseCamera
                          : _controller.resumeCamera,
                    ),
                  ],
                );

                final resultsColumn = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _DarkBriefCard(state: state),
                    const SizedBox(height: 16),
                    if (isDetectMode)
                      DetectionResultsCard(result: state.latestDetection)
                    else
                      OcrResultCard(
                        result: state.latestOcr,
                        onReadAloud: _controller.readOcrResultAloud,
                        onStopSpeech: _controller.stopSpeech,
                      ),
                  ],
                );

                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: isWide ? 28 : 16,
                    vertical: isWide ? 20 : 12,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1180),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          headerSection,
                          const SizedBox(height: 16),
                          StatusBanner(
                            state: state,
                            onRetry: _controller.retry,
                          ),
                          const SizedBox(height: 20),
                          if (isWide)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 6, child: viewportColumn),
                                const SizedBox(width: 24),
                                Expanded(flex: 5, child: resultsColumn),
                              ],
                            )
                          else ...[
                            viewportColumn,
                            const SizedBox(height: 18),
                            resultsColumn,
                          ],
                          const SizedBox(height: 28),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _EditorialHeader extends StatelessWidget {
  const _EditorialHeader({
    required this.state,
    required this.onModeChanged,
  });

  final BlindAssistanceState state;
  final ValueChanged<BlindAssistanceMode> onModeChanged;

  @override
  Widget build(BuildContext context) {
    final t = SamanvayaDesignTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const EditorialEyebrow('Samanvaya · Visual Assistance'),
            _ModeStatusDot(state: state),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Offline-first camera awareness, directional hints, and instant text '
          'reading with coordinated speech and haptics.',
          style: textTheme.bodyMedium?.copyWith(
            color: t.secondaryText,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 16),
        Semantics(
          label: 'Assistance mode selector',
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: t.secondaryBackground,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: t.border),
            ),
            child: Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                _ModePillButton(
                  icon: Icons.radar_rounded,
                  label: 'Detect',
                  selected:
                      state.mode == BlindAssistanceMode.detectSurroundings,
                  onTap: () =>
                      onModeChanged(BlindAssistanceMode.detectSurroundings),
                ),
                _ModePillButton(
                  icon: Icons.document_scanner_outlined,
                  label: 'Read Text',
                  selected: state.mode == BlindAssistanceMode.readText,
                  onTap: () => onModeChanged(BlindAssistanceMode.readText),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ModePillButton extends StatelessWidget {
  const _ModePillButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = SamanvayaDesignTokens.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? t.primaryButton : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: selected ? t.primaryButtonText : t.secondaryText,
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: selected ? t.primaryButtonText : t.primaryText,
                    fontWeight: FontWeight.w600,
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

class _ModeStatusDot extends StatelessWidget {
  const _ModeStatusDot({required this.state});

  final BlindAssistanceState state;

  @override
  Widget build(BuildContext context) {
    final t = SamanvayaDesignTokens.of(context);
    final label = state.isHybridMode
        ? 'HYBRID ACTIVE'
        : (state.isDemoMode ? 'DEMO ACTIVE' : 'LIVE ACTIVE');
    final dot = state.isDemoMode ? t.accent : t.success;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: t.eyebrowText,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
      ],
    );
  }
}

/// Dark espresso editorial summary card inspired by the reference design's
/// brief/readiness card — keeps alert channel status & mode crystal clear.
class _DarkBriefCard extends StatelessWidget {
  const _DarkBriefCard({required this.state});

  final BlindAssistanceState state;

  @override
  Widget build(BuildContext context) {
    final t = SamanvayaDesignTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final isDetect = state.mode == BlindAssistanceMode.detectSurroundings;
    final itemCount = state.latestDetection?.items.length ?? 0;
    final ocrLines = state.latestOcr?.blocks.length ?? 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: t.border,
          width: t.isDark ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EditorialEyebrow('Session brief', color: t.eyebrowText),
          const SizedBox(height: 6),
          Text(
            isDetect ? 'Surroundings Monitor' : 'Text Reader (OCR)',
            style: textTheme.headlineSmall?.copyWith(
              color: t.primaryText,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isDetect
                ? '$itemCount item(s) in latest scan · heuristic only'
                : '$ocrLines line(s) recognized · ephemeral memory',
            style: textTheme.bodySmall?.copyWith(color: t.secondaryText),
          ),
          const SizedBox(height: 16),
          Divider(height: 1, color: t.border),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _HeroChannelChip(
                icon: state.audioAlertsEnabled
                    ? Icons.volume_up_outlined
                    : Icons.volume_off_outlined,
                label: state.audioAlertsEnabled ? 'Audio On' : 'Audio Off',
                active: state.audioAlertsEnabled,
              ),
              _HeroChannelChip(
                icon: Icons.vibration_outlined,
                label: state.hapticAlertsEnabled ? 'Haptics On' : 'Haptics Off',
                active: state.hapticAlertsEnabled,
              ),
              _HeroChannelChip(
                icon: Icons.visibility_outlined,
                label: state.visualAlertsEnabled ? 'Visual On' : 'Visual Off',
                active: state.visualAlertsEnabled,
              ),
              if (state.sensoryFriendlyMode)
                const _HeroChannelChip(
                  icon: Icons.spa_outlined,
                  label: 'Sensory-Friendly',
                  active: true,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroChannelChip extends StatelessWidget {
  const _HeroChannelChip({
    required this.icon,
    required this.label,
    required this.active,
  });

  final IconData icon;
  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final t = SamanvayaDesignTokens.of(context);
    return Semantics(
      label: label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFE4ECE5) : t.secondaryBackground,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? const Color(0xFFD4DED4) : t.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: active ? const Color(0xFF224234) : t.secondaryText,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: active ? const Color(0xFF224234) : t.secondaryText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrimaryControlsBar extends StatelessWidget {
  const _PrimaryControlsBar({
    required this.isBusy,
    required this.isScanning,
    required this.isDetectMode,
    required this.enabled,
    required this.showCameraPowerToggle,
    required this.isCameraLive,
    required this.onToggleScan,
    required this.onScanOnce,
    required this.onCaptureOcr,
    required this.onRepeatAlert,
    required this.onToggleCameraPower,
  });

  final bool isBusy;
  final bool isScanning;
  final bool isDetectMode;
  final bool enabled;
  final bool showCameraPowerToggle;
  final bool isCameraLive;
  final VoidCallback onToggleScan;
  final VoidCallback onScanOnce;
  final VoidCallback onCaptureOcr;
  final VoidCallback onRepeatAlert;
  final VoidCallback onToggleCameraPower;

  @override
  Widget build(BuildContext context) {
    final t = SamanvayaDesignTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isDetectMode)
          FilledButton.icon(
            onPressed: enabled ? onToggleScan : null,
            icon: Icon(
              isScanning ? Icons.pause_rounded : Icons.play_arrow_rounded,
            ),
            label: Text(isScanning ? 'Pause Live Scan' : 'Start Live Scan'),
            style: FilledButton.styleFrom(
              backgroundColor: t.primaryButton,
              foregroundColor: t.primaryButtonText,
              shape: const StadiumBorder(),
              minimumSize: const Size(double.infinity, 54),
            ),
          )
        else
          FilledButton.icon(
            onPressed: enabled && !isBusy ? onCaptureOcr : null,
            icon: const Icon(Icons.document_scanner_outlined),
            label: Text(isBusy ? 'Scanning Text…' : 'Read Text (OCR)'),
            style: FilledButton.styleFrom(
              backgroundColor: t.primaryButton,
              foregroundColor: t.primaryButtonText,
              shape: const StadiumBorder(),
              minimumSize: const Size(double.infinity, 54),
            ),
          ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            OutlinedButton.icon(
              onPressed: enabled && !isBusy ? onScanOnce : null,
              icon: const Icon(Icons.camera_alt_outlined, size: 18),
              label: Text(isDetectMode ? 'Scan Once' : 'Capture Again'),
              style: OutlinedButton.styleFrom(
                foregroundColor: t.primaryText,
                backgroundColor: t.card,
                side: BorderSide(color: t.border),
                shape: const StadiumBorder(),
                minimumSize: const Size(156, 48),
              ),
            ),
            OutlinedButton.icon(
              onPressed: onRepeatAlert,
              icon: const Icon(Icons.replay_rounded, size: 18),
              label: const Text('Repeat Alert'),
              style: OutlinedButton.styleFrom(
                foregroundColor: t.primaryText,
                backgroundColor: t.card,
                side: BorderSide(color: t.border),
                shape: const StadiumBorder(),
                minimumSize: const Size(156, 48),
              ),
            ),
            if (showCameraPowerToggle)
              OutlinedButton.icon(
                key: const Key('blind_camera_power_button'),
                onPressed: isBusy ? null : onToggleCameraPower,
                icon: Icon(
                  isCameraLive
                      ? Icons.videocam_off_outlined
                      : Icons.videocam_outlined,
                  size: 18,
                ),
                label: Text(
                  isCameraLive ? 'Turn Off Camera' : 'Turn On Camera',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: t.primaryText,
                  backgroundColor: isCameraLive
                      ? t.card
                      : t.secondaryBackground,
                  side: BorderSide(color: t.border),
                  shape: const StadiumBorder(),
                  minimumSize: const Size(168, 48),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
