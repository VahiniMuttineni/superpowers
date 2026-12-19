// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/app/routes/app_routes.dart';
import 'package:samanvaya/app/theme/app_theme.dart';
import 'package:samanvaya/navigation/placeholder_feature_screen.dart';

void main() {
  Widget wrap(
    Widget child, {
    bool highContrast = false,
    bool sensoryFriendlyMode = false,
    bool simplifiedLayout = false,
    bool reduceMotion = false,
    double textScale = 1.0,
  }) {
    return MaterialApp(
      theme: AppTheme.build(
        highContrast: highContrast,
        sensoryFriendlyMode: sensoryFriendlyMode,
        simplifiedLayout: simplifiedLayout,
        reduceMotion: reduceMotion,
        textScale: textScale,
      ),
      home: Builder(
        builder: (context) => AppTheme.applyAccessibilityMediaQuery(
          context: context,
          textScale: textScale,
          reduceMotion: reduceMotion,
          child: child,
        ),
      ),
    );
  }

  group('PlaceholderFeatureScreen', () {
    testWidgets('renders header details and switches across all four states', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const PlaceholderFeatureScreen(
            title: 'Blind & Visual Assistance',
            ownerLabel: 'Member 2',
            routePath: AppRoutes.blindAssistance,
            summary: 'Camera, object awareness, and OCR placeholder.',
            icon: Icons.visibility_outlined,
          ),
        ),
      );

      expect(find.text('Blind & Visual Assistance'), findsWidgets);
      expect(find.text('Temporary placeholder · Member 2'), findsOneWidget);
      expect(find.text(AppRoutes.blindAssistance), findsOneWidget);
      expect(find.text('Integration slot ready'), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Loading'));
      await tester.pump();
      expect(find.text('Loading module'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Error'));
      await tester.pump();
      expect(find.text('Unable to load module'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(find.text('Integration slot ready'), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Unavailable'));
      await tester.pump();
      expect(find.text('Feature unavailable'), findsOneWidget);
    });

    testWidgets('invokes custom onRetry callback in error state', (
      tester,
    ) async {
      var retried = false;

      await tester.pumpWidget(
        wrap(
          PlaceholderFeatureScreen(
            title: 'Deaf & Sign Communication',
            ownerLabel: 'Member 3',
            routePath: AppRoutes.signCommunication,
            summary: 'Captions and 3D avatar placeholder.',
            initialStatus: PlaceholderFeatureStatus.error,
            showStatePreviewControls: false,
            onRetry: () => retried = true,
          ),
        ),
      );

      expect(find.byType(ChoiceChip), findsNothing);
      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(retried, isTrue);
    });

    testWidgets('respects reduceMotion and simplifiedLayout flags', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const PlaceholderFeatureScreen(
            title: 'Blind & Visual Assistance',
            ownerLabel: 'Member 2',
            routePath: AppRoutes.blindAssistance,
            summary: 'Simplified reduced-motion check.',
            initialStatus: PlaceholderFeatureStatus.loading,
          ),
          simplifiedLayout: true,
          reduceMotion: true,
        ),
      );

      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.text(AppRoutes.blindAssistance), findsNothing);
    });

    testWidgets('renders cleanly at phone width with textScale 2.0', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        wrap(
          const PlaceholderFeatureScreen(
            title: 'Deaf & Sign Communication',
            ownerLabel: 'Member 3',
            routePath: AppRoutes.signCommunication,
            summary:
                'Live speech-to-text, captions, and virtual 3D avatar placeholder.',
          ),
          highContrast: true,
          textScale: 2.0,
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });
}
