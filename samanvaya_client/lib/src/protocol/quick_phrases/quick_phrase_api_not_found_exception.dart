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
import 'package:serverpod_client/serverpod_client.dart' as _isc;

/// Serializable not-found error raised when a phrase does not exist or is not owned by the caller.
abstract class QuickPhraseApiNotFoundException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  QuickPhraseApiNotFoundException._({required this.id});

  factory QuickPhraseApiNotFoundException({required int id}) =
      _QuickPhraseApiNotFoundExceptionImpl;

  factory QuickPhraseApiNotFoundException.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return QuickPhraseApiNotFoundException(id: jsonSerialization['id'] as int);
  }

  /// Identifier of the missing or inaccessible quick phrase.
  int id;

  /// Returns a shallow copy of this [QuickPhraseApiNotFoundException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  QuickPhraseApiNotFoundException copyWith({int? id});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'QuickPhraseApiNotFoundException',
      'id': id,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'QuickPhraseApiNotFoundException',
      'id': id,
    };
  }

  @override
  String toString() {
    return 'QuickPhraseApiNotFoundException(id: $id)';
  }
}

class _QuickPhraseApiNotFoundExceptionImpl
    extends QuickPhraseApiNotFoundException {
  _QuickPhraseApiNotFoundExceptionImpl({required int id}) : super._(id: id);

  /// Returns a shallow copy of this [QuickPhraseApiNotFoundException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  QuickPhraseApiNotFoundException copyWith({int? id}) {
    return QuickPhraseApiNotFoundException(id: id ?? this.id);
  }
}
