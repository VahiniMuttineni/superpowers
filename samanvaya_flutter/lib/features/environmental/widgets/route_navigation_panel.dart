// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../app/theme/accessibility_theme_extension.dart';
import '../../../core/services/routing_service.dart';
import '../../../shared/widgets/samanvaya_editorial.dart';
import '../models/navigation_models.dart';
import '../providers/navigation_controller.dart';

/// Editorial route summary, maneuver card, controls, and ordered instructions
/// panel (Phases B3 & B4).
class RouteNavigationPanel extends StatelessWidget {
  const RouteNavigationPanel({super.key, required this.controller});

  final NavigationController controller;

  @override
  Widget build(BuildContext context) {
    final a11y = AccessibilityThemeExtension.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final state = controller.state;
        final route = state.route;

        if (route == null && state.errorMessage == null) {
          return const SizedBox.shrink();
        }

        return Material(
          key: const Key('route_navigation_panel'),
          color: colors.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(a11y.cardRadius - 2),
            side: BorderSide(
              color: a11y.highContrast ? colors.onSurface : a11y.subtleBorder,
              width: a11y.borderWidth,
            ),
          ),
          child: Padding(
            padding: EdgeInsets.all(a11y.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (state.errorMessage != null) ...<Widget>[
                  Semantics(
                    key: const Key('nav_route_error_banner'),
                    liveRegion: true,
                    container: true,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: a11y.highContrast
                              ? colors.onSurface
                              : colors.error,
                          width: a11y.borderWidth,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Icon(
                            Icons.error_outline,
                            color: colors.onErrorContainer,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              state.errorMessage!,
                              style: textTheme.bodySmall?.copyWith(
                                color: colors.onErrorContainer,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (route != null) SizedBox(height: a11y.itemSpacing),
                ],
                if (route != null) ...<Widget>[
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          SamanvayaEyebrow(
                            route.mode == RoutingMode.wheelchair
                                ? 'WHEELCHAIR-ORIENTED ROUTE'
                                : 'WALKING ROUTE',
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _phaseLabel(state.phase),
                            style: textTheme.titleSmall,
                          ),
                        ],
                      ),
                      SamanvayaStatusPill(
                        label: route.isMockData ? 'Mock route' : route.provider,
                        icon: route.isMockData
                            ? Icons.science_outlined
                            : Icons.route_outlined,
                        backgroundColor: route.isMockData
                            ? a11y.accentSoft
                            : a11y.successSoft,
                        foregroundColor: route.isMockData
                            ? colors.onSurface
                            : a11y.success,
                        borderColor: a11y.highContrast
                            ? colors.onSurface
                            : (route.isMockData
                                  ? a11y.accent.withValues(alpha: 0.45)
                                  : a11y.success.withValues(alpha: 0.35)),
                      ),
                    ],
                  ),
                  SizedBox(height: a11y.itemSpacing),
                  // Distance & estimated duration metrics
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: <Widget>[
                      _MetricTile(
                        label: state.isActiveSession
                            ? 'REMAINING'
                            : 'TOTAL DISTANCE',
                        value: formatNavigationDistance(
                          state.remainingDistanceMeters ?? route.distanceMeters,
                        ),
                        a11y: a11y,
                        colors: colors,
                        textTheme: textTheme,
                      ),
                      _MetricTile(
                        label: 'EST. DURATION',
                        value: formatNavigationDuration(route.durationSeconds),
                        a11y: a11y,
                        colors: colors,
                        textTheme: textTheme,
                      ),
                    ],
                  ),
                  // Mandatory wheelchair disclaimer
                  if (route.accessibilityNotice != null) ...<Widget>[
                    SizedBox(height: a11y.itemSpacing),
                    Semantics(
                      key: const Key('nav_wheelchair_disclaimer'),
                      container: true,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: a11y.highContrast
                              ? colors.surface
                              : a11y.accentSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: a11y.highContrast
                                ? colors.onSurface
                                : a11y.accent.withValues(alpha: 0.5),
                            width: a11y.borderWidth,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(
                              Icons.accessible,
                              size: 18,
                              color: colors.onSurface,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                route.accessibilityNotice!,
                                style: textTheme.bodySmall?.copyWith(
                                  color: colors.onSurface,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  // Large upcoming maneuver card
                  SizedBox(height: a11y.itemSpacing),
                  _buildManeuverCard(state, route, a11y, colors, textTheme),
                  if (state.statusNotice != null &&
                      state.statusNotice!.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 8),
                    Text(
                      state.statusNotice!,
                      key: const Key('nav_status_notice'),
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                  SizedBox(height: a11y.itemSpacing),
                  // Controls
                  _buildControls(state, a11y),
                  SizedBox(height: a11y.itemSpacing),
                  // Ordered instructions list
                  if (route.steps.isNotEmpty)
                    ExpansionTile(
                      key: const Key('nav_instructions_tile'),
                      tilePadding: EdgeInsets.zero,
                      title: Text(
                        'Route instructions (${route.steps.length})',
                        style: textTheme.titleSmall,
                      ),
                      children: <Widget>[
                        for (var i = 0; i < route.steps.length; i++)
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              radius: 14,
                              backgroundColor: i == state.currentStepIndex
                                  ? colors.primary
                                  : a11y.secondarySurface,
                              foregroundColor: i == state.currentStepIndex
                                  ? colors.onPrimary
                                  : colors.onSurface,
                              child: Text(
                                '${i + 1}',
                                style: textTheme.labelSmall,
                              ),
                            ),
                            title: Text(route.steps[i].instruction),
                            subtitle: Text(
                              '${formatNavigationDistance(route.steps[i].distanceMeters)} · '
                              '${formatNavigationDuration(route.steps[i].durationSeconds)}',
                              style: textTheme.bodySmall,
                            ),
                          ),
                      ],
                    ),
                  const SizedBox(height: 8),
                  Text(
                    route.attribution,
                    key: const Key('nav_route_attribution'),
                    style: textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    NavigationController.assistiveDisclaimer,
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildManeuverCard(
    NavigationState state,
    ComputedRoute route,
    AccessibilityThemeExtension a11y,
    ColorScheme colors,
    TextTheme textTheme,
  ) {
    final step = state.currentInstruction;
    final headline = state.phase == NavigationPhase.arrived
        ? 'You have reached your destination.'
        : state.phase == NavigationPhase.gpsSignalUnavailable
        ? 'GPS accuracy is low. Navigation guidance is paused.'
        : state.phase == NavigationPhase.offRoute
        ? 'You appear to be off the planned route.'
        : step?.instruction ?? 'Ready to begin assistive navigation.';

    return Semantics(
      key: const Key('nav_maneuver_card'),
      liveRegion: true,
      container: true,
      child: Container(
        padding: EdgeInsets.all(a11y.itemSpacing + 4),
        decoration: BoxDecoration(
          color: a11y.heroSurface,
          borderRadius: BorderRadius.circular(a11y.cardRadius - 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              state.phase == NavigationPhase.offRoute
                  ? 'OFF ROUTE'
                  : state.phase == NavigationPhase.arrived
                  ? 'ARRIVED'
                  : 'CURRENT INSTRUCTION',
              style: textTheme.labelSmall?.copyWith(
                color: a11y.onHeroMuted,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              headline,
              style: textTheme.titleMedium?.copyWith(
                color: a11y.onHeroSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (step != null &&
                state.phase != NavigationPhase.arrived) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                state.distanceToNextManeuverMeters != null
                    ? 'Next maneuver in ${formatNavigationDistance(state.distanceToNextManeuverMeters!)}'
                          '${state.offRouteDistanceMeters != null ? " · ${formatNavigationDistance(state.offRouteDistanceMeters!)} from route" : ""}'
                    : 'Step distance: ${formatNavigationDistance(step.distanceMeters)}'
                          '${state.offRouteDistanceMeters != null ? " · ${formatNavigationDistance(state.offRouteDistanceMeters!)} from route" : ""}',
                style: textTheme.bodySmall?.copyWith(color: a11y.onHeroMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildControls(
    NavigationState state,
    AccessibilityThemeExtension a11y,
  ) {
    final isNavigating = state.phase == NavigationPhase.navigating;
    final isPaused =
        state.phase == NavigationPhase.paused ||
        state.phase == NavigationPhase.gpsSignalUnavailable;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        if (!state.isActiveSession && state.phase != NavigationPhase.arrived)
          FilledButton.icon(
            key: const Key('nav_start_button'),
            style: FilledButton.styleFrom(
              minimumSize: Size(156, a11y.minTouchTarget),
            ),
            onPressed: controller.startNavigation,
            icon: const Icon(Icons.navigation_outlined),
            label: const Text('Start navigation'),
          ),
        if (isNavigating)
          FilledButton.icon(
            key: const Key('nav_pause_button'),
            style: FilledButton.styleFrom(
              minimumSize: Size(120, a11y.minTouchTarget),
            ),
            onPressed: controller.pauseNavigation,
            icon: const Icon(Icons.pause_circle_outline),
            label: const Text('Pause'),
          ),
        if (isPaused)
          FilledButton.icon(
            key: const Key('nav_resume_button'),
            style: FilledButton.styleFrom(
              minimumSize: Size(120, a11y.minTouchTarget),
            ),
            onPressed: controller.resumeNavigation,
            icon: const Icon(Icons.play_circle_outline),
            label: const Text('Resume'),
          ),
        OutlinedButton.icon(
          key: const Key('nav_repeat_button'),
          style: OutlinedButton.styleFrom(
            minimumSize: Size(128, a11y.minTouchTarget),
          ),
          onPressed: controller.repeatCurrentInstruction,
          icon: const Icon(Icons.volume_up_outlined),
          label: const Text('Repeat'),
        ),
        OutlinedButton.icon(
          key: const Key('nav_mute_button'),
          style: OutlinedButton.styleFrom(
            minimumSize: Size(110, a11y.minTouchTarget),
          ),
          onPressed: controller.toggleMute,
          icon: Icon(
            state.isMuted ? Icons.volume_off_outlined : Icons.hearing_outlined,
          ),
          label: Text(state.isMuted ? 'Unmute' : 'Mute'),
        ),
        if (state.isActiveSession)
          OutlinedButton.icon(
            key: const Key('nav_stop_button'),
            style: OutlinedButton.styleFrom(
              minimumSize: Size(110, a11y.minTouchTarget),
            ),
            onPressed: controller.stopNavigation,
            icon: const Icon(Icons.stop_circle_outlined),
            label: const Text('Stop'),
          ),
        OutlinedButton.icon(
          key: const Key('nav_refresh_route_button'),
          style: OutlinedButton.styleFrom(
            minimumSize: Size(116, a11y.minTouchTarget),
          ),
          onPressed: controller.refreshRoute,
          icon: const Icon(Icons.refresh),
          label: const Text('Refresh'),
        ),
        TextButton.icon(
          key: const Key('nav_clear_route_button'),
          style: TextButton.styleFrom(
            minimumSize: Size(100, a11y.minTouchTarget),
          ),
          onPressed: controller.clearRoute,
          icon: const Icon(Icons.clear),
          label: const Text('Clear route'),
        ),
      ],
    );
  }

  static String _phaseLabel(NavigationPhase phase) => switch (phase) {
    NavigationPhase.idle => 'Ready',
    NavigationPhase.calculatingRoute => 'Calculating route…',
    NavigationPhase.routeReady => 'Route ready',
    NavigationPhase.navigating => 'Navigating',
    NavigationPhase.paused => 'Paused',
    NavigationPhase.gpsSignalUnavailable => 'GPS signal unavailable',
    NavigationPhase.offRoute => 'Off route',
    NavigationPhase.rerouting => 'Rerouting…',
    NavigationPhase.arrived => 'Arrived',
    NavigationPhase.error => 'Route error',
  };
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.a11y,
    required this.colors,
    required this.textTheme,
  });

  final String label;
  final String value;
  final AccessibilityThemeExtension a11y;
  final ColorScheme colors;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 128),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: a11y.secondarySurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: a11y.highContrast ? colors.onSurface : a11y.subtleBorder,
          width: a11y.borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SamanvayaEyebrow(label),
          const SizedBox(height: 2),
          Text(value, style: textTheme.titleMedium),
        ],
      ),
    );
  }
}
