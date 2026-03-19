import 'club_member_model.dart';
import 'club_model.dart';
import 'event_model.dart';

class ClubDetailData {
  final Club club;
  final List<ClubMember> members;
  final List<Event> upcomingEvents;
  final List<Event> pastEvents;

  const ClubDetailData({
    required this.club,
    required this.members,
    required this.upcomingEvents,
    required this.pastEvents,
  });
}
