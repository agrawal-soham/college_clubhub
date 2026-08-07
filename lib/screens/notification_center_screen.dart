import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

import '../providers/user_membership_provider.dart';
import '../utils/theme.dart';
import '../widgets/notification_feed_list.dart';

class NotificationCenterScreen extends StatelessWidget {
  const NotificationCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final memberships = context.watch<UserMembershipProvider>();
    final t = context.appTokens;
    final isLight = context.isLightMode;

    return Scaffold(
      backgroundColor: isLight ? t.background : const Color(0xFF0D0D0D),
      appBar: AppBar(
        backgroundColor: isLight ? t.surface : const Color(0xFF111111),
        foregroundColor: isLight ? t.primaryText : Colors.white,
        title: const Text('Notifications'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: user == null
              ? const Center(child: Text('Sign in to view notifications.'))
              : NotificationFeedList(
                  userId: user.uid,
                  clubRoles: memberships.roleByClubId,
                  limit: 40,
                  padding: EdgeInsets.zero,
                  emptyMessage: 'New notifications will appear here.',
                ),
        ),
      ),
    );
  }
}
