/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:samanvaya_client/src/protocol/protocol.dart' as _iw536qmh;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import '../preferences/user_preferences.dart' as _ij99xqr0;

/// Result of saving or resetting user preferences with optimistic concurrency.
abstract class UserPreferencesSaveResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  UserPreferencesSaveResult._({
    required this.conflict,
    required this.preferences,
  });

  factory UserPreferencesSaveResult({
    required bool conflict,
    required _ij99xqr0.UserPreferences preferences,
  }) = _UserPreferencesSaveResultImpl;

  factory UserPreferencesSaveResult.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return UserPreferencesSaveResult(
      conflict: _isc.BoolJsonExtension.fromJson(jsonSerialization['conflict']),
      preferences: _iw536qmh.Protocol().deserialize<_ij99xqr0.UserPreferences>(
        jsonSerialization['preferences'],
      ),
    );
  }

  /// True when the save was rejected due to a stale or missing expectedVersion.
  bool conflict;

  /// The persisted row on success, or the latest server row on conflict.
  _ij99xqr0.UserPreferences preferences;

  /// Returns a shallow copy of this [UserPreferencesSaveResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  UserPreferencesSaveResult copyWith({
    bool? conflict,
    _ij99xqr0.UserPreferences? preferences,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'UserPreferencesSaveResult',
      'conflict': conflict,
      'preferences': preferences.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'UserPreferencesSaveResult',
      'conflict': conflict,
      'preferences': preferences.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _UserPreferencesSaveResultImpl extends UserPreferencesSaveResult {
  _UserPreferencesSaveResultImpl({
    required bool conflict,
    required _ij99xqr0.UserPreferences preferences,
  }) : super._(
         conflict: conflict,
         preferences: preferences,
       );

  /// Returns a shallow copy of this [UserPreferencesSaveResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  UserPreferencesSaveResult copyWith({
    bool? conflict,
    _ij99xqr0.UserPreferences? preferences,
  }) {
    return UserPreferencesSaveResult(
      conflict: conflict ?? this.conflict,
      preferences: preferences ?? this.preferences.copyWith(),
    );
  }
}
