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
import '../features/accessibility/screens/quick_phrases_board_screen.dart';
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
    this.liveCaptionsBuilder,
    this.textToSignBuilder,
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

  /// Optional builder for Member 3's legacy combined `SignCommunicationScreen`.
  final WidgetBuilder? signCommunicationBuilder;

  /// Optional builder for the standalone Live Captions & Typed Reply page
  /// (`AssistanceProfile.hearing`).
  final WidgetBuilder? liveCaptionsBuilder;

  /// Optional builder for the standalone Text-to-Sign & 3D avatar page
  /// (shared by `AssistanceProfile.hearing` and `AssistanceProfile.speech`).
  final WidgetBuilder? textToSignBuilder;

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
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final ValueNotifier<int> _activeTabIndex;
  late final _SpeechCoordinatorNavigatorObserver _navigatorObserver;

  static SpeechOwner? _speechOwnerForTab(int index) {
    return switch (index) {
      SamanvayaWorkspaceTab.blindAssistance => SpeechOwner.blindAssistance,
      SamanvayaWorkspaceTab.signCommunication ||
      SamanvayaWorkspaceTab.liveCaptions => SpeechOwner.signCommunication,
      SamanvayaWorkspaceTab.environmental => SpeechOwner.environmental,
      SamanvayaWorkspaceTab.aacCommunication => SpeechOwner.aacCommunication,
      _ => null,
    };
  }

  @override
  void initState() {
    super.initState();
    final startTab =
        widget.activeProfile?.defaultCanonicalTabIndex ??
        widget.initialTabIndex;
    _activeTabIndex = ValueNotifier<int>(startTab.clamp(0, 5));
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
      // Clear any pushed routes from the previous profile so hidden modules
      // can never remain open after switching profiles.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _navigatorKey.currentState?.popUntil((route) => route.isFirst);
      });
    }
  }

  @override
  void dispose() {
    _activeTabIndex.dispose();
    super.dispose();
  }

  void _onTabSelected(int index) {
    final profile = widget.activeProfile;
    if (profile != null && !profile.isTabVisible(index)) {
      return;
    }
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
                  liveCaptionsBuilder: widget.liveCaptionsBuilder,
                  textToSignBuilder: widget.textToSignBuilder,
                  environmentalBuilder: widget.environmentalBuilder,
                  quickPhrasesBuilder: widget.quickPhrasesBuilder,
                  activeProfile: widget.activeProfile,
                  onSwitchProfile: widget.onSwitchProfile,
                ),
              );

          return MaterialApp(
            navigatorKey: _navigatorKey,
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
              activeProfile: widget.activeProfile,
              onSwitchProfile: widget.onSwitchProfile,
              blindAssistanceBuilder: widget.blindAssistanceBuilder,
              signCommunicationBuilder: widget.signCommunicationBuilder,
              liveCaptionsBuilder: widget.liveCaptionsBuilder,
              textToSignBuilder: widget.textToSignBuilder,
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
    this.liveCaptionsBuilder,
    this.textToSignBuilder,
    this.environmentalBuilder,
    this.quickPhrasesBuilder,
    this.activeProfile,
    this.onSwitchProfile,
  });

  final AppDependencies dependencies;
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final WidgetBuilder? blindAssistanceBuilder;
  final WidgetBuilder? signCommunicationBuilder;
  final WidgetBuilder? liveCaptionsBuilder;
  final WidgetBuilder? textToSignBuilder;
  final WidgetBuilder? environmentalBuilder;
  final WidgetBuilder? quickPhrasesBuilder;
  final AssistanceProfile? activeProfile;
  final VoidCallback? onSwitchProfile;

  List<int> get _tabOrder =>
      activeProfile?.visibleTabIndices ?? const <int>[0, 1, 2, 3];

  int get _effectiveSelectedIndex {
    if (_tabOrder.contains(selectedIndex)) {
      return selectedIndex;
    }
    return _tabOrder.first;
  }

  int get _displaySelectedIndex {
    final pos = _tabOrder.indexOf(_effectiveSelectedIndex);
    return pos >= 0 ? pos : 0;
  }

  List<NavigationDestination> get _orderedDestinations =>
      _tabOrder.map(_destinationForTab).toList(growable: false);

  NavigationDestination _destinationForTab(int index) {
    final profile = activeProfile;
    final label = profile != null
        ? profile.navLabelForTab(index)
        : switch (index) {
            SamanvayaWorkspaceTab.blindAssistance => 'Blind',
            SamanvayaWorkspaceTab.signCommunication => 'Sign',
            SamanvayaWorkspaceTab.liveCaptions => 'Live Captions',
            SamanvayaWorkspaceTab.environmental => 'Environment',
            SamanvayaWorkspaceTab.aacCommunication => 'AAC',
            _ => 'Accessibility',
          };
    final tooltip = profile != null
        ? profile.navTooltipForTab(index)
        : switch (index) {
            SamanvayaWorkspaceTab.blindAssistance =>
              'Blind & Visual Assistance',
            SamanvayaWorkspaceTab.signCommunication =>
              'Deaf & Sign Communication',
            SamanvayaWorkspaceTab.liveCaptions => 'Live Captions',
            SamanvayaWorkspaceTab.environmental => 'Environmental & Weather',
            SamanvayaWorkspaceTab.aacCommunication => 'AAC Communication',
            _ => 'Accessibility Hub',
          };

    return switch (index) {
      SamanvayaWorkspaceTab.blindAssistance => NavigationDestination(
        icon: const Icon(Icons.visibility_outlined),
        selectedIcon: const Icon(Icons.visibility_outlined),
        label: label,
        tooltip: tooltip,
      ),
      SamanvayaWorkspaceTab.liveCaptions => NavigationDestination(
        icon: const Icon(Icons.closed_caption_outlined),
        selectedIcon: const Icon(Icons.closed_caption_outlined),
        label: label,
        tooltip: tooltip,
      ),
      SamanvayaWorkspaceTab.signCommunication => NavigationDestination(
        icon: const Icon(Icons.sign_language_outlined),
        selectedIcon: const Icon(Icons.sign_language_outlined),
        label: label,
        tooltip: tooltip,
      ),
      SamanvayaWorkspaceTab.environmental => NavigationDestination(
        icon: Icon(
          profile == AssistanceProfile.hearing
              ? Icons.map_outlined
              : (profile == AssistanceProfile.visual
                    ? Icons.explore_outlined
                    : Icons.cloud_outlined),
        ),
        selectedIcon: Icon(
          profile == AssistanceProfile.hearing
              ? Icons.map_outlined
              : (profile == AssistanceProfile.visual
                    ? Icons.explore_outlined
                    : Icons.cloud_outlined),
        ),
        label: label,
        tooltip: tooltip,
      ),
      SamanvayaWorkspaceTab.aacCommunication => NavigationDestination(
        icon: const Icon(Icons.chat_bubble_outline),
        selectedIcon: const Icon(Icons.chat_bubble_outline),
        label: label,
        tooltip: tooltip,
      ),
      _ => NavigationDestination(
        icon: Icon(
          profile != null
              ? Icons.settings_outlined
              : Icons.accessibility_new_outlined,
        ),
        selectedIcon: Icon(
          profile != null
              ? Icons.settings_outlined
              : Icons.accessibility_new_outlined,
        ),
        label: label,
        tooltip: tooltip,
      ),
    };
  }

  Widget _buildDestination(BuildContext context, int index) {
    final prefs = dependencies.preferencesService;
    final current = prefs.state.value.current;
    final profile = activeProfile;

    return switch (index) {
      SamanvayaWorkspaceTab.blindAssistance =>
        blindAssistanceBuilder?.call(context) ??
            const PlaceholderFeatureScreen(
              title: 'Blind & Visual Assistance',
              ownerLabel: 'Member 2',
              routePath: AppRoutes.blindAssistance,
              summary:
                  'Camera, object and person detection, obstacle awareness, and OCR placeholder.',
              icon: Icons.visibility_outlined,
            ),
      SamanvayaWorkspaceTab.liveCaptions =>
        liveCaptionsBuilder?.call(context) ??
            const PlaceholderFeatureScreen(
              title: 'Live Captions',
              ownerLabel: 'Member 3',
              routePath: AppRoutes.liveCaptions,
              summary:
                  'Live speech-to-text captions and typed reply workspace.',
              icon: Icons.closed_caption_outlined,
            ),
      SamanvayaWorkspaceTab.signCommunication =>
        (profile != null && textToSignBuilder != null)
            ? textToSignBuilder!(context)
            : (signCommunicationBuilder?.call(context) ??
                  const PlaceholderFeatureScreen(
                    title: 'Deaf & Sign Communication',
                    ownerLabel: 'Member 3',
                    routePath: AppRoutes.signCommunication,
                    summary:
                        'Live speech-to-text captions, 3D sign-language avatar, and gesture recognition placeholder.',
                    icon: Icons.sign_language_outlined,
                  )),
      SamanvayaWorkspaceTab.environmental =>
        environmentalBuilder?.call(context) ??
            EnvironmentalScreen(
              useLiveServices: !dependencies.isMockMode,
              showMockControls: dependencies.isMockMode,
              visualNavigationOnly: profile == AssistanceProfile.hearing,
            ),
      SamanvayaWorkspaceTab.aacCommunication =>
        quickPhrasesBuilder?.call(context) ?? const QuickPhrasesBoardScreen(),
      _ => _AccessibilityTab(
        dependencies: dependencies,
        current: current,
        activeProfile: profile,
        onSwitchProfile: onSwitchProfile,
        onSelectTab: onTabSelected,
        onSensoryChanged: (sensory) {
          final latest = prefs.state.value.current;
          prefs.update(
            latest.copyWith(
              sensoryFriendlyMode: sensory.sensoryFriendlyMode,
              simplifiedLayout: sensory.simplifiedLayout,
              reduceMotion: sensory.reduceMotion,
              highContrast: sensory.highContrast,
              textScale: sensory.textScale,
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
        final activeBody = KeyedSubtree(
          key: ValueKey<String>(
            'shell_workspace_${activeProfile?.name ?? "legacy"}_$_effectiveSelectedIndex',
          ),
          child: _buildDestination(context, _effectiveSelectedIndex),
        );

        if (isWide) {
          return Scaffold(
            body: Column(
              children: <Widget>[
                _TopNavigationBar(
                  availableWidth: constraints.maxWidth,
                  destinations: _orderedDestinations,
                  selectedIndex: _displaySelectedIndex,
                  borderColor: borderColor,
                  onDestinationSelected: (pos) => onTabSelected(_tabOrder[pos]),
                  onSwitchProfile: onSwitchProfile,
                  onOpenProfile: () => Navigator.of(
                    context,
                  ).pushNamed(AppRoutes.accessibilityPreferences),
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
                key: const Key('shell_mobile_header'),
                constraints: const BoxConstraints(minHeight: 58),
                decoration: BoxDecoration(
                  color: a11y.highContrast
                      ? colors.surface
                      : const Color(0xFFFCFBF7),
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
                      horizontal: 12,
                      vertical: 4,
                    ),
                    child: Row(
                      children: <Widget>[
                        const Expanded(
                          child: _BrandMark(compact: false, isMobile: true),
                        ),
                        if (onSwitchProfile != null)
                          IconButton(
                            key: const Key('shell_switch_profile_button'),
                            tooltip: 'Switch Accessibility Profile',
                            style: IconButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              padding: EdgeInsets.zero,
                              foregroundColor: colors.onSurface,
                            ),
                            onPressed: onSwitchProfile,
                            icon: const Icon(
                              Icons.switch_account_outlined,
                              size: 22,
                            ),
                          ),
                        IconButton(
                          key: const Key('shell_profile_button'),
                          tooltip: 'Profile & Preferences',
                          style: IconButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            padding: EdgeInsets.zero,
                            foregroundColor: colors.onSurface,
                          ),
                          onPressed: () => Navigator.of(context).pushNamed(
                            AppRoutes.accessibilityPreferences,
                          ),
                          icon: const Icon(Icons.person_outline, size: 22),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(child: activeBody),
            ],
          ),
          bottomNavigationBar: _MobileIconBottomNav(
            destinations: _orderedDestinations,
            selectedIndex: _displaySelectedIndex,
            borderColor: borderColor,
            onDestinationSelected: (pos) => onTabSelected(_tabOrder[pos]),
          ),
        );
      },
    );
  }
}

class _MobileIconBottomNav extends StatelessWidget {
  const _MobileIconBottomNav({
    required this.destinations,
    required this.selectedIndex,
    required this.borderColor,
    required this.onDestinationSelected,
  });

  final List<NavigationDestination> destinations;
  final int selectedIndex;
  final Color borderColor;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final a11y = AccessibilityThemeExtension.of(context);
    final colors = Theme.of(context).colorScheme;
    final bg = a11y.highContrast ? colors.surface : const Color(0xFFFCFBF7);

    return Container(
      key: const Key('shell_mobile_bottom_nav'),
      decoration: BoxDecoration(
        color: bg,
        border: Border(
          top: BorderSide(color: borderColor, width: a11y.borderWidth),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 58,
          child: Row(
            children: <Widget>[
              for (var i = 0; i < destinations.length; i++)
                Expanded(
                  child: _MobileNavIconButton(
                    destination: destinations[i],
                    selected: i == selectedIndex,
                    highContrast: a11y.highContrast,
                    onTap: () => onDestinationSelected(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileNavIconButton extends StatelessWidget {
  const _MobileNavIconButton({
    required this.destination,
    required this.selected,
    required this.highContrast,
    required this.onTap,
  });

  final NavigationDestination destination;
  final bool selected;
  final bool highContrast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final label = destination.tooltip ?? destination.label;
    final activeBg = highContrast
        ? colors.primaryContainer
        : const Color(0xFFE4ECE5);
    final iconColor = selected
        ? (highContrast
              ? colors.onPrimaryContainer
              : SamanvayaBrandPalette.forest)
        : (highContrast ? colors.onSurface : const Color(0xFF486153));

    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkResponse(
          onTap: onTap,
          radius: 28,
          child: Container(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            alignment: Alignment.center,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 56,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? activeBg : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                border: selected && highContrast
                    ? Border.all(color: colors.onSurface, width: 2)
                    : null,
              ),
              child: IconTheme(
                data: IconThemeData(color: iconColor, size: 24),
                child: selected
                    ? (destination.selectedIcon ?? destination.icon)
                    : destination.icon,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.compact, this.isMobile = false});

  final bool compact;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final logoSize = isMobile ? 28.0 : 34.0;

    if (compact) {
      return Semantics(
        header: true,
        label: 'SAMANVAYA',
        child: SamanvayaLogo(size: logoSize),
      );
    }

    return Semantics(
      header: true,
      label: 'SAMANVAYA Accessibility Platform',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SamanvayaLogo(size: logoSize),
          SizedBox(width: isMobile ? 8 : 10),
          Flexible(
            child: Text(
              'SAMANVAYA',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleMedium?.copyWith(
                color: colors.onSurface,
                fontSize: isMobile ? 14.5 : 16,
                fontWeight: FontWeight.w600,
                letterSpacing: isMobile ? 1.2 : 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Unified Tripmind-inspired 3-section global header:
///   Left: SAMANVAYA logo + wordmark
///   Center: Independently centered outline icon + text label navigation
///   Right: Refined Switch Profile pill + Account/profile icon
class _TopNavigationBar extends StatelessWidget {
  const _TopNavigationBar({
    required this.availableWidth,
    required this.destinations,
    required this.selectedIndex,
    required this.borderColor,
    required this.onDestinationSelected,
    required this.onOpenProfile,
    this.onSwitchProfile,
  });

  final double availableWidth;
  final List<NavigationDestination> destinations;
  final int selectedIndex;
  final Color borderColor;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onOpenProfile;
  final VoidCallback? onSwitchProfile;

  @override
  Widget build(BuildContext context) {
    final a11y = AccessibilityThemeExtension.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final effectiveTextScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final horizontalPad = availableWidth >= 1280 ? 32.0 : 20.0;
    final showSwitchLabel = availableWidth >= 1040 && effectiveTextScale <= 1.3;
    final itemSpacing = availableWidth >= 1280 ? 8.0 : 4.0;

    final navRow = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        key: const Key('shell_top_nav_items'),
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (var i = 0; i < destinations.length; i++) ...<Widget>[
            if (i > 0) SizedBox(width: itemSpacing),
            _TopNavItem(
              destination: destinations[i],
              selected: i == selectedIndex,
              colors: colors,
              textTheme: textTheme,
              highContrast: a11y.highContrast,
              compactSpacing: availableWidth < 1040,
              onTap: () => onDestinationSelected(i),
            ),
          ],
        ],
      ),
    );

    final rightControls = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (onSwitchProfile != null) ...<Widget>[
          if (showSwitchLabel)
            Tooltip(
              message: 'Switch Accessibility Profile',
              child: OutlinedButton.icon(
                key: const Key('shell_switch_profile_button'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(124, 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  foregroundColor: a11y.highContrast
                      ? colors.onSurface
                      : const Color(0xFF252D27),
                  backgroundColor: a11y.highContrast
                      ? colors.surface
                      : const Color(0xFFFFFFFF),
                  side: BorderSide(
                    color: borderColor,
                    width: a11y.highContrast ? 2 : 1,
                  ),
                  shape: const StadiumBorder(),
                  textStyle: textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                onPressed: onSwitchProfile,
                icon: const Icon(Icons.switch_account_outlined, size: 18),
                label: const Text('Switch Profile'),
              ),
            )
          else
            IconButton(
              key: const Key('shell_switch_profile_button'),
              tooltip: 'Switch Accessibility Profile',
              style: IconButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: colors.onSurface,
                side: BorderSide(color: borderColor, width: a11y.borderWidth),
              ),
              onPressed: onSwitchProfile,
              icon: const Icon(Icons.switch_account_outlined, size: 20),
            ),
          const SizedBox(width: 10),
        ],
        IconButton(
          key: const Key('shell_profile_button'),
          tooltip: 'Profile & Preferences',
          style: IconButton.styleFrom(
            minimumSize: const Size(48, 48),
            foregroundColor: a11y.highContrast
                ? colors.onSurface
                : const Color(0xFF252D27),
            backgroundColor: a11y.highContrast
                ? colors.surface
                : const Color(0xFFFFFFFF),
            side: BorderSide(
              color: borderColor,
              width: a11y.highContrast ? 2 : 1,
            ),
          ),
          onPressed: onOpenProfile,
          icon: const Icon(Icons.person_outline, size: 20),
        ),
      ],
    );

    return Container(
      key: const Key('shell_top_nav_bar'),
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 74),
      decoration: BoxDecoration(
        color: a11y.highContrast ? colors.surface : const Color(0xFFFCFBF7),
        border: Border(
          bottom: BorderSide(color: borderColor, width: a11y.borderWidth),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1460),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPad,
                vertical: 10,
              ),
              child: Row(
                children: <Widget>[
                  const _BrandMark(compact: false),
                  const SizedBox(width: 16),
                  Expanded(child: Center(child: navRow)),
                  const SizedBox(width: 12),
                  rightControls,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TopNavItem extends StatefulWidget {
  const _TopNavItem({
    required this.destination,
    required this.selected,
    required this.colors,
    required this.textTheme,
    required this.highContrast,
    required this.compactSpacing,
    required this.onTap,
  });

  final NavigationDestination destination;
  final bool selected;
  final ColorScheme colors;
  final TextTheme textTheme;
  final bool highContrast;
  final bool compactSpacing;
  final VoidCallback onTap;

  @override
  State<_TopNavItem> createState() => _TopNavItemState();
}

class _TopNavItemState extends State<_TopNavItem> {
  bool _focused = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final highContrast = widget.highContrast;
    final colors = widget.colors;
    final bg = selected
        ? (highContrast ? colors.primaryContainer : const Color(0xFFE4ECE5))
        : (_hovered
              ? (highContrast
                    ? colors.surfaceContainerHighest
                    : const Color(0xFFEEEFE8))
              : Colors.transparent);
    final fg = selected
        ? (highContrast
              ? colors.onPrimaryContainer
              : SamanvayaBrandPalette.forest)
        : (highContrast ? colors.onSurface : const Color(0xFF486153));
    final focusColor = highContrast
        ? colors.onSurface
        : SamanvayaBrandPalette.forest;
    final tooltipText = widget.destination.tooltip ?? widget.destination.label;

    return Tooltip(
      message: tooltipText,
      child: Semantics(
        button: true,
        selected: selected,
        label: widget.destination.label,
        child: FocusableActionDetector(
          onShowFocusHighlight: (value) {
            if (_focused != value) {
              setState(() => _focused = value);
            }
          },
          onShowHoverHighlight: (value) {
            if (_hovered != value) {
              setState(() => _hovered = value);
            }
          },
          child: Material(
            color: bg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: _focused
                  ? BorderSide(color: focusColor, width: 2)
                  : (selected && highContrast
                        ? BorderSide(color: colors.onSurface, width: 2)
                        : BorderSide.none),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onTap,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: selected
                          ? (highContrast
                                ? colors.onSurface
                                : SamanvayaBrandPalette.forest)
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                ),
                padding: EdgeInsets.symmetric(
                  horizontal: widget.compactSpacing ? 10 : 14,
                  vertical: 10,
                ),
                child: IconTheme(
                  data: IconThemeData(color: fg, size: 19),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      selected
                          ? (widget.destination.selectedIcon ??
                                widget.destination.icon)
                          : widget.destination.icon,
                      const SizedBox(width: 7),
                      Text(
                        widget.destination.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: widget.textTheme.labelLarge?.copyWith(
                          color: fg,
                          fontSize: widget.compactSpacing ? 13 : 14,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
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
    required this.onSelectTab,
    this.activeProfile,
    this.onSwitchProfile,
  });

  final AppDependencies dependencies;
  final UserPreferencesDraft current;
  final AssistanceProfile? activeProfile;
  final VoidCallback? onSwitchProfile;
  final ValueChanged<int> onSelectTab;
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
    final profile = activeProfile;
    final showAac = profile == null || profile.showAacCommunication;
    final showEnv = profile == null || profile.showEnvironmentalNavigation;
    final settingsTitle = profile != null
        ? '${profile.title} · Settings'
        : 'Accessibility';
    final settingsEyebrow = profile != null
        ? '${profile.title.toUpperCase()} · SETTINGS'
        : 'ACCESSIBILITY HUB';
    final settingsSubtitle = switch (profile) {
      AssistanceProfile.visual =>
        'Manage spoken guidance, screen-reader controls, text scaling, high '
            'contrast, sensory comfort, and your account.',
      AssistanceProfile.hearing =>
        'Manage visual feedback, vibration preferences, text scaling, high '
            'contrast, and your account.',
      AssistanceProfile.speech =>
        'Manage communication preferences, speech playback settings, text '
            'scaling, high contrast, and your account.',
      null =>
        'Adjust sensory comfort, alert delivery, visual routines, '
            'and synced AAC quick phrases across every Samanvaya module.',
    };

    return Column(
      children: <Widget>[
        if (showAac)
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border(
                bottom: BorderSide(
                  color: a11y.highContrast
                      ? colors.onSurface
                      : a11y.subtleBorder,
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
                  key: const Key('shell_open_quick_phrases_button'),
                  onPressed: () => profile == AssistanceProfile.speech
                      ? onSelectTab(SamanvayaWorkspaceTab.aacCommunication)
                      : Navigator.of(context).pushNamed(AppRoutes.quickPhrases),
                  icon: const Icon(Icons.chat_bubble_outline, size: 18),
                  label: const Text('Quick phrases'),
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
              '${profile?.name ?? "legacy"}-'
              '${current.sensoryFriendlyMode}-${current.simplifiedLayout}-'
              '${current.reduceMotion}-${current.highContrast}-${current.textScale}-'
              '${current.audioAlertsEnabled}-${current.hapticAlertsEnabled}-${current.visualAlertsEnabled}',
            ),
            pageTitle: settingsTitle,
            heroEyebrow: settingsEyebrow,
            environmentalButtonLabel: profile == AssistanceProfile.hearing
                ? 'Visual Navigation'
                : (profile == AssistanceProfile.visual
                      ? 'Environmental & Navigation'
                      : 'Environmental & weather'),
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
            heroSubtitle: settingsSubtitle,
            // Legacy shell (no active profile) keeps the inline quick phrases
            // section. Visual & Hearing hide AAC entirely. Speech uses its own
            // dedicated AAC Communication tab to avoid duplicate phrase boards.
            showQuickPhrasesSection: profile == null,
            quickPhrasesSection: _SharedQuickPhrasesSection(
              dependencies: dependencies,
            ),
            onOpenProfile: () => Navigator.of(
              context,
            ).pushNamed(AppRoutes.accessibilityPreferences),
            onOpenQuickPhrases: showAac
                ? () => profile == AssistanceProfile.speech
                      ? onSelectTab(SamanvayaWorkspaceTab.aacCommunication)
                      : Navigator.of(context).pushNamed(AppRoutes.quickPhrases)
                : null,
            onOpenVisualSchedule: () =>
                Navigator.of(context).pushNamed(AppRoutes.visualSchedules),
            onOpenEnvironmental: showEnv
                ? () => profile != null
                      ? onSelectTab(SamanvayaWorkspaceTab.environmental)
                      : Navigator.of(context).pushNamed(AppRoutes.environmental)
                : null,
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
