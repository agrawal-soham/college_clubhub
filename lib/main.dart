import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'providers/theme_provider.dart';
import 'providers/user_membership_provider.dart';
import 'models/user_model.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';
import 'services/firestore_service.dart';
import 'services/guest_service.dart';
import 'services/membership_service.dart';
import 'services/notification_service.dart';
import 'screens/verify_email_screen.dart';
import 'utils/theme.dart';
import 'firebase_messaging_handler.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  final themeController = ThemeController();
  await themeController.load();
  runApp(ClubHubApp(themeController: themeController));
}

class ClubHubApp extends StatelessWidget {
  const ClubHubApp({super.key, required this.themeController});

  final ThemeController themeController;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthService>(create: (_) => AuthService()),
        Provider<FirestoreService>(create: (_) => FirestoreService()),
        Provider<MembershipService>(create: (_) => MembershipService()),
        ChangeNotifierProvider<GuestService>(create: (_) => GuestService()),
        ChangeNotifierProvider<ThemeController>.value(value: themeController),
      ],
      child: Consumer<ThemeController>(
        builder: (context, theme, _) {
          NotificationService.instance.registerNavigatorKey(navigatorKey);
          return MaterialApp(
            navigatorKey: navigatorKey,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightThemeForGender(theme.gender),
            darkTheme: AppTheme.darkTheme,
            themeMode: theme.themeMode,
            home: const AuthGate(),
          );
        },
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final guestService = context.watch<GuestService>();
    if (guestService.isGuest) {
      return ChangeNotifierProvider<UserMembershipProvider>(
        create: (context) => UserMembershipProvider(
          userId: '',
          membershipService: context.read<MembershipService>(),
          firestoreService: context.read<FirestoreService>(),
        )..refresh(),
        child: const HomeScreen(),
      );
    }

    final authService = context.read<AuthService>();

    return StreamBuilder<User?>(
      stream: authService.userStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFF0D0D0D),
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFFD4A017)),
            ),
          );
        }

        if (snapshot.hasData) {
          final user = snapshot.data!;
          
          if (!user.emailVerified) {
            return const VerifyEmailScreen();
          }

          return SessionGate(user: user);
        }

        return const LoginScreen();
      },
    );
  }
}

class SessionGate extends StatefulWidget {
  final User user;
  const SessionGate({super.key, required this.user});

  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  String? _localSessionId;
  bool _loadingSession = true;

  @override
  void initState() {
    super.initState();
    _loadLocalSession();
  }

  Future<void> _loadLocalSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mounted) {
        setState(() {
          _localSessionId = prefs.getString('session_id');
          _loadingSession = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadingSession = false;
        });
      }
    }
  }

  Future<void> _initializeSession(UserModel profile) async {
    final firestoreService = context.read<FirestoreService>();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (profile.sessionId != null && profile.sessionId!.isNotEmpty) {
        await prefs.setString('session_id', profile.sessionId!);
        if (mounted) {
          setState(() {
            _localSessionId = profile.sessionId;
          });
        }
      } else {
        final newSessionId = '${DateTime.now().microsecondsSinceEpoch}_${Random().nextInt(1000)}';
        await prefs.setString('session_id', newSessionId);
        await firestoreService.saveUser(profile.copyWith(sessionId: newSessionId));
        if (mounted) {
          setState(() {
            _localSessionId = newSessionId;
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _handleMultipleDevicesLogout(AuthService authService) async {
    await authService.signOut();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('You have been logged out because this account was logged in on another device.'),
        backgroundColor: Color(0xFF8B1A1A),
        duration: Duration(seconds: 5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingSession) {
      return const Scaffold(
        backgroundColor: Color(0xFF0D0D0D),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFFD4A017)),
        ),
      );
    }

    final firestoreService = context.read<FirestoreService>();
    final authService = context.read<AuthService>();

    return StreamBuilder<UserModel?>(
      stream: firestoreService.streamUser(widget.user.uid),
      builder: (context, profileSnapshot) {
        final profile = profileSnapshot.data;

        if (profileSnapshot.connectionState == ConnectionState.waiting && profile == null) {
          return const Scaffold(
            backgroundColor: Color(0xFF0D0D0D),
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFFD4A017)),
            ),
          );
        }

        if (profile != null) {
          if (_localSessionId == null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _initializeSession(profile);
            });
            return const Scaffold(
              backgroundColor: Color(0xFF0D0D0D),
              body: Center(
                child: CircularProgressIndicator(color: Color(0xFFD4A017)),
              ),
            );
          }

          if (profile.sessionId != null && profile.sessionId != _localSessionId) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _handleMultipleDevicesLogout(authService);
            });
            return const Scaffold(
              backgroundColor: Color(0xFF0D0D0D),
              body: Center(
                child: CircularProgressIndicator(color: Color(0xFFD4A017)),
              ),
            );
          }
        }

        if (profileSnapshot.hasData) {
          context.read<ThemeController>().setGender(
            profile?.gender ?? 'male',
            persist: false,
          );
          Future.microtask(() => NotificationService.instance.init(widget.user.uid));
        }

        return ChangeNotifierProvider<UserMembershipProvider>(
          create: (context) => UserMembershipProvider(
            userId: widget.user.uid,
            membershipService: context.read<MembershipService>(),
            firestoreService: context.read<FirestoreService>(),
          )..refresh(),
          child: const HomeScreen(),
        );
      },
    );
  }
}
