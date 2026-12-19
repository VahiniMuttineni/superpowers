/// Typed exceptions raised by local sign communication services so controllers
/// can map failures cleanly to `unavailable` vs recoverable `error` states.
class SignCommunicationServiceException implements Exception {
  const SignCommunicationServiceException(
    this.message, {
    this.isUnavailable = false,
  });

  final String message;
  final bool isUnavailable;

  @override
  String toString() => 'SignCommunicationServiceException($message)';
}
