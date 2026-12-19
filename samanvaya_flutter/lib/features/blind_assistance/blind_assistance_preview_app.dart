// Standalone feature-local preview entry point for Chrome / demo verification.
// Wraps `BlindAssistanceScreen` in `AppDependenciesScope` using Member 1's
// `FlutterTtsSpeechCoordinator` (single shared coordinator — zero direct
// `FlutterTts` instance inside `blind_assistance/`) and real Chrome webcam
// (`camera_web`), while keeping OCR & object detection on labeled simulated
// mocks (native-only ML Kit / TFLite run on Android/iOS).
//
// Run without modifying `lib/main.dart`:
//   flutter run -d chrome -t lib/features/blind_assistance/blind_assistance_preview_app.dart
//
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:samanvaya/core/config/app_dependencies.dart';
import 'package:samanvaya/core/services/app_shell_contract.dart';
import 'package:samanvaya/core/services/flutter_tts_speech_coordinator.dart';
import 'package:samanvaya/core/services/mock_speech_coordinator.dart';

import 'providers/blind_assistance_controller.dart';
import 'screens/blind_assistance_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BlindAssistancePreviewApp());
}

class BlindAssistancePreviewApp extends StatefulWidget {
  const BlindAssistancePreviewApp({super.key});

  @override
  State<BlindAssistancePreviewApp> createState() =>
      _BlindAssistancePreviewAppState();
}

class _BlindAssistancePreviewAppState extends State<BlindAssistancePreviewApp> {
  late final AppDependencies _dependencies;
  late final FlutterTtsSpeechCoordinator _liveSpeechCoordinator;
  late final MockSpeechCoordinator _mockSpeechCoordinator;
  late BlindAssistanceController _controller;
  bool _useLiveCameraAndAudio = true;

  @override
  void initState() {
    super.initState();
    _liveSpeechCoordinator = FlutterTtsSpeechCoordinator();
    _mockSpeechCoordinator = MockSpeechCoordinator();
    _dependencies = AppDependencies.mock(
      speechCoordinator: _liveSpeechCoordinator,
    );
    _dependencies.preferencesService.load();
    _controller = _buildController();
  }

  BlindAssistanceController _buildController() {
    return _useLiveCameraAndAudio
        ? BlindAssistanceController.webHybrid(
            preferencesService: _dependencies.preferencesService,
            speechCoordinator: _liveSpeechCoordinator,
          )
        : BlindAssistanceController.mock(
            preferencesService: _dependencies.preferencesService,
            speechCoordinator: _mockSpeechCoordinator,
          );
  }

  void _toggleSourceMode(bool useLive) {
    if (_useLiveCameraAndAudio == useLive) return;
    final previous = _controller;
    setState(() {
      _useLiveCameraAndAudio = useLive;
      _controller = _buildController();
    });
    previous.dispose();
  }

  @override
  void dispose() {
    _controller.dispose();
    _mockSpeechCoordinator.dispose();
    // `_dependencies.dispose()` disposes `_liveSpeechCoordinator`.
    _dependencies.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppDependenciesScope(
      dependencies: _dependencies,
      child: ValueListenableBuilder(
        valueListenable: _dependencies.preferencesService.state,
        builder: (context, prefsState, _) {
          final prefs = prefsState.current;
          return MaterialApp(
            title: 'Samanvaya — Blind & Visual Assistance Preview',
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              useMaterial3: true,
              colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xFF005A8D),
                brightness: prefs.highContrast
                    ? Brightness.dark
                    : Brightness.light,
              ),
            ),
            builder: (context, child) {
              return MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(prefs.textScale)),
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: Stack(
              children: [
                BlindAssistanceScreen(
                  key: ValueKey(_useLiveCameraAndAudio),
                  controller: _controller,
                  preferencesService: _dependencies.preferencesService,
                ),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: SafeArea(
                    child: FloatingActionButton.small(
                      heroTag: 'preview_prefs',
                      tooltip:
                          'Toggle camera source & demo accessibility settings',
                      onPressed: () => _openQuickPrefs(context),
                      child: const Icon(Icons.accessibility_new_rounded),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openQuickPrefs(BuildContext context) {
    final prefsService = _dependencies.preferencesService;
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return ValueListenableBuilder(
          valueListenable: prefsService.state,
          builder: (context, prefsState, _) {
            final p = prefsState.current;
            return SafeArea(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    'Preview Controls',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('Live Chrome Webcam & TTS'),
                    subtitle: const Text(
                      'Off = full demo mock fallback (no webcam needed)',
                    ),
                    value: _useLiveCameraAndAudio,
                    onChanged: (v) {
                      Navigator.of(sheetContext).pop();
                      _toggleSourceMode(v);
                    },
                  ),
                  const Divider(),
                  SwitchListTile(
                    title: const Text('Audio Alerts (TTS)'),
                    value: p.audioAlertsEnabled,
                    onChanged: (v) =>
                        prefsService.update(p.copyWith(audioAlertsEnabled: v)),
                  ),
                  SwitchListTile(
                    title: const Text('Haptic Alerts'),
                    value: p.hapticAlertsEnabled,
                    onChanged: (v) =>
                        prefsService.update(p.copyWith(hapticAlertsEnabled: v)),
                  ),
                  SwitchListTile(
                    title: const Text('Visual Alerts'),
                    value: p.visualAlertsEnabled,
                    onChanged: (v) =>
                        prefsService.update(p.copyWith(visualAlertsEnabled: v)),
                  ),
                  SwitchListTile(
                    title: const Text('Sensory-Friendly Mode'),
                    value: p.sensoryFriendlyMode,
                    onChanged: (v) => prefsService.update(
                      p.copyWith(sensoryFriendlyMode: v),
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('High Contrast Preview'),
                    value: p.highContrast,
                    onChanged: (v) =>
                        prefsService.update(p.copyWith(highContrast: v)),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
