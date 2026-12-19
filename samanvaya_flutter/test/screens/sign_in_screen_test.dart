// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/app/theme/accessibility_theme_extension.dart';
import 'package:samanvaya/app/theme/app_theme.dart';
import 'package:samanvaya/screens/sign_in_screen.dart';
import 'package:samanvaya/shared/widgets/samanvaya_editorial.dart';

void main() {
  Widget wrapScreen({
    required Widget child,
    Size surfaceSize = const Size(412, 915),
    Brightness brightness = Brightness.light,
    bool highContrast = false,
    bool sensoryFriendlyMode = false,
    bool reduceMotion = false,
    double textScale = 1.0,
  }) {
    return MaterialApp(
      theme: AppTheme.build(
        brightness: brightness,
        highContrast: highContrast,
        sensoryFriendlyMode: sensoryFriendlyMode,
        reduceMotion: reduceMotion,
        textScale: textScale,
      ),
      home: Builder(
        builder: (context) => AppTheme.applyAccessibilityMediaQuery(
          context: context,
          textScale: textScale,
          reduceMotion: reduceMotion,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(size: surfaceSize),
            child: child,
          ),
        ),
      ),
    );
  }

  group('SignInScreen editorial redesign', () {
    test('preserves original SignInScreen(child: ...) constructor', () {
      const sentinel = SizedBox.shrink();
      const screen = SignInScreen(child: sentinel);

      expect(screen.child, same(sentinel));
      expect(screen.showBrandHeader, isTrue);
      expect(screen.isLoading, isFalse);
      expect(screen.onContinueAsGuest, isNull);
    });

    testWidgets(
      'renders editorial hero, privacy copy, pills, and embedded auth form',
      (tester) async {
        await tester.pumpWidget(
          wrapScreen(
            child: SignInScreen(
              authWidgetBuilder:
                  (context, {required onAuthenticated, required onError}) =>
                      const Text('Mock auth form'),
              child: const Text('Authenticated home'),
            ),
          ),
        );

        expect(find.byType(SamanvayaHeroPanel), findsOneWidget);
        expect(find.text('Samanvaya'), findsOneWidget);
        expect(
          find.text('Connect Every Sense, Empower Every Ability.'),
          findsOneWidget,
        );
        expect(find.text('Offline-ready'), findsOneWidget);
        expect(find.text('Optional sign-in'), findsOneWidget);
        expect(find.text('Private by default'), findsOneWidget);
        expect(find.text('Sign in to sync settings'), findsOneWidget);
        expect(
          find.textContaining('Camera frames, microphone audio'),
          findsOneWidget,
        );
        expect(find.text('Mock auth form'), findsOneWidget);
        expect(find.text('Authenticated home'), findsNothing);
        expect(find.text('Continue as guest'), findsNothing);
      },
    );

    testWidgets('hides hero panel when showBrandHeader is false', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapScreen(
          surfaceSize: const Size(1280, 800),
          child: SignInScreen(
            showBrandHeader: false,
            authWidgetBuilder:
                (context, {required onAuthenticated, required onError}) =>
                    const Text('Compact auth form'),
            child: const Text('Authenticated home'),
          ),
        ),
      );

      expect(find.byType(SamanvayaHeroPanel), findsNothing);
      expect(find.text('Sign in to sync settings'), findsOneWidget);
      expect(find.text('Compact auth form'), findsOneWidget);
    });

    testWidgets(
      'guest continuation button invokes callback and disables while loading',
      (tester) async {
        var guestCalls = 0;

        await tester.pumpWidget(
          wrapScreen(
            child: SignInScreen(
              onContinueAsGuest: () => guestCalls++,
              authWidgetBuilder:
                  (context, {required onAuthenticated, required onError}) =>
                      const Text('Auth form'),
              child: const Text('Authenticated home'),
            ),
          ),
        );

        final guestButton = find.widgetWithText(
          OutlinedButton,
          'Continue as guest',
        );
        expect(guestButton, findsOneWidget);
        await tester.ensureVisible(guestButton);
        await tester.tap(guestButton);
        await tester.pump();
        expect(guestCalls, 1);

        await tester.pumpWidget(
          wrapScreen(
            child: SignInScreen(
              isLoading: true,
              onContinueAsGuest: () => guestCalls++,
              authWidgetBuilder:
                  (context, {required onAuthenticated, required onError}) =>
                      const Text('Auth form'),
              child: const Text('Authenticated home'),
            ),
          ),
        );

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.text('Checking session status...'), findsOneWidget);
        expect(find.text('Auth form'), findsNothing);

        final disabledButton = tester.widget<OutlinedButton>(guestButton);
        expect(disabledButton.onPressed, isNull);
        expect(guestCalls, 1);
      },
    );

    testWidgets(
      'displays accessible inline error banner and SnackBar, dismisses and clears on auth',
      (tester) async {
        VoidCallback? triggerAuth;
        void Function(Object error)? triggerError;

        await tester.pumpWidget(
          wrapScreen(
            child: SignInScreen(
              authWidgetBuilder:
                  (context, {required onAuthenticated, required onError}) {
                    triggerAuth = onAuthenticated;
                    triggerError = onError;
                    return const Text('Auth form');
                  },
              child: const Text('Authenticated home'),
            ),
          ),
        );

        triggerError!('Invalid verification code');
        await tester.pumpAndSettle();

        expect(
          find.text('Authentication failed: Invalid verification code'),
          findsNWidgets(2), // inline banner + SnackBar
        );

        final semantics = tester.getSemantics(
          find.bySemanticsLabel(
            'Authentication failed: Invalid verification code',
          ),
        );
        expect(semantics.flagsCollection.isLiveRegion, isTrue);

        // Hide the SnackBar so it does not cover the inline dismiss button
        // in the default 800x600 test viewport.
        ScaffoldMessenger.of(
          tester.element(find.byType(SignInScreen)),
        ).removeCurrentSnackBar();
        await tester.pumpAndSettle();

        // Dismiss inline error banner via accessible tooltip icon button.
        final dismissButton = find.byTooltip('Dismiss error message');
        expect(dismissButton, findsOneWidget);
        final dismissSize = tester.getSize(dismissButton);
        expect(dismissSize.width, greaterThanOrEqualTo(48));
        expect(dismissSize.height, greaterThanOrEqualTo(48));
        await tester.ensureVisible(dismissButton);
        await tester.tap(dismissButton);
        await tester.pumpAndSettle();
        expect(
          find.text('Authentication failed: Invalid verification code'),
          findsNothing,
        );

        // Trigger error again, then confirm onAuthenticated clears it.
        triggerError!('Network unavailable');
        await tester.pumpAndSettle();
        expect(
          find.text('Authentication failed: Network unavailable'),
          findsNWidgets(2),
        );

        ScaffoldMessenger.of(
          tester.element(find.byType(SignInScreen)),
        ).removeCurrentSnackBar();
        await tester.pump();
        triggerAuth!();
        await tester.pumpAndSettle();

        expect(
          find.text('Authentication failed: Network unavailable'),
          findsNothing,
        );
        expect(find.text('User authenticated.'), findsOneWidget);
      },
    );

    testWidgets(
      'authStateListenable transition swaps immediately to child and clears error',
      (tester) async {
        final isAuthed = ValueNotifier<bool>(false);
        addTearDown(isAuthed.dispose);
        void Function(Object error)? triggerError;

        await tester.pumpWidget(
          wrapScreen(
            child: SignInScreen(
              authStateListenable: isAuthed,
              isAuthenticatedProvider: () => isAuthed.value,
              authWidgetBuilder:
                  (context, {required onAuthenticated, required onError}) {
                    triggerError = onError;
                    return const Text('Auth form');
                  },
              child: const Text('Authenticated home'),
            ),
          ),
        );

        triggerError!('Expired session');
        await tester.pump();
        expect(
          find.text('Authentication failed: Expired session'),
          findsNWidgets(2),
        );
        expect(find.text('Authenticated home'), findsNothing);

        isAuthed.value = true;
        await tester.pumpAndSettle();

        expect(find.text('Authenticated home'), findsOneWidget);
        expect(find.text('Auth form'), findsNothing);

        // Signing back out should show sign-in cleanly without stale error.
        isAuthed.value = false;
        await tester.pumpAndSettle();
        expect(find.text('Auth form'), findsOneWidget);
        expect(
          find.text('Authentication failed: Expired session'),
          findsOneWidget,
        );
        // The remaining one is only the SnackBar if still active; remove it.
        ScaffoldMessenger.of(
          tester.element(find.byType(SignInScreen)),
        ).removeCurrentSnackBar();
        await tester.pumpAndSettle();
        expect(
          find.text('Authentication failed: Expired session'),
          findsNothing,
        );
      },
    );

    testWidgets('uses side-by-side Row layout on desktop width (>= 920px)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        wrapScreen(
          surfaceSize: const Size(1280, 800),
          child: SignInScreen(
            onContinueAsGuest: () {},
            authWidgetBuilder:
                (context, {required onAuthenticated, required onError}) =>
                    const Text('Desktop auth form'),
            child: const Text('Authenticated home'),
          ),
        ),
      );

      final heroRect = tester.getRect(find.byType(SamanvayaHeroPanel));
      final cardRect = tester.getRect(find.byType(Card));
      expect(heroRect.right, lessThan(cardRect.left));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'uses single-column layout without overflow at 360px, dark mode, high contrast, 2.0x text',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          wrapScreen(
            surfaceSize: const Size(360, 800),
            brightness: Brightness.dark,
            highContrast: true,
            reduceMotion: true,
            textScale: 2.0,
            child: SignInScreen(
              onContinueAsGuest: () {},
              authWidgetBuilder:
                  (context, {required onAuthenticated, required onError}) =>
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Mobile auth form'),
                        ],
                      ),
              child: const Text('Authenticated home'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final heroRect = tester.getRect(find.byType(SamanvayaHeroPanel));
        final cardRect = tester.getRect(find.byType(Card));
        expect(heroRect.bottom, lessThanOrEqualTo(cardRect.top));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'uses single-column layout without overflow at 390px with 2.0x text scale',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          wrapScreen(
            surfaceSize: const Size(390, 844),
            textScale: 2.0,
            child: SignInScreen(
              onContinueAsGuest: () {},
              authWidgetBuilder:
                  (context, {required onAuthenticated, required onError}) =>
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            decoration: InputDecoration(
                              labelText: 'Email address',
                              errorText: 'Enter a valid email address',
                            ),
                          ),
                        ],
                      ),
              child: const Text('Authenticated home'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final heroRect = tester.getRect(find.byType(SamanvayaHeroPanel));
        final cardRect = tester.getRect(find.byType(Card));
        expect(heroRect.bottom, lessThanOrEqualTo(cardRect.top));
        expect(find.text('Enter a valid email address'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'uses single-column layout without overflow at 360px in light editorial mode',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          wrapScreen(
            surfaceSize: const Size(360, 800),
            child: SignInScreen(
              onContinueAsGuest: () {},
              authWidgetBuilder:
                  (context, {required onAuthenticated, required onError}) =>
                      const Text('Light mobile auth form'),
              child: const Text('Authenticated home'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final heroRect = tester.getRect(find.byType(SamanvayaHeroPanel));
        final cardRect = tester.getRect(find.byType(Card));
        expect(heroRect.bottom, lessThanOrEqualTo(cardRect.top));
        expect(find.textContaining('Simulate'), findsNothing);
        expect(find.textContaining('Preview'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'supports keyboard focus traversal and Enter/Space activation',
      (tester) async {
        var guestCalls = 0;
        void Function(Object error)? triggerError;

        await tester.pumpWidget(
          wrapScreen(
            surfaceSize: const Size(1280, 800),
            child: SignInScreen(
              onContinueAsGuest: () => guestCalls++,
              authWidgetBuilder:
                  (context, {required onAuthenticated, required onError}) {
                    triggerError = onError;
                    return TextField(
                      decoration: const InputDecoration(labelText: 'Email'),
                    );
                  },
              child: const Text('Authenticated home'),
            ),
          ),
        );

        triggerError!('Bad password');
        await tester.pumpAndSettle();
        ScaffoldMessenger.of(
          tester.element(find.byType(SignInScreen)),
        ).removeCurrentSnackBar();
        await tester.pumpAndSettle();

        // Tab to the dismiss error button and activate with Enter.
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(find.text('Authentication failed: Bad password'), findsNothing);

        // Tab from email field to Continue as guest button and activate with Space.
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
        expect(guestCalls, 1);
      },
    );

    testWidgets(
      'applies editorial and high-contrast theme tokens to loading, validation, and error states',
      (tester) async {
        void Function(Object error)? triggerError;

        // 1. Light editorial mode: loading indicator uses muted sage success accent.
        await tester.pumpWidget(
          wrapScreen(
            child: SignInScreen(
              isLoading: true,
              authWidgetBuilder:
                  (context, {required onAuthenticated, required onError}) =>
                      const SizedBox.shrink(),
              child: const Text('Authenticated home'),
            ),
          ),
        );
        var themeContext = tester.element(
          find.byType(CircularProgressIndicator),
        );
        var a11y = AccessibilityThemeExtension.of(themeContext);
        expect(
          Theme.of(themeContext).progressIndicatorTheme.color,
          equals(a11y.success),
        );

        // 2. High-contrast mode: inline error banner uses onSurface border &
        // loading indicator uses primary contrast color.
        await tester.pumpWidget(
          wrapScreen(
            highContrast: true,
            child: SignInScreen(
              authWidgetBuilder:
                  (context, {required onAuthenticated, required onError}) {
                    triggerError = onError;
                    return const TextField(
                      decoration: InputDecoration(
                        labelText: 'Email',
                        errorText: 'Email is required',
                      ),
                    );
                  },
              child: const Text('Authenticated home'),
            ),
          ),
        );
        triggerError!('Server rejected code');
        await tester.pumpAndSettle();

        final bannerFinder = find.ancestor(
          of: find.text('Authentication failed: Server rejected code'),
          matching: find.byType(Container),
        );
        final bannerContainer = tester.widget<Container>(bannerFinder.first);
        final decoration = bannerContainer.decoration! as BoxDecoration;
        final hcContext = tester.element(find.byType(SignInScreen));
        final hcColors = Theme.of(hcContext).colorScheme;
        expect(
          (decoration.border! as Border).top.color,
          equals(hcColors.onSurface),
        );
        expect(decoration.color, equals(hcColors.errorContainer));
        expect(
          Theme.of(hcContext).snackBarTheme.behavior,
          equals(SnackBarBehavior.floating),
        );
        expect(find.text('Email is required'), findsOneWidget);
      },
    );
  });
}
