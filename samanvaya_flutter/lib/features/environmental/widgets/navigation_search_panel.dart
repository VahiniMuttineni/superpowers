// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../app/theme/accessibility_theme_extension.dart';
import '../../../core/services/destination_search_service.dart';
import '../../../core/services/routing_service.dart';
import '../../../shared/widgets/samanvaya_editorial.dart';
import '../models/navigation_models.dart';
import '../providers/navigation_controller.dart';

/// Editorial source-and-destination search panel (Phase B2).
///
/// Enforces explicit search submission (no keystroke autocomplete against
/// public Nominatim) and clearly distinguishes mock fixtures from live data.
class NavigationSearchPanel extends StatefulWidget {
  const NavigationSearchPanel({
    super.key,
    required this.controller,
    this.onUseCurrentLocation,
  });

  final NavigationController controller;
  final Future<void> Function()? onUseCurrentLocation;

  @override
  State<NavigationSearchPanel> createState() => _NavigationSearchPanelState();
}

class _NavigationSearchPanelState extends State<NavigationSearchPanel> {
  final TextEditingController _sourceController = TextEditingController();
  final TextEditingController _destinationController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _syncFieldsFromState();
    widget.controller.addListener(_syncFieldsFromState);
  }

  @override
  void didUpdateWidget(covariant NavigationSearchPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_syncFieldsFromState);
      widget.controller.addListener(_syncFieldsFromState);
      _syncFieldsFromState();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncFieldsFromState);
    _sourceController.dispose();
    _destinationController.dispose();
    super.dispose();
  }

  void _syncFieldsFromState() {
    final source = widget.controller.state.source;
    final destination = widget.controller.state.destination;
    if (source != null && _sourceController.text != source.label) {
      _sourceController.text = source.label;
    }
    if (destination != null &&
        _destinationController.text != destination.label) {
      _destinationController.text = destination.label;
    }
  }

  void _submitSearch(NavigationSearchTarget target) {
    final text = target == NavigationSearchTarget.source
        ? _sourceController.text
        : _destinationController.text;
    widget.controller.searchPlaces(target: target, query: text);
  }

  void _clearTarget(NavigationSearchTarget target) {
    if (target == NavigationSearchTarget.source) {
      _sourceController.clear();
    } else {
      _destinationController.clear();
    }
    widget.controller.clearPlace(target);
  }

  void _swap() {
    final prevSource = _sourceController.text;
    _sourceController.text = _destinationController.text;
    _destinationController.text = prevSource;
    widget.controller.swapLocations();
  }

  @override
  Widget build(BuildContext context) {
    final a11y = AccessibilityThemeExtension.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final state = widget.controller.state;
        final isCalculating =
            state.phase == NavigationPhase.calculatingRoute ||
            state.phase == NavigationPhase.rerouting;

        return Container(
          width: double.infinity,
          padding: EdgeInsets.all(a11y.cardPadding),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(a11y.cardRadius - 2),
            border: Border.all(
              color: a11y.highContrast ? colors.onSurface : a11y.subtleBorder,
              width: a11y.borderWidth,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const SamanvayaEyebrow('ROUTE SEARCH'),
                      const SizedBox(height: 2),
                      Text(
                        'Plan an accessible route',
                        style: textTheme.titleSmall,
                      ),
                    ],
                  ),
                  if (widget.controller.isMockSearchProvider ||
                      widget.controller.isMockRoutingProvider)
                    SamanvayaStatusPill(
                      label: 'Mock preview data',
                      icon: Icons.science_outlined,
                      backgroundColor: a11y.highContrast
                          ? colors.surface
                          : a11y.accentSoft,
                      foregroundColor: colors.onSurface,
                      borderColor: a11y.highContrast
                          ? colors.onSurface
                          : a11y.accent.withValues(alpha: 0.45),
                    ),
                ],
              ),
              SizedBox(height: a11y.itemSpacing),
              // Source input
              _buildSearchField(
                keyPrefix: 'nav_source',
                label: 'Starting point',
                hint: 'Search place or use current GPS location',
                controller: _sourceController,
                selected: state.source,
                onSubmit: () => _submitSearch(NavigationSearchTarget.source),
                onClear: () => _clearTarget(NavigationSearchTarget.source),
                a11y: a11y,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  OutlinedButton.icon(
                    key: const Key('nav_use_current_location_button'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: Size(140, a11y.minTouchTarget),
                    ),
                    onPressed: widget.onUseCurrentLocation != null
                        ? () => widget.onUseCurrentLocation!()
                        : widget.controller.useCurrentLocationAsSource,
                    icon: const Icon(Icons.my_location_outlined, size: 18),
                    label: const Text('Use current location'),
                  ),
                  OutlinedButton.icon(
                    key: const Key('nav_swap_locations_button'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: Size(110, a11y.minTouchTarget),
                    ),
                    onPressed: state.source == null && state.destination == null
                        ? null
                        : _swap,
                    icon: const Icon(Icons.swap_vert, size: 18),
                    label: const Text('Swap'),
                  ),
                ],
              ),
              SizedBox(height: a11y.itemSpacing),
              // Destination input
              _buildSearchField(
                keyPrefix: 'nav_destination',
                label: 'Destination',
                hint: 'Enter destination and press Search',
                controller: _destinationController,
                selected: state.destination,
                onSubmit: () =>
                    _submitSearch(NavigationSearchTarget.destination),
                onClear: () => _clearTarget(NavigationSearchTarget.destination),
                a11y: a11y,
              ),
              SizedBox(height: a11y.itemSpacing),
              // Mode selection
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  const SamanvayaEyebrow('TRAVEL MODE'),
                  ChoiceChip(
                    key: const Key('nav_mode_walking_chip'),
                    avatar: const Icon(Icons.directions_walk, size: 18),
                    label: const Text('Walking'),
                    selected: state.mode == RoutingMode.walking,
                    onSelected: (_) =>
                        widget.controller.setMode(RoutingMode.walking),
                  ),
                  ChoiceChip(
                    key: const Key('nav_mode_wheelchair_chip'),
                    avatar: const Icon(Icons.accessible, size: 18),
                    label: const Text('Wheelchair-oriented'),
                    selected: state.mode == RoutingMode.wheelchair,
                    onSelected: (_) =>
                        widget.controller.setMode(RoutingMode.wheelchair),
                  ),
                ],
              ),
              // Search feedback & results
              if (state.isSearching) ...<Widget>[
                SizedBox(height: a11y.itemSpacing),
                if (!a11y.reduceMotion) const LinearProgressIndicator(),
                const SizedBox(height: 6),
                Text('Searching locations…', style: textTheme.bodySmall),
              ],
              if (state.searchUnavailableMessage != null) ...<Widget>[
                SizedBox(height: a11y.itemSpacing),
                _buildNoticeBox(
                  key: const Key('nav_search_unavailable_banner'),
                  icon: Icons.cloud_off_outlined,
                  message: state.searchUnavailableMessage!,
                  bg: a11y.secondarySurface,
                  fg: colors.onSurface,
                  border: a11y.highContrast
                      ? colors.onSurface
                      : a11y.subtleBorder,
                  a11y: a11y,
                  textTheme: textTheme,
                ),
              ],
              if (state.searchErrorMessage != null) ...<Widget>[
                SizedBox(height: a11y.itemSpacing),
                _buildNoticeBox(
                  key: const Key('nav_search_error_banner'),
                  icon: Icons.error_outline,
                  message: state.searchErrorMessage!,
                  bg: colors.errorContainer,
                  fg: colors.onErrorContainer,
                  border: a11y.highContrast ? colors.onSurface : colors.error,
                  a11y: a11y,
                  textTheme: textTheme,
                ),
              ],
              if (!state.isSearching &&
                  state.searchHasRun &&
                  state.searchErrorMessage == null &&
                  state.searchUnavailableMessage == null &&
                  state.searchResults.isEmpty) ...<Widget>[
                SizedBox(height: a11y.itemSpacing),
                _buildNoticeBox(
                  key: const Key('nav_search_empty_banner'),
                  icon: Icons.search_off_outlined,
                  message:
                      'No matching places were found. Try a clearer name or address.',
                  bg: a11y.secondarySurface,
                  fg: colors.onSurfaceVariant,
                  border: a11y.highContrast
                      ? colors.onSurface
                      : a11y.subtleBorder,
                  a11y: a11y,
                  textTheme: textTheme,
                ),
              ],
              if (state.searchResults.isNotEmpty &&
                  state.activeSearchTarget != null) ...<Widget>[
                SizedBox(height: a11y.itemSpacing),
                _buildResultsList(
                  target: state.activeSearchTarget!,
                  results: state.searchResults,
                  a11y: a11y,
                  colors: colors,
                  textTheme: textTheme,
                ),
              ],
              SizedBox(height: a11y.itemSpacing),
              // Get Directions CTA
              FilledButton.icon(
                key: const Key('nav_get_directions_button'),
                style: FilledButton.styleFrom(
                  minimumSize: Size(double.infinity, a11y.minTouchTarget),
                ),
                onPressed: state.canCalculateRoute
                    ? () => widget.controller.calculateRoute()
                    : null,
                icon: isCalculating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.directions_outlined),
                label: Text(
                  isCalculating ? 'Calculating route…' : 'Get directions',
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Privacy notice: Origin and destination coordinates are sent '
                'transiently to calculate routes and are never stored locally '
                'or in PostgreSQL. Explicit search only (no autocomplete).',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSearchField({
    required String keyPrefix,
    required String label,
    required String hint,
    required TextEditingController controller,
    required SelectedPlace? selected,
    required VoidCallback onSubmit,
    required VoidCallback onClear,
    required AccessibilityThemeExtension a11y,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                key: Key('${keyPrefix}_input'),
                controller: controller,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => onSubmit(),
                decoration: InputDecoration(
                  labelText: label,
                  hintText: hint,
                  suffixIcon: IconButton(
                    key: Key('${keyPrefix}_clear_button'),
                    tooltip: 'Clear $label',
                    onPressed: onClear,
                    icon: const Icon(Icons.close, size: 18),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              key: Key('${keyPrefix}_search_button'),
              style: IconButton.styleFrom(
                minimumSize: Size(a11y.minTouchTarget, a11y.minTouchTarget),
              ),
              tooltip: 'Search $label',
              onPressed: onSubmit,
              icon: const Icon(Icons.search),
            ),
          ],
        ),
        if (selected != null) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            selected.isMockData
                ? 'Selected (Mock): ${selected.label}'
                : 'Selected: ${selected.label} '
                      '(${selected.coordinate.latitude.toStringAsFixed(4)}, '
                      '${selected.coordinate.longitude.toStringAsFixed(4)})',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildResultsList({
    required NavigationSearchTarget target,
    required List<DestinationResult> results,
    required AccessibilityThemeExtension a11y,
    required ColorScheme colors,
    required TextTheme textTheme,
  }) {
    return Material(
      key: const Key('nav_search_results_list'),
      color: a11y.secondarySurface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: a11y.highContrast ? colors.onSurface : a11y.subtleBorder,
          width: a11y.borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 4),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    target == NavigationSearchTarget.source
                        ? 'Select starting point'
                        : 'Select destination',
                    style: textTheme.labelLarge,
                  ),
                ),
                TextButton(
                  onPressed: widget.controller.clearSearchResults,
                  child: const Text('Dismiss'),
                ),
              ],
            ),
          ),
          for (var i = 0; i < results.length; i++) ...<Widget>[
            const Divider(height: 1),
            ListTile(
              key: Key('nav_search_result_$i'),
              leading: Icon(
                results[i].isMockData
                    ? Icons.science_outlined
                    : Icons.place_outlined,
              ),
              title: Text(results[i].displayName),
              subtitle: Text(
                '${results[i].isMockData ? "Mock result · " : ""}'
                '${results[i].coordinate.latitude.toStringAsFixed(4)}, '
                '${results[i].coordinate.longitude.toStringAsFixed(4)} '
                '· ${results[i].attribution}',
                style: textTheme.bodySmall,
              ),
              trailing: TextButton(
                onPressed: () =>
                    widget.controller.selectSearchResult(target, results[i]),
                child: const Text('Select'),
              ),
              onTap: () =>
                  widget.controller.selectSearchResult(target, results[i]),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNoticeBox({
    required Key key,
    required IconData icon,
    required String message,
    required Color bg,
    required Color fg,
    required Color border,
    required AccessibilityThemeExtension a11y,
    required TextTheme textTheme,
  }) {
    return Semantics(
      key: key,
      liveRegion: true,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border, width: a11y.borderWidth),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, size: 18, color: fg),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: textTheme.bodySmall?.copyWith(color: fg),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
