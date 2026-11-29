import 'package:material_ui/material_ui.dart';

/// Root messenger key so services that outlive a single page (the audio
/// handler, background loaders) can surface a short notice to the listener.
final GlobalKey<ScaffoldMessengerState> appScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

/// Shows a transient playback notice at the bottom of the app.
///
/// Safe to call before the first frame: if no messenger is mounted yet the
/// notice is dropped instead of throwing from a background code path.
void showPlaybackNotice(String message) {
  final messenger = appScaffoldMessengerKey.currentState;
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
}
