import 'announcement_model.dart';
import 'club_member_model.dart';
import 'club_model.dart';
import 'event_model.dart';

class ClubDetailData {
  final Club club;
  final List<ClubMember> members;
  final List<Event> upcomingEvents;
  final List<Event> pastEvents;
  final List<Announcement> notices;

  const ClubDetailData({
    required this.club,
    required this.members,
    required this.upcomingEvents,
    required this.pastEvents,
    required this.notices,
  });
}
