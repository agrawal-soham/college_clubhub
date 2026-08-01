import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

// Note: iOS Push Notifications and Background Modes (Remote Notifications)
// must be enabled in Xcode and an APNs key must be uploaded to Firebase Console.

import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

import '../models/club_model.dart';
import '../providers/user_membership_provider.dart';
import '../screens/club_settings_screen.dart';
import 'firestore_service.dart';
import 'membership_service.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  final ValueNotifier<int?> homeTabIndexNotifier = ValueNotifier<int?>(null);

  /// Broadcast channel for the "currently interviewing" live banner.
  /// Value is a map: { interviewId, candidateName, panelId, panelName, clubName }
  /// or null when no one is being interviewed.
  final ValueNotifier<Map<String, String>?> liveInterviewNotifier =
      ValueNotifier<Map<String, String>?>(null);

  GlobalKey<NavigatorState>? _navigatorKey;
  String? _currentUid;
  bool _initialized = false;

  static const String _allUsersTopic = 'app_all_users';
  static const AndroidNotificationChannel _androidChannel =
      AndroidNotificationChannel(
    'clubhub_notifications',
    'ClubHub Notifications',
    description: 'ClubHub heads-up notifications',
    importance: Importance.high,
  );

  void registerNavigatorKey(GlobalKey<NavigatorState> navigatorKey) {
    _navigatorKey = navigatorKey;
  }

  bool get _isMobilePlatform {
    return !kIsWeb && defaultTargetPlatform != TargetPlatform.windows;
  }

  Future<void> init(String uid) async {
    if (!_isMobilePlatform) {
      return;
    }

    if (_initialized && _currentUid == uid) {
      return;
    }

    _initialized = true;
    _currentUid = uid;

    await _initializeLocalNotifications();

    await _requestPermissions();
    await _saveTokenIfAvailable(uid);
    await _messaging.subscribeToTopic(_allUsersTopic);

    _messaging.onTokenRefresh.listen((token) {
      if (token.isNotEmpty) {
        _saveToken(uid, token);
      }
    });

    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _handleMessageOpen(message);
    });

    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      _handleMessageOpen(initialMessage);
    }
  }

  Future<void> _initializeLocalNotifications() async {
    const initializationSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );

    await _localNotifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null) {
          try {
            final parts = payload.split('|');
            if (parts.length >= 2) {
              handleTapNavigation(
                _navigatorKey!.currentState!.context,
                {'screen': parts[0], 'clubId': parts[1]},
              );
            }
          } catch (_) {}
        }
      },
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_androidChannel);
  }

  Future<void> _requestPermissions() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      return;
    }
  }

  Future<void> _saveTokenIfAvailable(String uid) async {
    final token = await _messaging.getToken();
    if (token != null && token.isNotEmpty) {
      await _saveToken(uid, token);
    }
  }

  Future<void> _saveToken(String uid, String token) async {
    await _firestore.collection('users').doc(uid).set(
      {'fcmToken': token},
      SetOptions(merge: true),
    );
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final notification = message.notification;
    final data = message.data;

    // Handle interview live data-only messages (no notification payload)
    if (data['screen'] == 'interview_live') {
      liveInterviewNotifier.value = {
        'interviewId': data['interviewId'] ?? '',
        'candidateName': data['candidateName'] ?? '',
        'panelId': data['panelId'] ?? '',
        'panelName': data['panelName'] ?? '',
        'clubName': data['clubName'] ?? '',
      };
      return;
    }

    if (notification == null) {
      return;
    }

    final title = notification.title ?? 'ClubHub Update';
    final body = notification.body ?? '';

    await _localNotifications.show(
      notification.hashCode,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _androidChannel.id,
          _androidChannel.name,
          channelDescription: _androidChannel.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(presentAlert: true),
      ),
      payload: '${data['screen'] ?? ''}|${data['clubId'] ?? data['interviewId'] ?? ''}',
    );
  }

  void _handleMessageOpen(RemoteMessage message) {
    final data = message.data;
    if (data.isEmpty) {
      return;
    }

    final context = _navigatorKey?.currentState?.context;
    if (context == null) {
      return;
    }

    handleTapNavigation(context, data);
  }

  Future<void> subscribeToClub(String clubId, {bool isExecutive = false}) async {
    if (!_isMobilePlatform) {
      return;
    }

    final memberTopic = 'club_${clubId}_members';
    await _messaging.subscribeToTopic(memberTopic);

    if (isExecutive) {
      final executiveTopic = 'club_${clubId}_executives';
      await _messaging.subscribeToTopic(executiveTopic);
    }
  }

  Future<void> unsubscribeFromClub(String clubId) async {
    if (!_isMobilePlatform) {
      return;
    }

    await _messaging.unsubscribeFromTopic('club_${clubId}_members');
    await _messaging.unsubscribeFromTopic('club_${clubId}_executives');
  }

  Future<void> syncTopics(
    Map<String, String> oldRoles,
    Map<String, String> newRoles,
  ) async {
    if (!_isMobilePlatform) {
      return;
    }

    final oldClubIds = oldRoles.keys.toSet();
    final newClubIds = newRoles.keys.toSet();

    final addedClubs = newClubIds.difference(oldClubIds);
    final removedClubs = oldClubIds.difference(newClubIds);
    final updatedClubs = newClubIds.intersection(oldClubIds);

    for (final clubId in addedClubs) {
      await subscribeToClub(clubId, isExecutive: newRoles[clubId]?.toLowerCase() == 'executive');
    }

    for (final clubId in removedClubs) {
      await unsubscribeFromClub(clubId);
    }

    for (final clubId in updatedClubs) {
      final oldRole = oldRoles[clubId]?.toLowerCase();
      final newRole = newRoles[clubId]?.toLowerCase();
      if (oldRole != newRole) {
        if (newRole == 'executive') {
          await subscribeToClub(clubId, isExecutive: true);
        } else if (newRole == 'member') {
          await subscribeToClub(clubId, isExecutive: false);
          await _messaging.unsubscribeFromTopic('club_${clubId}_executives');
        }
      }
    }
  }

  Future<void> signOut() async {
    if (!_isMobilePlatform) {
      return;
    }

    await _messaging.deleteToken();
  }

  void handleTapNavigation(BuildContext context, Map<String, dynamic> data) {
    final screen = data['screen']?.toString();
    final clubId = data['clubId']?.toString();

    if (screen == 'notices') {
      homeTabIndexNotifier.value = 3;
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }

    if (screen == 'events') {
      homeTabIndexNotifier.value = 2;
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }

    if (screen == 'club_settings' && clubId != null && clubId.isNotEmpty) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => _ClubSettingsLoader(clubId: clubId),
        ),
      );
    }

    // When a candidate taps an "interview call" notification, go to events tab.
    // The InterviewDetailScreen is accessed from within the events list.
    if (screen == 'interview_call' || screen == 'interview') {
      homeTabIndexNotifier.value = 2;
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }
  }
}

class _ClubSettingsLoader extends StatelessWidget {
  const _ClubSettingsLoader({required this.clubId});

  final String clubId;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: FirebaseFirestore.instance.collection('clubs').doc(clubId).get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFF0D0D0D),
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFFD4A017)),
            ),
          );
        }

        final data = snapshot.data?.data();
        if (data == null) {
          return const Scaffold(
            backgroundColor: Color(0xFF0D0D0D),
            body: Center(
              child: Text('Club not found.', style: TextStyle(color: Colors.white)),
            ),
          );
        }

        final club = Club.fromFirestore(data, clubId);
        Widget screen = ClubSettingsScreen(clubId: clubId, initialClub: club);

        try {
          context.read<UserMembershipProvider>();
        } catch (_) {
          screen = ChangeNotifierProvider<UserMembershipProvider>(
            create: (_) => UserMembershipProvider(
              userId: uid,
              membershipService: MembershipService(),
              firestoreService: FirestoreService(),
            )..refresh(),
            child: screen,
          );
        }

        return screen;
      },
    );
  }
}
