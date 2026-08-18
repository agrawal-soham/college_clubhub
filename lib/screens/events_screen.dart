import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../models/event_model.dart';
import '../models/club_model.dart';
import '../providers/user_membership_provider.dart';
import '../services/firestore_service.dart';
import '../utils/app_formatters.dart';
import '../utils/theme.dart';
import 'event_form_screen.dart';
import 'event_detail_screen.dart';
import 'interview_detail_screen.dart';
import '../widgets/glass_card.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  bool _isCalendarView = false;
  String _selectedCategory = 'All';
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay = DateTime.now();
  bool _liveExpanded = true;
  bool _upcomingExpanded = true;
  bool _pastExpanded = true;

  late Stream<List<Event>> _eventsStream;
  late Future<List<Club>> _userClubsFuture;

  final List<String> _categories = [
    'All',
    'Technical',
    'Cultural',
    'Student Welfare',
    'Others',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    _eventsStream = _firestoreService.streamAllEvents();
    final memberships = context.read<UserMembershipProvider>();
    _userClubsFuture = _firestoreService.getUserClubs(memberships.userId);
  }

  Future<void> _refresh() async {
    setState(() {
      _loadData();
    });
  }

  Future<void> _openEventForm(BuildContext context) async {
    final memberships = context.read<UserMembershipProvider>();
    final clubs = await _userClubsFuture;
    final execClubs = clubs
        .where(
          (c) =>
              c.role.toLowerCase() == 'executive' ||
              c.role.toLowerCase() == 'member',
        )
        .toList();

    if (execClubs.isEmpty) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You must be an executive of a club to create events.'),
          backgroundColor: Color(0xFF8B1A1A),
        ),
      );
      return;
    }

    if (!context.mounted) return;

    final t = context.appTokens;
    final isLight = context.isLightMode;

    final selectedClub = await showModalBottomSheet<Club>(
      context: context,
      backgroundColor: isLight ? t.surface : const Color(0xFF151515),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isLight ? t.border : Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Choose Club for Event',
                style: TextStyle(
                  color: isLight ? t.primaryText : Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: execClubs.length,
                  separatorBuilder: (context, index) => Divider(
                    height: 1,
                    color: isLight ? t.border : Colors.white.withOpacity(0.08),
                  ),
                  itemBuilder: (context, index) {
                    final club = execClubs[index];
                    return ListTile(
                      title: Text(
                        club.name,
                        style: TextStyle(
                          color: isLight ? t.primaryText : Colors.white,
                        ),
                      ),
                      onTap: () => Navigator.pop(context, club),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );

    if (selectedClub == null || !context.mounted) return;

    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider<UserMembershipProvider>.value(
          value: memberships,
          child: EventFormScreen(
            clubId: selectedClub.id,
            clubName: selectedClub.name,
          ),
        ),
      ),
    );

    if (result != null) {
      _refresh();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result == 'created' ? 'Event created.' : 'Event changed.',
            ),
            backgroundColor: const Color(0xFF1F1F1F),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return StreamBuilder<List<Event>>(
      stream: _eventsStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return Center(
            child: CircularProgressIndicator(
              color: isLight ? t.accent : const Color(0xFFD4A017),
            ),
          );
        }

        var events = snapshot.data ?? <Event>[];

        if (_selectedCategory != 'All') {
          events = events.where((e) => e.tag == _selectedCategory).toList();
        }

        final memberships = context.watch<UserMembershipProvider>();
        final hasExecRoles = memberships.roleByClubId.values.any(
          (r) => r.toLowerCase() == 'executive' || r.toLowerCase() == 'member',
        );

        return SafeArea(
          child: Column(
            children: [
              _buildHeader(hasExecRoles),
              _buildToggleAndFilters(),
              Expanded(
                child: RefreshIndicator(
                  color: isLight ? t.accent : const Color(0xFFD4A017),
                  onRefresh: _refresh,
                  child: _isCalendarView
                      ? _buildCalendarView(events)
                      : _buildListView(events),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(bool hasExecRoles) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Events',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: isLight ? t.primaryText : Colors.white,
            ),
          ),
          if (hasExecRoles)
            IconButton(
              onPressed: () => _openEventForm(context),
              icon: Icon(
                Icons.add_circle_outline,
                color: isLight ? t.accent : const Color(0xFFD4A017),
              ),
              tooltip: 'Add Event',
            ),
        ],
      ),
    );
  }

  Widget _buildToggleAndFilters() {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            decoration: BoxDecoration(
              color: isLight ? t.subtle : const Color(0xFF1F1F1F),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _isCalendarView = false),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: !_isCalendarView
                            ? (isLight ? t.accent : const Color(0xFFD4A017))
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'List View',
                        style: TextStyle(
                          color: !_isCalendarView
                              ? (isLight ? Colors.white : Colors.black)
                              : (isLight ? t.primaryText : Colors.white),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _isCalendarView = true),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: _isCalendarView
                            ? (isLight ? t.accent : const Color(0xFFD4A017))
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'Calendar View',
                        style: TextStyle(
                          color: _isCalendarView
                              ? (isLight ? Colors.white : Colors.black)
                              : (isLight ? t.primaryText : Colors.white),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: _categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final category = _categories[index];
              final isSelected = _selectedCategory == category;
              return ChoiceChip(
                label: Text(category),
                selected: isSelected,
                selectedColor: isLight ? t.accent : const Color(0xFFD4A017),
                backgroundColor: isLight ? t.subtle : const Color(0xFF1F1F1F),
                side: BorderSide(
                  color: isSelected
                      ? Colors.transparent
                      : (isLight ? t.border : Colors.white.withOpacity(0.08)),
                ),
                labelStyle: TextStyle(
                  color: isSelected
                      ? (isLight ? Colors.white : Colors.black)
                      : (isLight ? t.primaryText : Colors.white),
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
                onSelected: (selected) {
                  if (selected) {
                    setState(() => _selectedCategory = category);
                  }
                },
              );
            },
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildCalendarView(List<Event> events) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    final Map<DateTime, List<Event>> eventsByDay = {};
    for (var event in events) {
      final date = DateTime(event.date.year, event.date.month, event.date.day);
      if (eventsByDay[date] == null) {
        eventsByDay[date] = [];
      }
      eventsByDay[date]!.add(event);
    }

    final selectedDayEvents = _selectedDay == null
        ? <Event>[]
        : (eventsByDay[DateTime(
                _selectedDay!.year,
                _selectedDay!.month,
                _selectedDay!.day,
              )] ??
              <Event>[]);

    return Column(
      children: [
        TableCalendar(
          firstDay: DateTime.utc(2020, 10, 16),
          lastDay: DateTime.utc(2030, 3, 14),
          focusedDay: _focusedDay,
          selectedDayPredicate: (day) {
            return isSameDay(_selectedDay, day);
          },
          onDaySelected: (selectedDay, focusedDay) {
            setState(() {
              _selectedDay = selectedDay;
              _focusedDay = focusedDay;
            });
          },
          eventLoader: (day) {
            return eventsByDay[DateTime(day.year, day.month, day.day)] ?? [];
          },
          calendarStyle: CalendarStyle(
            markerDecoration: BoxDecoration(
              color: isLight ? t.accent : const Color(0xFFD4A017),
              shape: BoxShape.circle,
            ),
            selectedDecoration: BoxDecoration(
              color: isLight ? t.accent : const Color(0xFFD4A017),
              shape: BoxShape.circle,
            ),
            selectedTextStyle: TextStyle(
              color: isLight ? Colors.white : Colors.black,
            ),
            todayDecoration: BoxDecoration(
              color: (isLight ? t.accent : const Color(0xFFD4A017)).withOpacity(
                0.3,
              ),
              shape: BoxShape.circle,
            ),
            defaultTextStyle: TextStyle(
              color: isLight ? t.primaryText : Colors.white,
            ),
            weekendTextStyle: TextStyle(
              color: isLight ? t.primaryText : Colors.white,
            ),
            outsideTextStyle: TextStyle(
              color: (isLight ? t.primaryText : Colors.white).withOpacity(0.3),
            ),
          ),
          headerStyle: HeaderStyle(
            formatButtonVisible: false,
            titleCentered: true,
            titleTextStyle: TextStyle(
              color: isLight ? t.primaryText : Colors.white,
              fontSize: 16,
            ),
            leftChevronIcon: Icon(
              Icons.chevron_left,
              color: isLight ? t.primaryText : Colors.white,
            ),
            rightChevronIcon: Icon(
              Icons.chevron_right,
              color: isLight ? t.primaryText : Colors.white,
            ),
          ),
          daysOfWeekStyle: DaysOfWeekStyle(
            weekdayStyle: TextStyle(
              color: isLight ? t.secondaryText : Colors.white,
            ),
            weekendStyle: TextStyle(
              color: isLight ? t.secondaryText : Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: selectedDayEvents.isEmpty
              ? _buildEmptyState('No events on this day.')
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  itemCount: selectedDayEvents.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) =>
                      _buildEventCard(selectedDayEvents[index]),
                ),
        ),
      ],
    );
  }

  Widget _buildListView(List<Event> events) {
    final liveEvents = events
        .where(
          (e) => e.type == EventType.interview && e.status == EventStatus.live,
        )
        .toList();
    final upcomingEvents = events
        .where(
          (e) => !e.isPast && !liveEvents.contains(e),
        )
        .toList();
    final pastEvents = events
        .where(
          (e) => e.isPast && !liveEvents.contains(e),
        )
        .toList();

    upcomingEvents.sort((a, b) => a.date.compareTo(b.date));

    // Sort past events: descending by date
    pastEvents.sort((a, b) {
      return b.date.compareTo(a.date);
    });

    final listItems = <Widget>[];

    if (liveEvents.isNotEmpty) {
      listItems.add(
        _buildSectionHeader(
          'Live Interviews',
          liveEvents.length,
          _liveExpanded,
          () => setState(() => _liveExpanded = !_liveExpanded),
        ),
      );

      if (_liveExpanded) {
        for (final event in liveEvents) {
          listItems.add(_buildEventCard(event));
          listItems.add(const SizedBox(height: 12));
        }
        if (listItems.isNotEmpty) {
          listItems.removeLast();
        }
      }

      listItems.add(const SizedBox(height: 20));
    }

    // Upcoming Section Header
    listItems.add(
      _buildSectionHeader(
        'Upcoming Events',
        upcomingEvents.length,
        _upcomingExpanded,
        () => setState(() => _upcomingExpanded = !_upcomingExpanded),
      ),
    );

    // Upcoming Events Cards
    if (_upcomingExpanded) {
      if (upcomingEvents.isEmpty) {
        listItems.add(_buildSectionEmptyState('No upcoming events.'));
      } else {
        for (var event in upcomingEvents) {
          listItems.add(_buildEventCard(event));
          listItems.add(const SizedBox(height: 12));
        }
        if (listItems.isNotEmpty) listItems.removeLast();
      }
    }

    listItems.add(const SizedBox(height: 20));

    // Past Section Header
    listItems.add(
      _buildSectionHeader(
        'Past Events',
        pastEvents.length,
        _pastExpanded,
        () => setState(() => _pastExpanded = !_pastExpanded),
      ),
    );

    // Past Events Cards
    if (_pastExpanded) {
      if (pastEvents.isEmpty) {
        listItems.add(_buildSectionEmptyState('No past events.'));
      } else {
        for (var event in pastEvents) {
          listItems.add(_buildEventCard(event));
          listItems.add(const SizedBox(height: 12));
        }
        if (listItems.isNotEmpty) listItems.removeLast();
      }
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      itemCount: listItems.length,
      itemBuilder: (context, index) => listItems[index],
    );
  }

  Widget _buildSectionHeader(
    String title,
    int count,
    bool isExpanded,
    VoidCallback onTap,
  ) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                if (title == 'Live Interviews') ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF5350).withOpacity(0.14),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0xFFEF5350)),
                    ),
                    child: Text(
                      'LIVE',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: isLight
                            ? const Color(0xFFB71C1C)
                            : const Color(0xFFFF8A80),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isLight ? t.primaryText : Colors.white,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: isLight ? t.subtle : const Color(0xFF1F1F1F),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isLight
                          ? t.border
                          : Colors.white.withOpacity(0.08),
                    ),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isLight
                          ? t.secondaryText
                          : Colors.white.withOpacity(0.6),
                    ),
                  ),
                ),
              ],
            ),
            AnimatedRotation(
              turns: isExpanded ? 0.0 : -0.25,
              duration: const Duration(milliseconds: 200),
              child: Icon(
                Icons.keyboard_arrow_down,
                color: isLight
                    ? t.secondaryText
                    : Colors.white.withOpacity(0.6),
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionEmptyState(String message) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: BoxDecoration(
        color: isLight ? t.surface : const Color(0xFF171717),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isLight ? t.border : Colors.white.withOpacity(0.06),
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        message,
        style: TextStyle(
          fontSize: 13,
          color: isLight ? t.secondaryText : Colors.white.withOpacity(0.5),
        ),
      ),
    );
  }

  Widget _buildEventCard(Event event) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    final isLive = event.status == EventStatus.live;

    return GestureDetector(
      onTap: () {
        final targetScreen = event.type == EventType.interview
            ? InterviewDetailScreen(event: event)
            : EventDetailScreen(event: event);

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                ChangeNotifierProvider<UserMembershipProvider>.value(
                  value: context.read<UserMembershipProvider>(),
                  child: targetScreen,
                ),
          ),
        );
      },
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        border: isLive
            ? Border.all(
                color: const Color(0xFFEF5350).withOpacity(0.7),
                width: 1.5,
              )
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: isLive
                            ? const Color(0xFFEF5350).withOpacity(0.15)
                            : (isLight
                                  ? const Color(0xFFFDF3D7)
                                  : event.accentColor.withOpacity(0.2)),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isLive
                              ? const Color(0xFFEF5350)
                              : (isLight
                                    ? t.border
                                    : event.accentColor.withOpacity(0.5)),
                        ),
                      ),
                      child: Icon(
                        event.type == EventType.interview
                            ? Icons.groups_outlined
                            : Icons.event_outlined,
                        color: isLive
                            ? const Color(0xFFEF5350)
                            : (isLight ? t.accent : const Color(0xFFD4A017)),
                        size: 22,
                      ),
                    ),
                    if (isLive)
                      Positioned(
                        top: -3,
                        right: -3,
                        child:
                            Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEF5350),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xFF0D0D0D),
                                      width: 2,
                                    ),
                                  ),
                                )
                                .animate(onPlay: (c) => c.repeat())
                                .fadeIn(duration: 500.ms)
                                .then()
                                .fadeOut(duration: 500.ms),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              event.title,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: isLight ? t.primaryText : Colors.white,
                              ),
                            ),
                          ),
                          if (isLive) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFFEF5350,
                                ).withOpacity(0.18),
                                border: Border.all(
                                  color: const Color(0xFFEF5350),
                                  width: 1,
                                ),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                        width: 7,
                                        height: 7,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFEF5350),
                                          shape: BoxShape.circle,
                                        ),
                                      )
                                      .animate(onPlay: (c) => c.repeat())
                                      .fadeIn(duration: 600.ms)
                                      .then()
                                      .fadeOut(duration: 600.ms),
                                  const SizedBox(width: 4),
                                  const Text(
                                    'LIVE',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFEF5350),
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            event.clubName,
                            style: TextStyle(
                              fontSize: 12,
                              color: isLight
                                  ? t.secondaryText
                                  : Colors.white.withOpacity(0.7),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isLight
                                  ? const Color(0xFFFDF3D7)
                                  : const Color(0xFFD4A017).withOpacity(0.2),
                              border: Border.all(
                                color: isLight
                                    ? t.accent
                                    : const Color(0xFFD4A017),
                              ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              event.tag,
                              style: TextStyle(
                                fontSize: 10,
                                color: isLight
                                    ? const Color(0xFF8A6910)
                                    : const Color(0xFFD4A017),
                              ),
                            ),
                          ),
                          if (event.type == EventType.interview) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1A2A6B).withOpacity(0.3),
                                border: Border.all(
                                  color: const Color(0xFF64B5F6),
                                ),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'Interview',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Color(0xFF64B5F6),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(
                  Icons.calendar_today,
                  size: 14,
                  color: isLight
                      ? t.secondaryText
                      : Colors.white.withOpacity(0.5),
                ),
                const SizedBox(width: 6),
                Text(
                  formatShortDate(event.date),
                  style: TextStyle(
                    fontSize: 12,
                    color: isLight
                        ? t.secondaryText
                        : Colors.white.withOpacity(0.7),
                  ),
                ),
                const SizedBox(width: 16),
                Icon(
                  Icons.access_time,
                  size: 14,
                  color: isLight
                      ? t.secondaryText
                      : Colors.white.withOpacity(0.5),
                ),
                const SizedBox(width: 6),
                Text(
                  formatTime(event.date),
                  style: TextStyle(
                    fontSize: 12,
                    color: isLight
                        ? t.secondaryText
                        : Colors.white.withOpacity(0.7),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 14,
                  color: isLight
                      ? t.secondaryText
                      : Colors.white.withOpacity(0.5),
                ),
                const SizedBox(width: 6),
                Text(
                  event.venue,
                  style: TextStyle(
                    fontSize: 12,
                    color: isLight
                        ? t.secondaryText
                        : Colors.white.withOpacity(0.7),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.event_busy_outlined,
            size: 48,
            color: isLight ? t.accent : const Color(0xFFD4A017),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              fontSize: 14,
              color: isLight ? t.secondaryText : Colors.white.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }
}
