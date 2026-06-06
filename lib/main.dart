import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'providers/theme_provider.dart';
import 'providers/user_membership_provider.dart';
import 'models/user_model.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';
import 'services/firestore_service.dart';
import 'services/membership_service.dart';
import 'services/notification_service.dart';
import 'screens/verify_email_screen.dart';
import 'utils/theme.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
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

          return FutureBuilder<UserModel?>(
            future: context.read<FirestoreService>().getUser(user.uid),
            builder: (context, profileSnapshot) {
              final profile = profileSnapshot.data;
              if (profileSnapshot.hasData || profileSnapshot.connectionState == ConnectionState.done) {
                context.read<ThemeController>().setGender(
                  profile?.gender ?? 'male',
                  persist: false,
                );
                Future.microtask(() => NotificationService.instance.init(user.uid));
              }

              if (profileSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  backgroundColor: Color(0xFF0D0D0D),
                  body: Center(
                    child: CircularProgressIndicator(color: Color(0xFFD4A017)),
                  ),
                );
              }

              return ChangeNotifierProvider<UserMembershipProvider>(
                create: (context) => UserMembershipProvider(
                  userId: user.uid,
                  membershipService: context.read<MembershipService>(),
                  firestoreService: context.read<FirestoreService>(),
                )..refresh(),
                child: const HomeScreen(),
              );
            },
          );
        }

        return const LoginScreen();
      },
    );
  }
}
