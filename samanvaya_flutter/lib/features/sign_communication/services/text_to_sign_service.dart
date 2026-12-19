import '../models/sign_token.dart';

/// Offline text-to-ISL gloss sequence conversion contract (Section 6.4 of
/// `docs/api_contracts.md`).
abstract interface class TextToSignService {
  List<String> get supportedVocabulary;

  SignSequenceResult convert(String text, {String? locale});
}
