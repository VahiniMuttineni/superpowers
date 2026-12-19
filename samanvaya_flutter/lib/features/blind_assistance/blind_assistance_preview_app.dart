// Standalone feature-local preview entry point for Chrome / demo verification.
// Run without modifying `lib/main.dart`:
//   flutter run -d chrome -t lib/features/blind_assistance/blind_assistance_preview_app.dart
//
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:samanvaya/core/services/mock_preferences_service.dart';

import 'screens/blind_assistance_screen.dart';

void main() {
  runApp(const BlindAssistancePreviewApp());
}

class BlindAssistancePreviewApp extends StatefulWidget {
  const BlindAssistancePreviewApp({super.key});

  @override
  State<BlindAssistancePreviewApp> createState() =>
      _BlindAssistancePreviewAppState();
}

class _BlindAssistancePreviewAppState extends State<BlindAssistancePreviewApp> {
  final MockPreferencesService _preferences = MockPreferencesService();

  @override
  void initState() {
    super.initState();
    _preferences.load();
  }

  @override
  void dispose() {
    _preferences.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: _preferences.state,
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
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(prefs.textScale),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: Stack(
            children: [
              BlindAssistanceScreen(preferencesService: _preferences),
              Positioned(
                right: 12,
                bottom: 12,
                child: SafeArea(
                  child: FloatingActionButton.small(
                    heroTag: 'preview_prefs',
                    tooltip: 'Toggle demo high-contrast / sensory settings',
                    onPressed: () => _openQuickPrefs(context),
                    child: const Icon(Icons.accessibility_new_rounded),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _openQuickPrefs(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return ValueListenableBuilder(
          valueListenable: _preferences.state,
          builder: (context, prefsState, _) {
            final p = prefsState.current;
            return SafeArea(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    'Demo Preferences (MockPreferencesService)',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('Audio Alerts (TTS)'),
                    value: p.audioAlertsEnabled,
                    onChanged: (v) =>
                        _preferences.update(p.copyWith(audioAlertsEnabled: v)),
                  ),
                  SwitchListTile(
                    title: const Text('Haptic Alerts'),
                    value: p.hapticAlertsEnabled,
                    onChanged: (v) =>
                        _preferences.update(p.copyWith(hapticAlertsEnabled: v)),
                  ),
                  SwitchListTile(
                    title: const Text('Visual Alerts'),
                    value: p.visualAlertsEnabled,
                    onChanged: (v) =>
                        _preferences.update(p.copyWith(visualAlertsEnabled: v)),
                  ),
                  SwitchListTile(
                    title: const Text('Sensory-Friendly Mode'),
                    value: p.sensoryFriendlyMode,
                    onChanged: (v) => _preferences.update(
                      p.copyWith(sensoryFriendlyMode: v),
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('High Contrast Preview'),
                    value: p.highContrast,
                    onChanged: (v) =>
                        _preferences.update(p.copyWith(highContrast: v)),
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
