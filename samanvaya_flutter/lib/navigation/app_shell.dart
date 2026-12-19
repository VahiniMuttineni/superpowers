import 'dart:async';

// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../app/routes/app_routes.dart';
import '../app/theme/accessibility_theme_extension.dart';
import '../app/theme/app_theme.dart';
import '../core/config/app_dependencies.dart';
import '../core/models/assistance_profile.dart';
import '../core/services/app_shell_contract.dart';
import '../core/services/preferences_service.dart';
import '../core/services/quick_phrase_service.dart';
import '../core/services/speech_coordinator.dart';
import '../features/accessibility/models/sensory_profile.dart';
import '../features/accessibility/screens/accessibility_home_screen.dart';
import '../features/accessibility/widgets/quick_phrase_tile.dart';
import '../features/environmental/screens/environmental_screen.dart';
import '../shared/widgets/samanvaya_editorial.dart';
import '../shared/widgets/samanvaya_logo.dart';
import 'placeholder_feature_screen.dart';

/// Root navigation shell owned by Member 4.
///
/// Styled with Samanvaya's warm editorial ivory/espresso design system while
/// matching Member 1's `AppShellBuilder` contract:
/// `(dependencies) => SamanvayaHomeShell(dependencies: dependencies)`.
class SamanvayaHomeShell extends StatefulWidget {
  const SamanvayaHomeShell({
    super.key,
    required this.dependencies,
    this.blindAssistanceBuilder,
    this.signCommunicationBuilder,
    this.environmentalBuilder,
    this.signInBuilder,
    this.quickPhrasesBuilder,
    this.initialTabIndex = 3,
    this.activeProfile,
    this.onSwitchProfile,
    this.onboardingHome,
  });

  /// Shared dependency container constructed by Member 1 in `main.dart`.
  final AppDependencies dependencies;

  /// Optional builder for Member 2's `BlindAssistanceScreen`.
  final WidgetBuilder? blindAssistanceBuilder;

  /// Optional builder for Member 3's `SignCommunicationScreen`.
  final WidgetBuilder? signCommunicationBuilder;

  /// Optional builder for Member 4's `EnvironmentalScreen`.
  final WidgetBuilder? environmentalBuilder;

  /// Optional builder for Member 1's `SignInScreen`.
  final WidgetBuilder? signInBuilder;

  /// Optional override builder for `QuickPhrasesBoardScreen`.
  final WidgetBuilder? quickPhrasesBuilder;

  /// Initial primary destination (`0` Blind, `1` Sign, `2` Environment, `3` Accessibility).
  final int initialTabIndex;

  /// Optional locally selected accessibility profile personalizing tab order
  /// and dashboard guidance without duplicating modules.
  final AssistanceProfile? activeProfile;

  /// Optional callback invoked when the user taps **Switch profile**.
  final VoidCallback? onSwitchProfile;

  /// Optional onboarding root shown before the main shell (e.g. landing or
  /// profile selection screen) while preserving theme & navigator routing.
  final Widget? onboardingHome;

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
    final startTab =
        widget.activeProfile?.defaultCanonicalTabIndex ??
        widget.initialTabIndex;
    _activeTabIndex = ValueNotifier<int>(startTab.clamp(0, 3));
    _navigatorObserver = _SpeechCoordinatorNavigatorObserver(
      coordinator: widget.dependencies.speechCoordinator,
      homeOwnerResolver: () => _speechOwnerForTab(_activeTabIndex.value),
    );
    _notifyActiveModule(_speechOwnerForTab(_activeTabIndex.value));
  }

  @override
  void didUpdateWidget(covariant SamanvayaHomeShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeProfile != widget.activeProfile &&
        widget.activeProfile != null) {
      final nextCanonical = widget.activeProfile!.defaultCanonicalTabIndex;
      _activeTabIndex.value = nextCanonical;
      _notifyActiveModule(_speechOwnerForTab(nextCanonical));
    }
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

          final homeBody =
              widget.onboardingHome ??
              ValueListenableBuilder<int>(
                valueListenable: _activeTabIndex,
                builder: (context, selectedIndex, _) => _HomeScaffold(
                  dependencies: widget.dependencies,
                  selectedIndex: selectedIndex,
                  onTabSelected: _onTabSelected,
                  blindAssistanceBuilder: widget.blindAssistanceBuilder,
                  signCommunicationBuilder: widget.signCommunicationBuilder,
                  environmentalBuilder: widget.environmentalBuilder,
                  activeProfile: widget.activeProfile,
                  onSwitchProfile: widget.onSwitchProfile,
                ),
              );

          return MaterialApp(
            title: 'SAMANVAYA — A world without barriers',
            debugShowCheckedModeBanner: false,
            navigatorObservers: <NavigatorObserver>[_navigatorObserver],
            home: homeBody,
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
            // Green and white light theme is the default for new users
            // regardless of OS dark mode; darkTheme remains wired for optional
            // dark-mode support and high-contrast overrides stay active.
            themeMode: ThemeMode.light,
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
              environmentalBuilder: widget.environmentalBuilder,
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
    this.environmentalBuilder,
    this.activeProfile,
    this.onSwitchProfile,
  });

  final AppDependencies dependencies;
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final WidgetBuilder? blindAssistanceBuilder;
  final WidgetBuilder? signCommunicationBuilder;
  final WidgetBuilder? environmentalBuilder;
  final AssistanceProfile? activeProfile;
  final VoidCallback? onSwitchProfile;

  List<int> get _tabOrder =>
      activeProfile?.orderedTabIndices ?? const <int>[0, 1, 2, 3];

  int get _displaySelectedIndex {
    final pos = _tabOrder.indexOf(selectedIndex);
    return pos >= 0 ? pos : 0;
  }

  List<NavigationDestination> get _orderedDestinations =>
      _tabOrder.map((i) => _destinations[i]).toList(growable: false);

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
      2 =>
        environmentalBuilder?.call(context) ??
            EnvironmentalScreen(
              useLiveServices: !dependencies.isMockMode,
              showMockControls: dependencies.isMockMode,
            ),
      _ => _AccessibilityTab(
        dependencies: dependencies,
        current: current,
        activeProfile: activeProfile,
        onSwitchProfile: onSwitchProfile,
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
    final borderColor = a11y.highContrast
        ? colors.onSurface
        : a11y.subtleBorder;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 720;
        final isExtended =
            constraints.maxWidth >= 1000 && !a11y.simplifiedLayout;
        final activeBody = Column(
          children: <Widget>[
            if (activeProfile != null)
              _ActiveProfileBanner(
                profile: activeProfile!,
                onSwitchProfile: onSwitchProfile,
                orderedTabIndices: _tabOrder,
                activeCanonicalIndex: selectedIndex,
                onSelectCanonicalTab: onTabSelected,
              ),
            Expanded(child: _buildDestination(context, selectedIndex)),
          ],
        );

        if (isWide) {
          return Scaffold(
            body: Row(
              children: <Widget>[
                Container(
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLowest,
                    border: Border(
                      right: BorderSide(
                        color: borderColor,
                        width: a11y.borderWidth,
                      ),
                    ),
                  ),
                  child: NavigationRail(
                    extended: isExtended,
                    selectedIndex: _displaySelectedIndex,
                    onDestinationSelected: (pos) =>
                        onTabSelected(_tabOrder[pos]),
                    leading: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 16, 12, 20),
                      child: Column(
                        crossAxisAlignment: isExtended
                            ? CrossAxisAlignment.start
                            : CrossAxisAlignment.center,
                        children: <Widget>[
                          _BrandMark(compact: !isExtended),
                          const SizedBox(height: 16),
                          if (isExtended)
                            OutlinedButton.icon(
                              key: const Key('shell_profile_button'),
                              onPressed: () => Navigator.of(context).pushNamed(
                                AppRoutes.accessibilityPreferences,
                              ),
                              icon: const Icon(Icons.person_outline, size: 18),
                              label: const Text('Profile'),
                            )
                          else
                            IconButton(
                              key: const Key('shell_profile_button'),
                              tooltip: 'Profile & Preferences',
                              onPressed: () => Navigator.of(context).pushNamed(
                                AppRoutes.accessibilityPreferences,
                              ),
                              icon: const Icon(Icons.person_outline),
                            ),
                        ],
                      ),
                    ),
                    destinations: _orderedDestinations
                        .map(
                          (d) => NavigationRailDestination(
                            icon: d.icon,
                            selectedIcon: d.selectedIcon,
                            label: Text(d.label),
                          ),
                        )
                        .toList(growable: false),
                  ),
                ),
                Expanded(child: activeBody),
              ],
            ),
          );
        }

        return Scaffold(
          body: Column(
            children: <Widget>[
              Container(
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLowest,
                  border: Border(
                    bottom: BorderSide(
                      color: borderColor,
                      width: a11y.borderWidth,
                    ),
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Row(
                      children: <Widget>[
                        const Expanded(child: _BrandMark(compact: false)),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          key: const Key('shell_profile_button'),
                          onPressed: () => Navigator.of(context).pushNamed(
                            AppRoutes.accessibilityPreferences,
                          ),
                          icon: const Icon(Icons.person_outline, size: 18),
                          label: const Text('Profile'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(child: activeBody),
            ],
          ),
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: borderColor, width: a11y.borderWidth),
              ),
            ),
            child: NavigationBar(
              selectedIndex: _displaySelectedIndex,
              onDestinationSelected: (pos) => onTabSelected(_tabOrder[pos]),
              destinations: _orderedDestinations,
            ),
          ),
        );
      },
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final a11y = AccessibilityThemeExtension.of(context);

    if (compact) {
      return Semantics(
        label: 'Samanvaya',
        child: const SamanvayaLogo(size: 36),
      );
    }

    return Semantics(
      header: true,
      label: 'Samanvaya Accessibility Platform',
      child: SamanvayaWordmark(
        logoSize: 32,
        compact: a11y.simplifiedLayout,
      ),
    );
  }
}

class _ActiveProfileBanner extends StatelessWidget {
  const _ActiveProfileBanner({
    required this.profile,
    required this.orderedTabIndices,
    required this.activeCanonicalIndex,
    required this.onSelectCanonicalTab,
    this.onSwitchProfile,
  });

  final AssistanceProfile profile;
  final List<int> orderedTabIndices;
  final int activeCanonicalIndex;
  final ValueChanged<int> onSelectCanonicalTab;
  final VoidCallback? onSwitchProfile;

  static String _labelForCanonicalTab(int index) => switch (index) {
    0 => 'Blind',
    1 => 'Sign',
    2 => 'Environment',
    _ => 'Accessibility',
  };

  @override
  Widget build(BuildContext context) {
    final a11y = AccessibilityThemeExtension.of(context);
    final colors = Theme.of(context).colorScheme;

    return Container(
      key: const Key('shell_active_profile_banner'),
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: a11y.pagePadding,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: a11y.highContrast
            ? colors.surface
            : SamanvayaBrandPalette.sageSoft,
        border: Border(
          bottom: BorderSide(
            color: a11y.highContrast
                ? colors.onSurface
                : SamanvayaBrandPalette.border,
            width: a11y.borderWidth,
          ),
        ),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 6,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              SamanvayaStatusPill(
                label: profile.title,
                icon: switch (profile) {
                  AssistanceProfile.visual => Icons.visibility_outlined,
                  AssistanceProfile.hearing => Icons.hearing_outlined,
                  AssistanceProfile.speech => Icons.chat_bubble_outline,
                },
                backgroundColor: a11y.highContrast
                    ? colors.primaryContainer
                    : SamanvayaBrandPalette.ivory,
                foregroundColor: a11y.highContrast
                    ? colors.onPrimaryContainer
                    : SamanvayaBrandPalette.forest,
                borderColor: a11y.highContrast
                    ? colors.onSurface
                    : SamanvayaBrandPalette.border,
              ),
              if (!a11y.simplifiedLayout)
                for (final tabIdx in orderedTabIndices.take(2))
                  ActionChip(
                    key: Key('profile_shortcut_tab_$tabIdx'),
                    label: Text(_labelForCanonicalTab(tabIdx)),
                    avatar: Icon(
                      activeCanonicalIndex == tabIdx
                          ? Icons.check
                          : Icons.arrow_forward,
                      size: 16,
                    ),
                    onPressed: () => onSelectCanonicalTab(tabIdx),
                  ),
            ],
          ),
          if (onSwitchProfile != null)
            TextButton.icon(
              key: const Key('shell_switch_profile_button'),
              style: TextButton.styleFrom(
                minimumSize: const Size(120, 40),
                foregroundColor: a11y.highContrast
                    ? colors.onSurface
                    : SamanvayaBrandPalette.forest,
              ),
              onPressed: onSwitchProfile,
              icon: const Icon(Icons.switch_account_outlined, size: 18),
              label: const Text('Switch profile'),
            ),
        ],
      ),
    );
  }
}

class _AccessibilityTab extends StatelessWidget {
  const _AccessibilityTab({
    required this.dependencies,
    required this.current,
    required this.onSensoryChanged,
    required this.onAlertChannelsChanged,
    this.activeProfile,
    this.onSwitchProfile,
  });

  final AppDependencies dependencies;
  final UserPreferencesDraft current;
  final AssistanceProfile? activeProfile;
  final VoidCallback? onSwitchProfile;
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
    final colors = Theme.of(context).colorScheme;

    return Column(
      children: <Widget>[
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border(
              bottom: BorderSide(
                color: a11y.highContrast ? colors.onSurface : a11y.subtleBorder,
                width: a11y.borderWidth,
              ),
            ),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: a11y.pagePadding,
            vertical: 10,
          ),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              OutlinedButton.icon(
                key: const Key('shell_open_profile_button'),
                onPressed: () => Navigator.of(
                  context,
                ).pushNamed(AppRoutes.accessibilityPreferences),
                icon: const Icon(Icons.tune, size: 18),
                label: const Text('Profile & preferences'),
              ),
              if (onSwitchProfile != null)
                OutlinedButton.icon(
                  key: const Key(
                    'settings_switch_accessibility_profile_button',
                  ),
                  onPressed: onSwitchProfile,
                  icon: const Icon(Icons.switch_account_outlined, size: 18),
                  label: const Text('Switch Accessibility Profile'),
                ),
              OutlinedButton.icon(
                key: const Key('shell_open_quick_phrases_button'),
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.quickPhrases),
                icon: const Icon(Icons.chat_bubble_outline, size: 18),
                label: const Text('Quick phrases'),
              ),
              OutlinedButton.icon(
                key: const Key('shell_open_sign_in_button'),
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.signIn),
                icon: const Icon(Icons.login, size: 18),
                label: const Text('Sign in'),
              ),
              if (!a11y.simplifiedLayout)
                SamanvayaStatusPill(
                  label: 'Local-first ready',
                  icon: Icons.circle,
                  backgroundColor: a11y.successSoft,
                  foregroundColor: a11y.success,
                  borderColor: a11y.highContrast
                      ? colors.onSurface
                      : a11y.success.withValues(alpha: 0.3),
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
            heroSubtitle:
                'Adjust sensory comfort, alert delivery, visual routines, '
                'and synced AAC quick phrases across every Samanvaya module.',
            quickPhrasesSection: _SharedQuickPhrasesSection(
              dependencies: dependencies,
            ),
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

/// Shared AAC quick-phrases preview inside the Accessibility Hub bound directly
/// to [AppDependencies.quickPhraseService] and [AppDependencies.speechCoordinator]
/// (single source of truth shared with `/accessibility/aac`).
class _SharedQuickPhrasesSection extends StatefulWidget {
  const _SharedQuickPhrasesSection({required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<_SharedQuickPhrasesSection> createState() =>
      _SharedQuickPhrasesSectionState();
}

class _SharedQuickPhrasesSectionState
    extends State<_SharedQuickPhrasesSection> {
  List<QuickPhraseItem> _phrases = const <QuickPhraseItem>[];
  bool _rebuildScheduled = false;

  @override
  void initState() {
    super.initState();
    _phrases = widget.dependencies.quickPhraseService.phrases.value;
    widget.dependencies.quickPhraseService.phrases.addListener(
      _onPhrasesChanged,
    );
  }

  @override
  void didUpdateWidget(covariant _SharedQuickPhrasesSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(
      oldWidget.dependencies.quickPhraseService,
      widget.dependencies.quickPhraseService,
    )) {
      oldWidget.dependencies.quickPhraseService.phrases.removeListener(
        _onPhrasesChanged,
      );
      _phrases = widget.dependencies.quickPhraseService.phrases.value;
      widget.dependencies.quickPhraseService.phrases.addListener(
        _onPhrasesChanged,
      );
    }
  }

  @override
  void dispose() {
    widget.dependencies.quickPhraseService.phrases.removeListener(
      _onPhrasesChanged,
    );
    super.dispose();
  }

  void _onPhrasesChanged() {
    if (!mounted) {
      return;
    }
    final next = widget.dependencies.quickPhraseService.phrases.value;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      if (_rebuildScheduled) {
        return;
      }
      _rebuildScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _rebuildScheduled = false;
        if (mounted) {
          setState(() {
            _phrases = widget.dependencies.quickPhraseService.phrases.value;
          });
        }
      });
      return;
    }
    setState(() {
      _phrases = next;
    });
  }

  Future<void> _speakPhrase(
    BuildContext context,
    QuickPhraseItem phrase,
  ) async {
    final coordinator = widget.dependencies.speechCoordinator;
    if (coordinator == null) {
      return;
    }
    final currentPrefs =
        widget.dependencies.preferencesService.state.value.current;
    final outcome = await coordinator.speak(
      SpeechRequest(
        owner: SpeechOwner.aacCommunication,
        text: phrase.phraseText,
        priority: SpeechPriority.explicit,
        locale: currentPrefs.voiceLocale ?? currentPrefs.preferredLanguage,
      ),
    );
    if (!context.mounted) {
      return;
    }
    if (outcome == SpeechOutcome.unavailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Speech output is unavailable on this device.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final a11y = AccessibilityThemeExtension.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final previewItems = _phrases.take(6).toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SamanvayaSectionHeader(
          eyebrow: 'AAC QUICK PHRASES',
          title: 'Quick phrases',
          trailing: OutlinedButton.icon(
            key: const Key('hub_open_aac_board_button'),
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.quickPhrases),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Manage phrases'),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          widget.dependencies.isMockMode
              ? 'Connected to shared in-memory QuickPhraseService and '
                    'SpeechCoordinator. Tap a phrase to speak it aloud.'
              : 'Synced with your account or guest QuickPhraseService. '
                    'Tap a phrase to speak aloud via the shared TTS coordinator.',
          style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
        ),
        SizedBox(height: a11y.itemSpacing),
        if (previewItems.isEmpty)
          Card(
            child: Padding(
              padding: EdgeInsets.all(a11y.cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'No quick phrases saved yet.',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () =>
                        Navigator.of(context).pushNamed(AppRoutes.quickPhrases),
                    icon: const Icon(Icons.add),
                    label: const Text('Open AAC Board to add phrases'),
                  ),
                ],
              ),
            ),
          )
        else
          for (var i = 0; i < previewItems.length; i++) ...<Widget>[
            QuickPhraseTile(
              key: ValueKey<String>('hub_phrase_${previewItems[i].id}'),
              label: previewItems[i].label,
              phraseText: previewItems[i].phraseText,
              category: previewItems[i].category,
              isFavorite: previewItems[i].isFavorite,
              onTap: () => unawaited(_speakPhrase(context, previewItems[i])),
            ),
            if (i < previewItems.length - 1) SizedBox(height: a11y.itemSpacing),
          ],
      ],
    );
  }
}
