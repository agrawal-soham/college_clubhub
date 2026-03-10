# college_clubhub

A new Flutter project.
A college connect app

Push into backend/firebase-services ---> 2
Report: Integration Status & Remaining Flaws
Overall Status: ❌ Integration is NOT complete - significant issues remain despite good progress.

Critical Flaws
1. Async/Await Method Signature Issues 🔴
Files: login_screen.dart, register_screen.dart

Both _handleLogin() and _handleRegister() are declared as void but use await:
    void _handleLogin() {  // ❌ Wrong!
      ...
      final user = await AuthService().signIn(email, password);  // await in non-async method
    }
Impact: This will cause compilation errors. Methods must be async void or Future<void> to use await.

2. No User State Management 🔴
Files: main.dart, login_screen.dart, home_screen.dart

Problem: After login, the user's UID is not passed to HomeScreen
AuthService has userStream property for auth state, but it's never used
main.dart always boots to LoginScreen, even if user is already logged in
HomeScreen has no way to get current user's UID to call FirestoreService.getUser() or getUserClubs()

Missing Pattern:
    // ❌ Missing: StreamBuilder in main.dart to check auth state
    StreamBuilder<User?>(
      stream: AuthService().userStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.active) {
          final user = snapshot.data;
          return user != null ? HomeScreen() : LoginScreen();
        }
        return LoadingScreen();
      },
    )
3. Screens Still Hardcoded - Services Never Called 🔴
Files: home_screen.dart, club_screen.dart

_events, _clubs, _allClubs are still hardcoded lists
FirestoreService methods are implemented but NEVER CALLED from any screen:
getUpcomingEvents() - never called
getUserClubs() - never called
getAllClubs() - never called
getEventsByCategory() - never called
Current Flow:

    Screens → Hardcoded Data → UI  ❌

    Expected Flow**:

Screens → FirestoreService → Firestore → UI ✅

    **Missing Pattern**: No `FutureBuilder` or `StreamBuilder` to fetch data:
    ```dart
    // ❌ Missing: FutureBuilder to fetch events
    FutureBuilder<List<Event>>(
      future: FirestoreService().getUpcomingEvents(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return LoadingWidget();
        }
        return ListView(children: snapshot.data!.map(...).toList());
      },
    )
4. No Error Handling in Async Operations 🟡
Files: login_screen.dart, register_screen.dart

No try-catch around AuthService calls
Network errors will crash the app
User gets generic "Invalid email or password" even for network failures
5. Incomplete Screens 🟡
Files: club_list_screen.dart, club_detail_screen.dart

Both are empty stubs with placeholder text
Not integrated with navigation or data flow
No idea how these will consume club data

6. No Navigation to Register from Login 🟡
Files: login_screen.dart

Register button likely exists in UI but code shows import:
Suggest adding navigation on "Don't have an account?" button
7. Missing Firestore Timestamp Handling 🟡
File: auth_service.dart

The joinedAt uses FieldValue.serverTimestamp() but FieldValue class is not imported:
   'joinedAt': FieldValue.serverTimestamp(),  // ❌ FieldValue not imported
Should be:
   import 'package:cloud_firestore/cloud_firestore.dart';

Next Steps to Complete Integration
Fix async signatures → Change void _handleLogin() to Future<void> _handleLogin() and async
Add StreamBuilder in main.dart → Gate screens based on auth state
Pass user data → Use Navigator with arguments or Provider/GetX for state
Replace hardcoded lists → Wrap screens with FutureBuilder/StreamBuilder + FirestoreService calls
Add try-catch to auth → Handle network/validation errors gracefully
Complete stub screens → Implement club_list_screen and club_detail_screen
Fix imports → Add missing FieldValue import in auth_service.dart