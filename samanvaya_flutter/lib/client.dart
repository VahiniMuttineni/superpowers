import 'package:samanvaya_client/samanvaya_client.dart';
import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';
import 'package:serverpod_flutter/serverpod_flutter.dart';

// When you are running the app on a physical device, you need to set the
// server URL to the IP address of your computer. You can find the IP
// address by running `ipconfig` on Windows or `ifconfig` on Mac/Linux.
//
// You can set the variable when running or building your app like this:
// E.g. `flutter run --dart-define=SERVER_URL=https://api.example.com/`.
//
// Otherwise, the server URL is fetched from the assets/config.json file or
// defaults to http://$localhost:8080/ if not found.
final serverUrl = getServerUrl();

/// Sets up a global client object that can be used to talk to the server from
/// anywhere in our app. The client is generated from your server code
/// and is set up to connect to a Serverpod running on a local server on
/// the default port. You will need to modify this to connect to staging or
/// production servers.
/// In a larger app, you may want to use the dependency injection of your choice
/// instead of using a global client object. This is just a simple example.
late final Client client;

/// Future representing the background validation/refresh of a session restored
/// from secure storage during [initializeClient].
Future<bool>? authValidationFuture;

Future<bool> _validateRestoredSession() async {
  try {
    return await client.auth.validateAuthentication(
      timeout: const Duration(seconds: 2),
    );
  } catch (_) {
    // Offline or timeout: keep the restored session intact without signing out.
    return false;
  }
}

Future<void> initializeClient() async {
  client = Client(await serverUrl)
    ..connectivityMonitor = FlutterConnectivityMonitor()
    ..authSessionManager = FlutterAuthSessionManager();
  // Await local storage restore before rendering so returning users reuse their
  // existing authenticated session immediately and never create duplicate
  // anonymous accounts on browser refresh.
  await client.auth.restore();
  authValidationFuture = _validateRestoredSession();
}
