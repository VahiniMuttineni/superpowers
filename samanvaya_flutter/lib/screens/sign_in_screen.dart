// Serverpod's Flutter packages still build on package:flutter/material.dart.
import 'package:flutter/foundation.dart' show kReleaseMode;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';

import '../app/theme/accessibility_theme_extension.dart';
import '../client.dart';
import '../shared/widgets/samanvaya_editorial.dart';

/// Editorial SAMANVAYA authentication screen wrapping Serverpod's built-in
/// [SignInWidget] with the shared warm-ivory and dark-espresso design system.
///
/// Preserves the original `SignInScreen(child: ...)` constructor, Serverpod
/// authentication flow, validation, and session management while adding
/// accessible inline status/error feedback, responsive layout, optional guest
/// continuation, and testable overrides.
class SignInScreen extends StatefulWidget {
  const SignInScreen({
    super.key,
    required this.child,
    this.onContinueAsGuest,
    this.showBrandHeader = true,
    this.isLoading = false,
    this.authWidgetBuilder,
    this.authStateListenable,
    this.isAuthenticatedProvider,
  });

  final Widget child;

  /// Optional callback allowing users to continue offline / in guest mode.
  final VoidCallback? onContinueAsGuest;

  /// Controls whether the editorial SAMANVAYA hero header is displayed.
  final bool showBrandHeader;

  /// Optional loading indicator state (e.g., while restoring a session).
  final bool isLoading;

  /// Optional override builder for the authentication form (strictly limited
  /// to non-release debug/test builds; ignored when [kReleaseMode] is true so
  /// production always renders Serverpod's real [SignInWidget]).
  final Widget Function(
    BuildContext context, {
    required VoidCallback onAuthenticated,
    required void Function(Object error) onError,
  })?
  authWidgetBuilder;

  /// Optional listenable override for authentication state changes (ignored
  /// when [kReleaseMode] is true).
  final Listenable? authStateListenable;

  /// Optional authenticated-state reader paired with [authStateListenable]
  /// (ignored when [kReleaseMode] is true).
  final bool Function()? isAuthenticatedProvider;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  Listenable? _authListenable;
  bool _isSignedIn = false;
  String? _inlineErrorMessage;

  Widget Function(
    BuildContext context, {
    required VoidCallback onAuthenticated,
    required void Function(Object error) onError,
  })?
  get _effectiveAuthWidgetBuilder =>
      kReleaseMode ? null : widget.authWidgetBuilder;

  Listenable? get _effectiveAuthStateListenable =>
      kReleaseMode ? null : widget.authStateListenable;

  bool Function()? get _effectiveIsAuthenticatedProvider =>
      kReleaseMode ? null : widget.isAuthenticatedProvider;

  bool _readIsAuthenticated() {
    final override = _effectiveIsAuthenticatedProvider;
    if (override != null) {
      return override();
    }
    if (_effectiveAuthWidgetBuilder != null &&
        _effectiveAuthStateListenable == null) {
      return false;
    }
    return client.auth.isAuthenticated;
  }

  @override
  void initState() {
    super.initState();
    _bindAuthState();
  }

  @override
  void didUpdateWidget(covariant SignInScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.authStateListenable != widget.authStateListenable ||
        oldWidget.authWidgetBuilder != widget.authWidgetBuilder ||
        oldWidget.isAuthenticatedProvider != widget.isAuthenticatedProvider) {
      _authListenable?.removeListener(_updateSignedInState);
      _bindAuthState();
    }
  }

  void _bindAuthState() {
    _authListenable =
        _effectiveAuthStateListenable ??
        (_effectiveAuthWidgetBuilder == null
            ? client.auth.authInfoListenable
            : null);
    _authListenable?.addListener(_updateSignedInState);
    _isSignedIn = _readIsAuthenticated();
  }

  @override
  void dispose() {
    _authListenable?.removeListener(_updateSignedInState);
    super.dispose();
  }

  void _updateSignedInState() {
    if (!mounted) return;
    setState(() {
      _isSignedIn = _readIsAuthenticated();
      if (_isSignedIn) {
        _inlineErrorMessage = null;
      }
    });
  }

  void _handleAuthenticated() {
    if (!mounted) return;
    setState(() {
      _inlineErrorMessage = null;
    });
    final colors = Theme.of(context).colorScheme;
    final a11y = AccessibilityThemeExtension.of(context);
    context.showSnackBar(
      message: 'User authenticated.',
      backgroundColor: a11y.highContrast
          ? colors.primaryContainer
          : a11y.successSoft,
      foregroundColor: a11y.highContrast
          ? colors.onPrimaryContainer
          : colors.onSurface,
    );
  }

  void _handleError(Object error) {
    if (!mounted) return;
    final message = 'Authentication failed: $error';
    setState(() {
      _inlineErrorMessage = message;
    });
    final colors = Theme.of(context).colorScheme;
    context.showSnackBar(
      message: message,
      backgroundColor: colors.errorContainer,
      foregroundColor: colors.onErrorContainer,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isSignedIn) {
      return widget.child;
    }

    final a11y = AccessibilityThemeExtension.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textTheme = theme.textTheme;
    final borderColor = a11y.highContrast
        ? colors.onSurface
        : a11y.subtleBorder;

    final authForm =
        _effectiveAuthWidgetBuilder?.call(
          context,
          onAuthenticated: _handleAuthenticated,
          onError: _handleError,
        ) ??
        SignInWidget(
          client: client,
          onAuthenticated: _handleAuthenticated,
          onError: _handleError,
        );

    final heroPanel = SamanvayaHeroPanel(
      eyebrow: 'Samanvaya Account',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Samanvaya',
            style: textTheme.headlineMedium?.copyWith(
              color: a11y.onHeroSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Connect Every Sense, Empower Every Ability.',
            style: textTheme.bodyMedium?.copyWith(color: a11y.onHeroMuted),
          ),
          SizedBox(height: a11y.itemSpacing),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              _HeroPill(
                label: 'Offline-ready',
                icon: Icons.offline_pin_outlined,
                a11y: a11y,
              ),
              _HeroPill(
                label: 'Optional sign-in',
                icon: Icons.person_outline,
                a11y: a11y,
              ),
              _HeroPill(
                label: 'Private by default',
                icon: Icons.lock_outline,
                a11y: a11y,
              ),
            ],
          ),
          SizedBox(height: a11y.sectionSpacing),
          Text(
            'Use Samanvaya right away as a guest, or sign in with email '
            'verification to synchronize your accessibility settings and '
            'saved AAC quick phrases across devices.',
            style: textTheme.bodySmall?.copyWith(
              color: a11y.onHeroMuted,
              height: 1.45,
            ),
          ),
        ],
      ),
    );

    final authCard = Card(
      child: Padding(
        padding: EdgeInsets.all(a11y.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const SamanvayaSectionHeader(
              eyebrow: 'Authentication',
              title: 'Sign in to sync settings',
            ),
            const SizedBox(height: 8),
            Text(
              'Only accessibility preferences and saved AAC quick phrases are '
              'synced. Camera frames, microphone audio, and precise location '
              'history are never stored.',
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            if (_inlineErrorMessage != null) ...<Widget>[
              SizedBox(height: a11y.itemSpacing),
              Semantics(
                liveRegion: true,
                label: _inlineErrorMessage,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.errorContainer,
                    borderRadius: BorderRadius.circular(a11y.cardRadius - 6),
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
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _inlineErrorMessage!,
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.onErrorContainer,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Dismiss error message',
                        constraints: BoxConstraints(
                          minWidth: a11y.minTouchTarget,
                          minHeight: a11y.minTouchTarget,
                        ),
                        onPressed: () {
                          setState(() {
                            _inlineErrorMessage = null;
                          });
                        },
                        icon: Icon(
                          Icons.close,
                          size: 18,
                          color: colors.onErrorContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            SizedBox(height: a11y.sectionSpacing),
            Container(
              padding: EdgeInsets.all(a11y.itemSpacing),
              decoration: BoxDecoration(
                color: a11y.secondarySurface,
                borderRadius: BorderRadius.circular(a11y.cardRadius - 4),
                border: Border.all(color: borderColor, width: a11y.borderWidth),
              ),
              child: widget.isLoading
                  ? Semantics(
                      liveRegion: true,
                      label: 'Restoring your session, please wait.',
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: a11y.sectionSpacing,
                        ),
                        child: Column(
                          children: <Widget>[
                            const CircularProgressIndicator(),
                            SizedBox(height: a11y.itemSpacing),
                            Text(
                              'Checking session status...',
                              style: textTheme.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    )
                  : authForm,
            ),
            if (widget.onContinueAsGuest != null) ...<Widget>[
              SizedBox(height: a11y.sectionSpacing),
              const Divider(),
              SizedBox(height: a11y.itemSpacing),
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: a11y.minTouchTarget),
                child: OutlinedButton.icon(
                  onPressed: widget.isLoading ? null : widget.onContinueAsGuest,
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('Continue as guest'),
                ),
              ),
            ],
          ],
        ),
      ),
    );

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final useSideBySide =
                widget.showBrandHeader && constraints.maxWidth >= 920;

            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(a11y.pagePadding),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: useSideBySide ? 980 : 520,
                  ),
                  child: useSideBySide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(flex: 5, child: heroPanel),
                            SizedBox(width: a11y.sectionSpacing),
                            Expanded(flex: 6, child: authCard),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            if (widget.showBrandHeader) ...<Widget>[
                              heroPanel,
                              SizedBox(height: a11y.sectionSpacing),
                            ],
                            authCard,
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
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({
    required this.label,
    required this.icon,
    required this.a11y,
  });

  final String label;
  final IconData icon;
  final AccessibilityThemeExtension a11y;

  @override
  Widget build(BuildContext context) {
    return SamanvayaStatusPill(
      label: label,
      icon: icon,
      backgroundColor: a11y.highContrast
          ? a11y.heroSurface
          : a11y.onHeroSurface.withValues(alpha: 0.12),
      foregroundColor: a11y.onHeroSurface,
      borderColor: a11y.highContrast
          ? a11y.onHeroSurface
          : a11y.onHeroSurface.withValues(alpha: 0.24),
    );
  }
}

extension on BuildContext {
  void showSnackBar({
    required String message,
    required Color backgroundColor,
    required Color foregroundColor,
  }) {
    ScaffoldMessenger.of(this).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(color: foregroundColor)),
        backgroundColor: backgroundColor,
        duration: const Duration(seconds: 5),
      ),
    );
  }
}
