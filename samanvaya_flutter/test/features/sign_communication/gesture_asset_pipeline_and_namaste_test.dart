import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/features/sign_communication/sign_communication.dart';

void main() {
  group('IslGestureAsset (samanvaya.isl_gesture.v2)', () {
    test(
      'parses pipeline-converted v2 fixture with timed stages and targetQuat',
      () {
        final raw = File(
          'assets/sign_animations/drafts/PIPELINE_SMOKE_FIXTURE.v2.json',
        ).readAsStringSync();
        final asset = IslGestureAsset.fromJsonString(raw);

        expect(asset.schemaVersion, IslGestureAsset.currentSchemaVersion);
        expect(asset.gloss, 'PIPELINE_SMOKE_FIXTURE (Not ISL)');
        expect(asset.isWordTranslation, isFalse);
        expect(asset.rig.matchesRealisticCc0Rig, isTrue);
        expect(
          asset.provenance.sourceType,
          IslGestureSourceType.pipelineTestFixture,
        );
        expect(asset.provenance.isRedistributableProductionAsset, isFalse);
        expect(asset.signerValidation.isSignerValidated, isFalse);
        expect(asset.isEligibleForProductionTranslation, isFalse);

        final clip = asset.toRuntimeClip();
        expect(clip.stages.length, 3);
        expect(clip.stageDurationsMs, equals([650, 750, 700]));
        expect(clip.stages.first.first.targetQuat, hasLength(4));
      },
    );

    test('blocks Sign-Kit sourceType and unvalidated signer promotion', () {
      final raw =
          jsonDecode(
                File(
                  'assets/sign_animations/drafts/PIPELINE_SMOKE_FIXTURE.v2.json',
                ).readAsStringSync(),
              )
              as Map<String, dynamic>;

      final badSource = Map<String, dynamic>.from(raw)
        ..['provenance'] = {
          'sourceType': 'sign_kit',
          'license': 'MIT',
          'creator': 'unknown',
          'attribution': 'unknown',
          'consentConfirmed': true,
        };
      expect(
        () => IslGestureAsset.fromJson(badSource),
        throwsFormatException,
      );

      final promotedFixture = Map<String, dynamic>.from(raw)
        ..['isWordTranslation'] = true
        ..['signerValidation'] = {
          'status': 'signer_validated',
          'reviewerName': 'Reviewer',
          'validatedAt': '2026-12-20T00:00:00Z',
        };
      final asset = IslGestureAsset.fromJson(promotedFixture);
      expect(asset.isEligibleForProductionTranslation, isFalse);
    });

    test(
      'NAMASTE intake template stays awaiting_signer_reference with zero invented keyframes',
      () {
        final raw =
            jsonDecode(
                  File(
                    'assets/sign_animations/drafts/NAMASTE.intake.json',
                  ).readAsStringSync(),
                )
                as Map<String, dynamic>;

        expect(raw['gloss'], 'NAMASTE');
        expect(raw['triggers'], containsAll(['namaste', 'namasthe']));
        expect(raw['animationAvailable'], isFalse);
        expect(raw['keyframes'], isEmpty);
        expect(raw['provenance']['consentConfirmed'], isFalse);
        expect(raw['signerValidation']['status'], 'awaiting_signer_reference');
      },
    );
  });

  group(
    'Three-axis honesty separation for NAMASTE / namasthe and unvalidated clips',
    () {
      test(
        'NAMASTE and namasthe map to gloss NAMASTE but remain missingAsset + unvalidated',
        () {
          final service = BundledTextToSignService.unavailable();
          for (final input in ['namaste', 'namasthe', 'NAMASTHE']) {
            final seq = service.convert(input);
            expect(seq.tokens, hasLength(1));
            final token = seq.tokens.single;
            expect(token.isSupported, isFalse);
            expect(token.assetPath, isNull);

            final resolution = IslGestureLibrary.resolveToken(
              token,
              isMockMode: false,
              usesFingerspellingFallback: false,
              isClipPackExcluded: true,
              sourceWord: input,
            );
            expect(resolution.mappingStatus, IslMappingStatus.mappedToGloss);
            expect(
              resolution.animationStatus,
              AnimationAssetStatus.missingAsset,
            );
            expect(
              resolution.validationStatus,
              IslValidationStatus.unvalidated,
            );
            expect(resolution.isVerifiedPlayableIsl, isFalse);
            expect(resolution.explanation, contains('NAMASTE'));
          }
        },
      );

      test(
        'HOME stays excludedPendingLicense distinct from NAMASTE missingAsset',
        () {
          final service = BundledTextToSignService.unavailable();
          final token = service.convert('home').tokens.single;
          final resolution = IslGestureLibrary.resolveToken(
            token,
            isMockMode: false,
            usesFingerspellingFallback: false,
            isClipPackExcluded: true,
            sourceWord: 'home',
          );
          expect(resolution.mappingStatus, IslMappingStatus.mappedToGloss);
          expect(
            resolution.animationStatus,
            AnimationAssetStatus.excludedPendingLicense,
          );
          expect(resolution.validationStatus, IslValidationStatus.unvalidated);
        },
      );

      test(
        'BundledTextToSignService gates unvalidated loadable clips as unsupported',
        () {
          final service = BundledTextToSignService(
            wordEntries: const [
              BundledIslWordEntry(
                gloss: 'NAMASTE',
                assetPath: 'assets/sign_animations/drafts/NAMASTE.v2.json',
                durationMs: 1800,
                triggers: ['namaste', 'namasthe'],
                isSignerValidated: false,
              ),
            ],
          );

          final result = service.convert('namasthe');
          expect(result.tokens.single.gloss, 'NAMASTE');
          expect(result.tokens.single.isSupported, isFalse);
          expect(result.tokens.single.assetPath, isNull);
          expect(result.unsupportedWords, equals(['namasthe']));
        },
      );

      test(
        'BundledTextToSignService promotes clip only when signerValidated is true',
        () {
          final service = BundledTextToSignService(
            wordEntries: const [
              BundledIslWordEntry(
                gloss: 'NAMASTE',
                assetPath: 'assets/sign_animations/words/NAMASTE.v2.json',
                durationMs: 1800,
                triggers: ['namaste', 'namasthe'],
                isSignerValidated: true,
              ),
            ],
          );

          final result = service.convert('namasthe');
          expect(result.tokens.single.gloss, 'NAMASTE');
          expect(result.tokens.single.isSupported, isTrue);
          expect(result.tokens.single.assetPath, isNotNull);
          expect(result.unsupportedWords, isEmpty);

          final resolution = IslGestureLibrary.resolveToken(
            result.tokens.single,
            isMockMode: false,
            usesFingerspellingFallback: false,
            isSignerValidated: true,
            sourceWord: 'namasthe',
          );
          expect(resolution.isVerifiedPlayableIsl, isTrue);
        },
      );
    },
  );

  group('avatar_stage.html v2 runtime support', () {
    test('stays byte-synced and supports targetQuat and stageDurationsMs', () {
      final htmlOnDisk = File(
        HumanoidAvatarAssets.stageHtmlAssetPath,
      ).readAsStringSync();
      expect(AvatarStageHtmlFallback.html, equals(htmlOnDisk));
      expect(htmlOnDisk, contains('targetQuat'));
      expect(htmlOnDisk, contains('stageDurationsMs'));
      expect(htmlOnDisk, contains('activeStageDurationsMs'));
    });
  });
}
