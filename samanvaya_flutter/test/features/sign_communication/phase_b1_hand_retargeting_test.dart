import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/features/sign_communication/sign_communication.dart';

void main() {
  group('Phase B1: Joint constraints & 37-bone hand fixture verification', () {
    test(
      'QuaternionRetargeter clamps impossible elbow and finger hyperextensions',
      () {
        final badFinger = RetargetQuaternion.fromEulerXyz(0.0, 0.0, -1.6);
        final clampedFinger = QuaternionRetargeter.clampJointQuaternion(
          'mixamorigRightHandIndex2',
          badFinger,
        );
        expect(clampedFinger.toEulerXyz().z, greaterThanOrEqualTo(-0.151));

        final badElbow = RetargetQuaternion.fromEulerXyz(0.0, 0.0, 1.8);
        final clampedElbow = QuaternionRetargeter.clampJointQuaternion(
          'mixamorigRightForeArm',
          badElbow,
        );
        expect(clampedElbow.toEulerXyz().z, lessThanOrEqualTo(0.451));

        // Normal flexed right finger stays untouched.
        final okFinger = RetargetQuaternion.fromEulerXyz(0.0, 0.0, math.pi / 3);
        final keptFinger = QuaternionRetargeter.clampJointQuaternion(
          'mixamorigRightHandMiddle1',
          okFinger,
        );
        expect(keptFinger.angleTo(okFinger), lessThan(1e-4));
      },
    );

    test(
      'HAND_PIPELINE_FIXTURE.v2.json maps all 37 CC0 bones including 30 fingers and stays pending_review',
      () {
        final raw = File(
          'assets/sign_animations/drafts/HAND_PIPELINE_FIXTURE.v2.json',
        ).readAsStringSync();
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final asset = IslGestureAsset.fromJson(decoded);

        expect(asset.rig.matchesRealisticCc0Rig, isTrue);
        expect(asset.rig.requiredBones.length, 37);
        final fingerBones = asset.rig.requiredBones
            .where(
              (b) =>
                  b.contains('Hand') &&
                  b != 'mixamorigLeftHand' &&
                  b != 'mixamorigRightHand',
            )
            .toList();
        expect(fingerBones.length, 30);

        expect(
          asset.signerValidation.status,
          IslAssetValidationStatus.pendingReview,
        );
        expect(asset.isEligibleForProductionTranslation, isFalse);

        final diag = decoded['extractionDiagnostics'] as Map<String, dynamic>;
        expect(diag['extractedBoneCount'], 37);
        expect(diag['missingHandFrames']['left_hand'], 0);
        expect(diag['missingHandFrames']['right_hand'], 0);
      },
    );
  });
}
