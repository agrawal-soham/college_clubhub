import 'announcement_model.dart';
import 'club_model.dart';
import 'event_model.dart';

class HomeData {
  final List<Club> joinedClubs;
  final List<Event> upcomingEvents;
  final List<Announcement> announcements;

  const HomeData({
    required this.joinedClubs,
    required this.upcomingEvents,
    required this.announcements,
  });
}
