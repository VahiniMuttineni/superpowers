/// Local text-to-speech contract for Deaf & Sign Communication output
/// (Section 6.2 of `docs/api_contracts.md`).
abstract interface class CommunicationTtsService {
  Future<void> speak(String text, {String? locale});

  Future<void> stop();
}
