// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:samanvaya/core/services/app_shell_contract.dart';
import 'package:samanvaya/core/services/preferences_service.dart';
import 'package:samanvaya/core/services/speech_coordinator.dart';

import '../models/blind_assistance_models.dart';
import '../providers/blind_assistance_controller.dart';
import '../widgets/camera_preview_panel.dart';
import '../widgets/detection_results_card.dart';
import '../widgets/ocr_result_card.dart';
import '../widgets/status_banner.dart';

/// Entry screen for **Member 2 — Blind & Visual Assistance**
/// (Route contract: `/blind-assistance`).
///
/// When hosted inside Member 1's [AppDependenciesScope], automatically resolves
/// the shared [SpeechCoordinator] and [PreferencesService] (never instantiating
/// a duplicate `FlutterTts`). Also accepts an explicit [controller],
/// [preferencesService], or [speechCoordinator] for DI/tests.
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
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final state = _controller.state;
        final isDetectMode =
            state.mode == BlindAssistanceMode.detectSurroundings;
        final canScan = state.loadState == FeatureLoadState.success;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Blind & Visual Assistance'),
            actions: [
              if (widget.showPreviewStateMenu)
                PopupMenuButton<FeatureLoadState>(
                  tooltip: 'Preview UI state',
                  icon: const Icon(Icons.tune_outlined),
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
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                StatusBanner(state: state, onRetry: _controller.retry),
                const SizedBox(height: 14),
                Semantics(
                  label: 'Assistance mode selector',
                  child: SegmentedButton<BlindAssistanceMode>(
                    segments: const [
                      ButtonSegment(
                        value: BlindAssistanceMode.detectSurroundings,
                        icon: Icon(Icons.radar_rounded),
                        label: Text('Detect'),
                      ),
                      ButtonSegment(
                        value: BlindAssistanceMode.readText,
                        icon: Icon(Icons.document_scanner_outlined),
                        label: Text('Read Text'),
                      ),
                    ],
                    selected: {state.mode},
                    onSelectionChanged: (selection) {
                      if (selection.isNotEmpty) {
                        _controller.setMode(selection.first);
                      }
                    },
                  ),
                ),
                const SizedBox(height: 14),
                CameraPreviewPanel(
                  state: state,
                  onRetry: _controller.retry,
                  previewWidget: _controller.cameraPreviewWidget,
                ),
                const SizedBox(height: 14),
                _AlertChannelStatusRow(state: state),
                const SizedBox(height: 14),
                if (isDetectMode)
                  DetectionResultsCard(result: state.latestDetection)
                else
                  OcrResultCard(
                    result: state.latestOcr,
                    onReadAloud: _controller.readOcrResultAloud,
                    onStopSpeech: _controller.stopSpeech,
                  ),
                const SizedBox(height: 16),
                _PrimaryControlsBar(
                  isBusy: state.isBusy,
                  isScanning: state.isScanning,
                  isDetectMode: isDetectMode,
                  enabled: canScan,
                  onToggleScan: _controller.toggleContinuousScan,
                  onScanOnce: _controller.scanOnce,
                  onCaptureOcr: _controller.captureAndReadText,
                  onRepeatAlert: _controller.repeatLastAlert,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AlertChannelStatusRow extends StatelessWidget {
  const _AlertChannelStatusRow({required this.state});

  final BlindAssistanceState state;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _ChannelChip(
          icon: state.audioAlertsEnabled
              ? Icons.volume_up_outlined
              : Icons.volume_off_outlined,
          label: state.audioAlertsEnabled ? 'Audio On' : 'Audio Off',
          active: state.audioAlertsEnabled,
        ),
        _ChannelChip(
          icon: Icons.vibration_outlined,
          label: state.hapticAlertsEnabled ? 'Haptics On' : 'Haptics Off',
          active: state.hapticAlertsEnabled,
        ),
        _ChannelChip(
          icon: Icons.visibility_outlined,
          label: state.visualAlertsEnabled ? 'Visual On' : 'Visual Off',
          active: state.visualAlertsEnabled,
        ),
        if (state.sensoryFriendlyMode)
          const _ChannelChip(
            icon: Icons.spa_outlined,
            label: 'Sensory-Friendly',
            active: true,
          ),
      ],
    );
  }
}

class _ChannelChip extends StatelessWidget {
  const _ChannelChip({
    required this.icon,
    required this.label,
    required this.active,
  });

  final IconData icon;
  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? scheme.secondaryContainer
              : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: active
                  ? scheme.onSecondaryContainer
                  : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: active
                    ? scheme.onSecondaryContainer
                    : scheme.onSurfaceVariant,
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
    required this.onToggleScan,
    required this.onScanOnce,
    required this.onCaptureOcr,
    required this.onRepeatAlert,
  });

  final bool isBusy;
  final bool isScanning;
  final bool isDetectMode;
  final bool enabled;
  final VoidCallback onToggleScan;
  final VoidCallback onScanOnce;
  final VoidCallback onCaptureOcr;
  final VoidCallback onRepeatAlert;

  @override
  Widget build(BuildContext context) {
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
              minimumSize: const Size(double.infinity, 54),
            ),
          )
        else
          FilledButton.icon(
            onPressed: enabled && !isBusy ? onCaptureOcr : null,
            icon: const Icon(Icons.document_scanner_outlined),
            label: Text(isBusy ? 'Scanning Text…' : 'Read Text (OCR)'),
            style: FilledButton.styleFrom(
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
              icon: const Icon(Icons.camera_alt_outlined),
              label: Text(isDetectMode ? 'Scan Once' : 'Capture Again'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(156, 48),
              ),
            ),
            OutlinedButton.icon(
              onPressed: onRepeatAlert,
              icon: const Icon(Icons.replay_rounded),
              label: const Text('Repeat Alert'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(156, 48),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
