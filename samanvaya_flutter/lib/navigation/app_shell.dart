import 'dart:async';

// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../app/routes/app_routes.dart';
import '../app/theme/accessibility_theme_extension.dart';
import '../app/theme/app_theme.dart';
import '../core/config/app_dependencies.dart';
import '../core/services/app_shell_contract.dart';
import '../core/services/preferences_service.dart';
import '../core/services/speech_coordinator.dart';
import '../features/accessibility/models/sensory_profile.dart';
import '../features/accessibility/screens/accessibility_home_screen.dart';
import '../features/environmental/screens/environmental_screen.dart';
import 'placeholder_feature_screen.dart';

/// Root navigation shell owned by Member 4.
///
/// Matches Member 1's `AppShellBuilder` contract:
/// `(dependencies) => SamanvayaHomeShell(dependencies: dependencies)`.
class SamanvayaHomeShell extends StatefulWidget {
  const SamanvayaHomeShell({
    super.key,
    required this.dependencies,
    this.blindAssistanceBuilder,
    this.signCommunicationBuilder,
    this.signInBuilder,
    this.quickPhrasesBuilder,
    this.initialTabIndex = 3,
  });

  /// Shared dependency container constructed by Member 1 in `main.dart`.
  final AppDependencies dependencies;

  /// Optional builder for Member 2's `BlindAssistanceScreen`.
  final WidgetBuilder? blindAssistanceBuilder;

  /// Optional builder for Member 3's `SignCommunicationScreen`.
  final WidgetBuilder? signCommunicationBuilder;

  /// Optional builder for Member 1's `SignInScreen`.
  final WidgetBuilder? signInBuilder;

  /// Optional override builder for `QuickPhrasesBoardScreen`.
  final WidgetBuilder? quickPhrasesBuilder;

  /// Initial primary destination (`0` Blind, `1` Sign, `2` Environment, `3` Accessibility).
  final int initialTabIndex;

  @override
  State<SamanvayaHomeShell> createState() => _SamanvayaHomeShellState();
}

class _SamanvayaHomeShellState extends State<SamanvayaHomeShell> {
  late final ValueNotifier<int> _activeTabIndex;
  late final _SpeechCoordinatorNavigatorObserver _navigatorObserver;

  static SpeechOwner? _speechOwnerForTab(int index) {
    return switch (index) {
      0 => SpeechOwner.blindAssistance,
      1 => SpeechOwner.signCommunication,
      2 => SpeechOwner.environmental,
      _ => null,
    };
  }

  @override
  void initState() {
    super.initState();
    _activeTabIndex = ValueNotifier<int>(widget.initialTabIndex.clamp(0, 3));
    _navigatorObserver = _SpeechCoordinatorNavigatorObserver(
      coordinator: widget.dependencies.speechCoordinator,
      homeOwnerResolver: () => _speechOwnerForTab(_activeTabIndex.value),
    );
    _notifyActiveModule(_speechOwnerForTab(_activeTabIndex.value));
  }

  @override
  void dispose() {
    _activeTabIndex.dispose();
    super.dispose();
  }

  void _onTabSelected(int index) {
    if (_activeTabIndex.value == index) {
      return;
    }
    _activeTabIndex.value = index;
    _notifyActiveModule(_speechOwnerForTab(index));
  }

  void _notifyActiveModule(SpeechOwner? owner) {
    final coordinator = widget.dependencies.speechCoordinator;
    if (coordinator != null) {
      unawaited(coordinator.onActiveModuleChanged(owner));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppDependenciesScope(
      dependencies: widget.dependencies,
      child: ValueListenableBuilder<PreferencesState>(
        valueListenable: widget.dependencies.preferencesService.state,
        builder: (context, prefState, _) {
          final current = prefState.current;

          final homeBody = ValueListenableBuilder<int>(
            valueListenable: _activeTabIndex,
            builder: (context, selectedIndex, _) => _HomeScaffold(
              dependencies: widget.dependencies,
              selectedIndex: selectedIndex,
              onTabSelected: _onTabSelected,
              blindAssistanceBuilder: widget.blindAssistanceBuilder,
              signCommunicationBuilder: widget.signCommunicationBuilder,
            ),
          );

          return MaterialApp(
            title: 'Samanvaya',
            debugShowCheckedModeBanner: false,
            navigatorObservers: <NavigatorObserver>[_navigatorObserver],
            theme: AppTheme.build(
              brightness: Brightness.light,
              highContrast: current.highContrast,
              sensoryFriendlyMode: current.sensoryFriendlyMode,
              simplifiedLayout: current.simplifiedLayout,
              reduceMotion: current.reduceMotion,
              textScale: current.textScale,
            ),
            darkTheme: AppTheme.build(
              brightness: Brightness.dark,
              highContrast: current.highContrast,
              sensoryFriendlyMode: current.sensoryFriendlyMode,
              simplifiedLayout: current.simplifiedLayout,
              reduceMotion: current.reduceMotion,
              textScale: current.textScale,
            ),
            themeMode: ThemeMode.system,
            builder: (context, child) {
              return AppTheme.applyAccessibilityMediaQuery(
                context: context,
                textScale: current.textScale,
                reduceMotion: current.reduceMotion,
                child: child ?? const SizedBox.shrink(),
              );
            },
            onGenerateRoute: (settings) => AppRoutes.onGenerateRoute(
              settings,
              dependencies: widget.dependencies,
              homeShell: homeBody,
              blindAssistanceBuilder: widget.blindAssistanceBuilder,
              signCommunicationBuilder: widget.signCommunicationBuilder,
              signInBuilder: widget.signInBuilder,
              quickPhrasesBuilder: widget.quickPhrasesBuilder,
            ),
          );
        },
      ),
    );
  }
}

/// Notifies [SpeechCoordinator.onActiveModuleChanged] on route transitions so
/// speech from a departed module stops automatically.
class _SpeechCoordinatorNavigatorObserver extends NavigatorObserver {
  _SpeechCoordinatorNavigatorObserver({
    required this.coordinator,
    required this.homeOwnerResolver,
  });

  final SpeechCoordinator? coordinator;
  final SpeechOwner? Function() homeOwnerResolver;

  void _syncForRoute(Route<dynamic>? route) {
    final active = coordinator;
    if (active == null || route == null) {
      return;
    }
    final name = route.settings.name;
    final owner = (name == null || name == AppRoutes.home)
        ? homeOwnerResolver()
        : AppRoutes.speechOwnerForRoute(name);
    unawaited(active.onActiveModuleChanged(owner));
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _syncForRoute(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _syncForRoute(previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    _syncForRoute(newRoute);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didRemove(route, previousRoute);
    _syncForRoute(previousRoute);
  }
}

class _HomeScaffold extends StatelessWidget {
  const _HomeScaffold({
    required this.dependencies,
    required this.selectedIndex,
    required this.onTabSelected,
    this.blindAssistanceBuilder,
    this.signCommunicationBuilder,
  });

  final AppDependencies dependencies;
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final WidgetBuilder? blindAssistanceBuilder;
  final WidgetBuilder? signCommunicationBuilder;

  static const List<NavigationDestination> _destinations =
      <NavigationDestination>[
        NavigationDestination(
          icon: Icon(Icons.visibility_outlined),
          selectedIcon: Icon(Icons.visibility),
          label: 'Blind',
          tooltip: 'Blind & Visual Assistance',
        ),
        NavigationDestination(
          icon: Icon(Icons.sign_language_outlined),
          selectedIcon: Icon(Icons.sign_language),
          label: 'Sign',
          tooltip: 'Deaf & Sign Communication',
        ),
        NavigationDestination(
          icon: Icon(Icons.cloud_outlined),
          selectedIcon: Icon(Icons.cloud),
          label: 'Environment',
          tooltip: 'Environmental & Weather',
        ),
        NavigationDestination(
          icon: Icon(Icons.accessibility_new_outlined),
          selectedIcon: Icon(Icons.accessibility_new),
          label: 'Accessibility',
          tooltip: 'Accessibility Hub',
        ),
      ];

  Widget _buildDestination(BuildContext context, int index) {
    final prefs = dependencies.preferencesService;
    final current = prefs.state.value.current;

    return switch (index) {
      0 =>
        blindAssistanceBuilder?.call(context) ??
            const PlaceholderFeatureScreen(
              title: 'Blind & Visual Assistance',
              ownerLabel: 'Member 2',
              routePath: AppRoutes.blindAssistance,
              summary:
                  'Camera, object and person detection, obstacle awareness, and OCR placeholder.',
              icon: Icons.visibility_outlined,
            ),
      1 =>
        signCommunicationBuilder?.call(context) ??
            const PlaceholderFeatureScreen(
              title: 'Deaf & Sign Communication',
              ownerLabel: 'Member 3',
              routePath: AppRoutes.signCommunication,
              summary:
                  'Live speech-to-text captions, 3D sign-language avatar, and gesture recognition placeholder.',
              icon: Icons.sign_language_outlined,
            ),
      2 => const EnvironmentalScreen(),
      _ => _AccessibilityTab(
        current: current,
        onSensoryChanged: (profile) {
          final latest = prefs.state.value.current;
          prefs.update(
            latest.copyWith(
              sensoryFriendlyMode: profile.sensoryFriendlyMode,
              simplifiedLayout: profile.simplifiedLayout,
              reduceMotion: profile.reduceMotion,
              highContrast: profile.highContrast,
              textScale: profile.textScale,
            ),
          );
        },
        onAlertChannelsChanged:
            ({
              required audioEnabled,
              required hapticEnabled,
              required visualEnabled,
            }) {
              final latest = prefs.state.value.current;
              prefs.update(
                latest.copyWith(
                  audioAlertsEnabled: audioEnabled,
                  hapticAlertsEnabled: hapticEnabled,
                  visualAlertsEnabled: visualEnabled,
                ),
              );
            },
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final a11y = AccessibilityThemeExtension.of(context);
    final colors = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 720;
        final isExtended =
            constraints.maxWidth >= 1000 && !a11y.simplifiedLayout;
        final activeBody = _buildDestination(context, selectedIndex);

        if (isWide) {
          return Scaffold(
            body: Row(
              children: <Widget>[
                NavigationRail(
                  extended: isExtended,
                  selectedIndex: selectedIndex,
                  onDestinationSelected: onTabSelected,
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: IconButton(
                      key: const Key('shell_profile_button'),
                      tooltip: 'Profile & Preferences',
                      onPressed: () => Navigator.of(context).pushNamed(
                        AppRoutes.accessibilityPreferences,
                      ),
                      icon: const Icon(Icons.person_outline),
                    ),
                  ),
                  destinations: _destinations
                      .map(
                        (d) => NavigationRailDestination(
                          icon: d.icon,
                          selectedIcon: d.selectedIcon,
                          label: Text(d.label),
                        ),
                      )
                      .toList(growable: false),
                ),
                VerticalDivider(width: 1, color: colors.outlineVariant),
                Expanded(child: activeBody),
              ],
            ),
          );
        }

        return Scaffold(
          body: Column(
            children: <Widget>[
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: <Widget>[
                      TextButton.icon(
                        key: const Key('shell_profile_button'),
                        onPressed: () => Navigator.of(context).pushNamed(
                          AppRoutes.accessibilityPreferences,
                        ),
                        icon: const Icon(Icons.person_outline),
                        label: const Text('Profile'),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(child: activeBody),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: selectedIndex,
            onDestinationSelected: onTabSelected,
            destinations: _destinations,
          ),
        );
      },
    );
  }
}

class _AccessibilityTab extends StatelessWidget {
  const _AccessibilityTab({
    required this.current,
    required this.onSensoryChanged,
    required this.onAlertChannelsChanged,
  });

  final UserPreferencesDraft current;
  final ValueChanged<SensoryProfile> onSensoryChanged;
  final void Function({
    required bool audioEnabled,
    required bool hapticEnabled,
    required bool visualEnabled,
  })
  onAlertChannelsChanged;

  @override
  Widget build(BuildContext context) {
    final a11y = AccessibilityThemeExtension.of(context);

    return Column(
      children: <Widget>[
        Padding(
          padding: EdgeInsets.fromLTRB(
            a11y.pagePadding,
            8,
            a11y.pagePadding,
            0,
          ),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              OutlinedButton.icon(
                key: const Key('shell_open_profile_button'),
                onPressed: () => Navigator.of(context).pushNamed(
                  AppRoutes.accessibilityPreferences,
                ),
                icon: const Icon(Icons.tune),
                label: const Text('Profile & preferences'),
              ),
              OutlinedButton.icon(
                key: const Key('shell_open_quick_phrases_button'),
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.quickPhrases),
                icon: const Icon(Icons.chat_bubble_outline),
                label: const Text('Quick phrases'),
              ),
              OutlinedButton.icon(
                key: const Key('shell_open_sign_in_button'),
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.signIn),
                icon: const Icon(Icons.login),
                label: const Text('Sign in'),
              ),
            ],
          ),
        ),
        Expanded(
          child: AccessibilityHomeScreen(
            key: ValueKey<String>(
              '${current.sensoryFriendlyMode}-${current.simplifiedLayout}-'
              '${current.reduceMotion}-${current.highContrast}-${current.textScale}-'
              '${current.audioAlertsEnabled}-${current.hapticAlertsEnabled}-${current.visualAlertsEnabled}',
            ),
            initialSensoryProfile: SensoryProfile(
              sensoryFriendlyMode: current.sensoryFriendlyMode,
              simplifiedLayout: current.simplifiedLayout,
              reduceMotion: current.reduceMotion,
              highContrast: current.highContrast,
              textScale: current.textScale,
            ),
            onSensoryProfileChanged: onSensoryChanged,
            initialAudioAlertsEnabled: current.audioAlertsEnabled,
            initialHapticAlertsEnabled: current.hapticAlertsEnabled,
            initialVisualAlertsEnabled: current.visualAlertsEnabled,
            onAlertChannelsChanged: onAlertChannelsChanged,
            onOpenProfile: () => Navigator.of(
              context,
            ).pushNamed(AppRoutes.accessibilityPreferences),
            onOpenQuickPhrases: () =>
                Navigator.of(context).pushNamed(AppRoutes.quickPhrases),
            onOpenVisualSchedule: () =>
                Navigator.of(context).pushNamed(AppRoutes.visualSchedules),
            onOpenEnvironmental: () =>
                Navigator.of(context).pushNamed(AppRoutes.environmental),
          ),
        ),
      ],
    );
  }
}
