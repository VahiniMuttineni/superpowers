import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/isl_animation_clip.dart';
import 'sign_communication_exceptions.dart';

/// Parses and loads ISL animation JSON clips (`default_pose.json`,
/// `words/*.json`, `alphabets/*.json`).
class IslAnimationLoader {
  const IslAnimationLoader({this._bundle});

  final AssetBundle? _bundle;

  /// Parses an [IslAnimationClip] directly from a JSON string.
  static IslAnimationClip parseClipJson(String jsonString) {
    try {
      final decoded = jsonDecode(jsonString);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Animation JSON root must be an object.');
      }
      return IslAnimationClip.fromJson(decoded);
    } on FormatException catch (e) {
      throw SignCommunicationServiceException(
        'Invalid ISL animation JSON: ${e.message}',
      );
    }
  }

  /// Returns `true` when [assetPath] exists and parses as valid clip JSON.
  Future<bool> hasAsset(String assetPath) async {
    final targetBundle = _bundle ?? rootBundle;
    try {
      final jsonString = await targetBundle.loadString(assetPath);
      parseClipJson(jsonString);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Loads and parses an animation clip from Flutter's asset bundle.
  Future<IslAnimationClip> loadClip(String assetPath) async {
    final targetBundle = _bundle ?? rootBundle;
    try {
      final jsonString = await targetBundle.loadString(assetPath);
      return parseClipJson(jsonString);
    } on SignCommunicationServiceException {
      rethrow;
    } catch (e) {
      throw SignCommunicationServiceException(
        'Missing or unreadable animation asset "$assetPath": $e',
        isUnavailable: true,
      );
    }
  }
}
