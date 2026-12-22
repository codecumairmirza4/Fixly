import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';

/// Debug builds started with --dart-define=FIXLY_EMULATOR=true use local data.
const useFirebaseEmulator =
    kDebugMode && bool.fromEnvironment('FIXLY_EMULATOR');

Future<void> setUpFirebase() async {
  final live = DefaultFirebaseOptions.currentPlatform;
  if (!useFirebaseEmulator) {
    await Firebase.initializeApp(options: live);
    return;
  }
  // The demo project and unusable key keep a failed setup away from live data.
  final app = await Firebase.initializeApp(
    options: live.copyWith(
      apiKey: 'A${'0' * 38}',
      projectId: 'demo-fixly',
      storageBucket: 'demo-fixly.appspot.com',
    ),
  );
  if (app.options.projectId != 'demo-fixly') {
    throw StateError('Emulator mode opened ${app.options.projectId}');
  }
  await FirebaseAuth.instance.useAuthEmulator('127.0.0.1', 9099);
  FirebaseFirestore.instance.useFirestoreEmulator('127.0.0.1', 8080);
}
