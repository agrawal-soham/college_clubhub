class Event {
  final String id;
  final String title;
  final String emoji;
  final String clubId;
  final String clubName;
  final DateTime date;
  final String venue;

  Event({
    required this.id,
    required this.title,
    required this.emoji,
    required this.clubId,
    required this.clubName,
    required this.date,
    required this.venue,
  });

  factory Event.fromFirestore(Map<String, dynamic> data, String id) {
    return Event(
      id: id,
      title: data['title'] ?? '',
      emoji: data['emoji'] ?? '',
      clubId: data['clubId'] ?? '',
      clubName: data['clubName'] ?? '',
      date: (data['date']).toDate(),
      venue: data['venue'] ?? '',
    );
  }
}