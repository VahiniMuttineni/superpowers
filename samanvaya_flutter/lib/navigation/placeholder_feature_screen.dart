// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../app/theme/accessibility_theme_extension.dart';
import '../shared/widgets/samanvaya_editorial.dart';

/// Explicit feature lifecycle states shared across Samanvaya modules.
enum PlaceholderFeatureStatus { loading, success, error, unavailable }

/// Accessible temporary placeholder screen for feature modules owned by other
/// team members (e.g., `/blind-assistance` and `/sign-communication`) until
/// their entry screens are merged and wired into navigation.
class PlaceholderFeatureScreen extends StatefulWidget {
  const PlaceholderFeatureScreen({
    super.key,
    required this.title,
    required this.ownerLabel,
    required this.routePath,
    required this.summary,
    this.icon = Icons.extension_outlined,
    this.initialStatus = PlaceholderFeatureStatus.success,
    this.showStatePreviewControls = true,
    this.onRetry,
  });

  /// Display title of the module shown in the app bar and header card.
  final String title;

  /// Human-readable team owner label (e.g., `'Member 2'`).
  final String ownerLabel;

  /// Documented route path (e.g., `AppRoutes.blindAssistance`).
  final String routePath;

  /// Brief plain-language explanation of the planned feature.
  final String summary;

  /// Leading icon representing the module.
  final IconData icon;

  /// Initial preview state displayed by the placeholder.
  final PlaceholderFeatureStatus initialStatus;

  /// Whether to render interactive chips to preview all four lifecycle states.
  final bool showStatePreviewControls;

  /// Optional callback invoked when the user presses Retry in `error` state.
  final VoidCallback? onRetry;

  @override
  State<PlaceholderFeatureScreen> createState() =>
      _PlaceholderFeatureScreenState();
}

class _PlaceholderFeatureScreenState extends State<PlaceholderFeatureScreen> {
  late PlaceholderFeatureStatus _status;

  @override
  void initState() {
    super.initState();
    _status = widget.initialStatus;
  }

  @override
  void didUpdateWidget(covariant PlaceholderFeatureScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialStatus != widget.initialStatus) {
      _status = widget.initialStatus;
    }
  }

  void _handleRetry() {
    if (widget.onRetry != null) {
      widget.onRetry!();
      return;
    }
    setState(() {
      _status = PlaceholderFeatureStatus.success;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final a11y = AccessibilityThemeExtension.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxWidth = constraints.maxWidth >= 720 ? 720.0 : 560.0;

            return SingleChildScrollView(
              padding: EdgeInsets.all(a11y.pagePadding),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      SamanvayaHeroPanel(
                        eyebrow: 'Temporary placeholder · ${widget.ownerLabel}',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                ExcludeSemantics(
                                  child: Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: a11y.onHeroSurface.withValues(
                                        alpha: 0.12,
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Icon(
                                      widget.icon,
                                      size: 26,
                                      color: a11y.onHeroSurface,
                                    ),
                                  ),
                                ),
                                SizedBox(width: a11y.itemSpacing),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        widget.title,
                                        style: textTheme.headlineSmall
                                            ?.copyWith(
                                              color: a11y.onHeroSurface,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Temporary placeholder · ${widget.ownerLabel}',
                                        style: textTheme.bodySmall?.copyWith(
                                          color: a11y.onHeroMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: a11y.itemSpacing),
                            Text(
                              widget.summary,
                              style: textTheme.bodyMedium?.copyWith(
                                color: a11y.onHeroMuted,
                              ),
                            ),
                            if (!a11y.simplifiedLayout) ...<Widget>[
                              SizedBox(height: a11y.itemSpacing),
                              Semantics(
                                label: 'Route path ${widget.routePath}',
                                child: SamanvayaStatusPill(
                                  label: widget.routePath,
                                  icon: Icons.route_outlined,
                                  backgroundColor: a11y.onHeroSurface
                                      .withValues(alpha: 0.1),
                                  foregroundColor: a11y.onHeroSurface,
                                  borderColor: a11y.onHeroSurface.withValues(
                                    alpha: 0.24,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      SizedBox(height: a11y.sectionSpacing),
                      if (widget.showStatePreviewControls) ...<Widget>[
                        const SamanvayaEyebrow('Preview module state'),
                        SizedBox(height: a11y.itemSpacing),
                        Wrap(
                          spacing: a11y.itemSpacing,
                          runSpacing: 8,
                          children: PlaceholderFeatureStatus.values
                              .map(
                                (status) => ChoiceChip(
                                  label: Text(_labelFor(status)),
                                  selected: _status == status,
                                  onSelected: (_) {
                                    setState(() {
                                      _status = status;
                                    });
                                  },
                                ),
                              )
                              .toList(growable: false),
                        ),
                        SizedBox(height: a11y.sectionSpacing),
                      ],
                      Semantics(
                        liveRegion: true,
                        child: _StatusCard(
                          status: _status,
                          title: widget.title,
                          onRetry: _handleRetry,
                          colors: colors,
                          textTheme: textTheme,
                          a11y: a11y,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  static String _labelFor(PlaceholderFeatureStatus status) {
    return switch (status) {
      PlaceholderFeatureStatus.loading => 'Loading',
      PlaceholderFeatureStatus.success => 'Ready',
      PlaceholderFeatureStatus.error => 'Error',
      PlaceholderFeatureStatus.unavailable => 'Unavailable',
    };
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.status,
    required this.title,
    required this.onRetry,
    required this.colors,
    required this.textTheme,
    required this.a11y,
  });

  final PlaceholderFeatureStatus status;
  final String title;
  final VoidCallback onRetry;
  final ColorScheme colors;
  final TextTheme textTheme;
  final AccessibilityThemeExtension a11y;

  @override
  Widget build(BuildContext context) {
    final (
      IconData icon,
      String heading,
      String body,
      Color accent,
    ) = switch (status) {
      PlaceholderFeatureStatus.loading => (
        Icons.hourglass_top_outlined,
        'Loading module',
        'Preparing $title resources. This placeholder does not call any backend service.',
        a11y.accent,
      ),
      PlaceholderFeatureStatus.success => (
        Icons.check_circle_outline,
        'Integration slot ready',
        'Navigation route is ready for $title to plug in once its owner merges their entry screen.',
        a11y.success,
      ),
      PlaceholderFeatureStatus.error => (
        Icons.error_outline,
        'Unable to load module',
        'Something went wrong while opening $title. Retry to return to the placeholder view.',
        colors.error,
      ),
      PlaceholderFeatureStatus.unavailable => (
        Icons.info_outline,
        'Feature unavailable',
        '$title is not yet connected or is unsupported on this device.',
        colors.onSurfaceVariant,
      ),
    };

    return Card(
      child: Padding(
        padding: EdgeInsets.all(a11y.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                ExcludeSemantics(child: Icon(icon, size: 26, color: accent)),
                SizedBox(width: a11y.itemSpacing),
                Expanded(child: Text(heading, style: textTheme.titleMedium)),
              ],
            ),
            SizedBox(height: a11y.itemSpacing),
            if (status == PlaceholderFeatureStatus.loading &&
                !a11y.reduceMotion) ...<Widget>[
              const LinearProgressIndicator(),
              SizedBox(height: a11y.itemSpacing),
            ],
            Text(body, style: textTheme.bodyMedium),
            if (status == PlaceholderFeatureStatus.error) ...<Widget>[
              SizedBox(height: a11y.sectionSpacing),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
