import 'package:adhimedsdeliveryboy/main.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class FirebaseNotification {
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  Future<void> init() async {
    await _firebaseMessaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    final fCMToken = await _firebaseMessaging.getToken();
    print("token:$fCMToken");
    initPushNotifications();
  }

  void handleNotificationMessage(RemoteMessage? message) {
    if (message == null) return;

    navigatorKey.currentState?.pushNamed("/home");
  }

  Future initPushNotifications() async {
    FirebaseMessaging.instance
        .getInitialMessage()
        .then(handleNotificationMessage);

    FirebaseMessaging.onMessage.listen(handleNotificationMessage);

    FirebaseMessaging.onMessageOpenedApp.listen(handleNotificationMessage);
  }
}
