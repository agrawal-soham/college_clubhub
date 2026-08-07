import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/announcement_model.dart';
import '../models/requests/create_announcement_request.dart';
import '../providers/user_membership_provider.dart';
import '../services/firestore_service.dart';
import '../utils/app_formatters.dart';
import '../utils/theme.dart';

enum _FeedShowMode { forever, until }

class AnnouncementFormScreen extends StatefulWidget {
  const AnnouncementFormScreen({
    super.key,
    required this.clubId,
    required this.clubName,

    this.existingAnnouncement,
  });

  final String clubId;
  final String clubName;

  final Announcement? existingAnnouncement;

  bool get isEditMode => existingAnnouncement != null;

  @override
  State<AnnouncementFormScreen> createState() => _AnnouncementFormScreenState();
}

class _AnnouncementFormScreenState extends State<AnnouncementFormScreen> {
  static const List<Color> _presetColors = <Color>[
    Color(0xFFD4A017),
    Color(0xFF8B1A1A),
    Color(0xFF1A2A6B),
    Color(0xFF1A6B1A),
    Color(0xFF8B5E3C),
  ];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _messageController = TextEditingController();
  final TextEditingController _topicController = TextEditingController();
  final TextEditingController _linkController = TextEditingController();
  final TextEditingController _scannerController = TextEditingController();
  final TextEditingController _tagController = TextEditingController();
  final FirestoreService _firestoreService = FirestoreService();

  late Color _selectedColor;
  bool _isSaving = false;
  String? _errorText;
  bool _didScheduleUnauthorizedPop = false;
  AnnouncementVisibility _visibility = AnnouncementVisibility.allUsers;
  _FeedShowMode _feedShowMode = _FeedShowMode.forever;
  DateTime? _feedLastVisibleDay;

  User? get _currentUser => FirebaseAuth.instance.currentUser;

  static DateTime _endOfLocalCalendarDay(DateTime day) {
    return DateTime(day.year, day.month, day.day, 23, 59, 59, 999);
  }

  @override
  void initState() {
    super.initState();
    final existingAnnouncement = widget.existingAnnouncement;
    _messageController.text = existingAnnouncement?.message ?? '';
    _topicController.text = existingAnnouncement?.topic ?? '';
    _linkController.text = existingAnnouncement?.link ?? '';
    _scannerController.text = existingAnnouncement?.scanner ?? '';
    _tagController.text = existingAnnouncement?.tag ?? '';
    _selectedColor = existingAnnouncement?.tagColor ?? _presetColors.first;
    _visibility =
        existingAnnouncement?.visibility ?? AnnouncementVisibility.allUsers;
    final until = existingAnnouncement?.visibleUntil;
    if (until != null) {
      _feedShowMode = _FeedShowMode.until;
      _feedLastVisibleDay = DateTime(until.year, until.month, until.day);
    } else {
      _feedShowMode = _FeedShowMode.forever;
      _feedLastVisibleDay = null;
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _topicController.dispose();
    _linkController.dispose();
    _scannerController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final user = _currentUser;
    if (user == null) {
      setState(() {
        _errorText = 'You must be signed in to save an announcement.';
      });
      return;
    }

    DateTime? visibleUntil;
    if (_feedShowMode == _FeedShowMode.until) {
      final day = _feedLastVisibleDay;
      if (day == null) {
        setState(() {
          _errorText =
              'Pick the last day this announcement should appear, or choose Keep showing.';
        });
        return;
      }
      final end = _endOfLocalCalendarDay(day);
      if (!end.isAfter(DateTime.now())) {
        setState(() {
          _errorText =
              'Choose today or a future date for the last visible day.';
        });
        return;
      }
      visibleUntil = end;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final request = CreateAnnouncementRequest(
      clubId: widget.clubId,
      clubName: widget.clubName,
      topic: _topicController.text.trim(),
      message: _messageController.text.trim(),
      link: _linkController.text.trim(),
      scanner: _scannerController.text.trim(),
      visibility: _visibility == AnnouncementVisibility.allUsers
          ? 'all'
          : 'club_members',
      tag: _tagController.text.trim(),
      tagColorValue: _selectedColor.value,
      visibleUntil: visibleUntil,
    );

    try {
      if (widget.isEditMode) {
        await _firestoreService.updateAnnouncement(
          actorUid: user.uid,
          announcementId: widget.existingAnnouncement!.id,
          request: request,
        );
      } else {
        await _firestoreService.createAnnouncement(
          actorUid: user.uid,
          request: request,
        );
      }

      if (!mounted) {
        return;
      }

      Navigator.pop(context, widget.isEditMode ? 'updated' : 'created');
    } catch (e) {
      print('Error creating announcement: $e');
      if (!mounted) {
        return;
      }
      setState(() {
        _errorText = widget.isEditMode
            ? 'Could not update the announcement.'
            : 'Could not create the announcement.';
      });
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _delete() async {
    final announcement = widget.existingAnnouncement;
    if (announcement == null) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final t = context.appTokens;
        final isLight = context.isLightMode;
        return AlertDialog(
          backgroundColor: isLight ? t.surface : const Color(0xFF1A1A1A),
          title: Text(
            'Delete Announcement',
            style: TextStyle(color: isLight ? t.primaryText : Colors.white),
          ),
          content: Text(
            'Are you sure? This cannot be undone.',
            style: TextStyle(
              color: isLight ? t.secondaryText : Colors.white.withOpacity(0.75),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text(
                'Delete',
                style: TextStyle(color: Color(0xFF8B1A1A)),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    try {
      await _firestoreService.deleteAnnouncement(
        announcementId: announcement.id,
      );

      if (!mounted) {
        return;
      }

      Navigator.pop(context, 'deleted');
    } catch (_) {
      setState(() => _errorText = 'Could not delete the announcement.');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _pickFeedLastVisibleDay() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initial = _feedLastVisibleDay ?? today;
    final safeInitial = initial.isBefore(today) ? today : initial;
    final picked = await showDatePicker(
      context: context,
      initialDate: safeInitial,
      firstDate: today,
      lastDate: DateTime(today.year + 5, 12, 31),
      builder: (context, child) {
        final t = context.appTokens;
        final isLight = context.isLightMode;
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: isLight
                ? ColorScheme.light(primary: t.accent, surface: t.surface)
                : const ColorScheme.dark(
                    primary: Color(0xFFD4A017),
                    surface: Color(0xFF1F1F1F),
                  ),
            dialogTheme: DialogThemeData(
              backgroundColor: isLight ? t.surface : const Color(0xFF1A1A1A),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      setState(() {
        _feedLastVisibleDay = DateTime(picked.year, picked.month, picked.day);
        _feedShowMode = _FeedShowMode.until;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final memberships = context.watch<UserMembershipProvider>();
    final isAllowed = memberships.isMember(widget.clubId);
    final t = context.appTokens;
    final isLight = context.isLightMode;

    if (memberships.isLoading && !memberships.hasLoaded) {
      return Scaffold(
        backgroundColor: isLight ? t.background : const Color(0xFF0D0D0D),
        body: Center(
          child: CircularProgressIndicator(
            color: isLight ? t.accent : const Color(0xFFD4A017),
          ),
        ),
      );
    }

    if (!isAllowed) {
      if (!_didScheduleUnauthorizedPop) {
        _didScheduleUnauthorizedPop = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) {
            return;
          }
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'You do not have permission to manage this announcement.',
              ),
              backgroundColor: Color(0xFF8B1A1A),
            ),
          );
          Navigator.of(context).maybePop();
        });
      }

      return Scaffold(
        backgroundColor: isLight ? t.background : const Color(0xFF0D0D0D),
        body: Center(
          child: CircularProgressIndicator(
            color: isLight ? t.accent : const Color(0xFFD4A017),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: isLight ? t.background : const Color(0xFF0D0D0D),
      appBar: AppBar(
        backgroundColor: isLight ? t.surface : const Color(0xFF111111),
        foregroundColor: isLight ? t.primaryText : Colors.white,
        title: Text(
          widget.isEditMode ? 'Edit Announcement' : 'Add Announcement',
        ),
        actions: [
          if (widget.isEditMode)
            IconButton(
              onPressed: _isSaving ? null : _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.clubName,
                  style: TextStyle(
                    color: isLight ? t.accent : const Color(0xFFD4A017),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 18),
                _buildLabel('MESSAGE'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _messageController,
                  hintText: 'Share the update with your club members.',
                  maxLines: 6,
                  validator: (value) {
                    final trimmed = (value ?? '').trim();
                    if (trimmed.isEmpty) {
                      return 'Enter an announcement message.';
                    }
                    if (trimmed.length > 500) {
                      return 'Keep the message within 500 characters.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                _buildLabel('LINK (OPTIONAL)'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _linkController,
                  hintText: 'https://example.com',
                  keyboardType: TextInputType.url,
                  validator: (value) {
                    final trimmed = (value ?? '').trim();
                    if (trimmed.isEmpty) {
                      return null;
                    }
                    if (!_isLikelyUrl(trimmed)) {
                      return 'Enter a valid link.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                _buildLabel('SCANNER LINK (OPTIONAL)'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _scannerController,
                  hintText: 'https://example.com/scan',
                  keyboardType: TextInputType.url,
                  validator: (value) {
                    final trimmed = (value ?? '').trim();
                    if (trimmed.isEmpty) {
                      return null;
                    }
                    if (!_isLikelyUrl(trimmed)) {
                      return 'Enter a valid scanner link.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                _buildLabel('VISIBLE TO'),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isLight ? t.surface : const Color(0xFF1F1F1F),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isLight
                          ? t.border
                          : Colors.white.withOpacity(0.07),
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButtonFormField<AnnouncementVisibility>(
                      initialValue: _visibility,
                      dropdownColor: isLight
                          ? t.surface
                          : const Color(0xFF1F1F1F),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                      ),
                      style: TextStyle(
                        color: isLight ? t.primaryText : Colors.white,
                        fontSize: 14,
                      ),
                      iconEnabledColor: isLight
                          ? t.accent
                          : const Color(0xFFD4A017),
                      isExpanded: true,
                      hint: Text(
                        'Who can see this notice',
                        style: TextStyle(
                          color: isLight
                              ? t.secondaryText
                              : Colors.white.withOpacity(0.4),
                          fontSize: 14,
                        ),
                      ),
                      items: const [
                        DropdownMenuItem<AnnouncementVisibility>(
                          value: AnnouncementVisibility.allUsers,
                          child: Text('Everyone (all signed-in users)'),
                        ),
                        DropdownMenuItem<AnnouncementVisibility>(
                          value: AnnouncementVisibility.clubMembersOnly,
                          child: Text('Club only (members & executives)'),
                        ),
                      ],
                      onChanged: _isSaving
                          ? null
                          : (AnnouncementVisibility? value) {
                              if (value == null) {
                                return;
                              }
                              setState(() => _visibility = value);
                            },
                      validator: (value) =>
                          value == null ? 'Choose visibility.' : null,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                _buildLabel('SHOW IN HOME FEED UNTIL'),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isLight ? t.surface : const Color(0xFF1F1F1F),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isLight
                          ? t.border
                          : Colors.white.withOpacity(0.07),
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButtonFormField<_FeedShowMode>(
                      initialValue: _feedShowMode,
                      dropdownColor: isLight
                          ? t.surface
                          : const Color(0xFF1F1F1F),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                      ),
                      style: TextStyle(
                        color: isLight ? t.primaryText : Colors.white,
                        fontSize: 14,
                      ),
                      iconEnabledColor: isLight
                          ? t.accent
                          : const Color(0xFFD4A017),
                      isExpanded: true,
                      items: const [
                        DropdownMenuItem<_FeedShowMode>(
                          value: _FeedShowMode.forever,
                          child: Text('Keep showing (no end date)'),
                        ),
                        DropdownMenuItem<_FeedShowMode>(
                          value: _FeedShowMode.until,
                          child: Text('Last day on feed (pick a date)'),
                        ),
                      ],
                      onChanged: _isSaving
                          ? null
                          : (_FeedShowMode? value) {
                              if (value == null) {
                                return;
                              }
                              setState(() {
                                _feedShowMode = value;
                                if (value == _FeedShowMode.forever) {
                                  _feedLastVisibleDay = null;
                                } else {
                                  final n = DateTime.now();
                                  _feedLastVisibleDay ??= DateTime(
                                    n.year,
                                    n.month,
                                    n.day,
                                  );
                                }
                              });
                            },
                    ),
                  ),
                ),
                if (_feedShowMode == _FeedShowMode.until) ...[
                  const SizedBox(height: 10),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _isSaving ? null : _pickFeedLastVisibleDay,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: isLight ? t.surface : const Color(0xFF1F1F1F),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isLight
                                ? t.border
                                : Colors.white.withOpacity(0.07),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 18,
                              color: isLight
                                  ? t.secondaryText
                                  : Colors.white.withOpacity(0.55),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _feedLastVisibleDay == null
                                    ? 'Tap to choose last visible day'
                                    : 'Last visible day: ${formatLongDate(_feedLastVisibleDay!)}',
                                style: TextStyle(
                                  color: _feedLastVisibleDay == null
                                      ? (isLight
                                            ? t.secondaryText.withOpacity(0.6)
                                            : Colors.white.withOpacity(0.25))
                                      : (isLight
                                            ? t.primaryText
                                            : Colors.white),
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.chevron_right,
                              color: isLight
                                  ? t.secondaryText.withOpacity(0.6)
                                  : Colors.white.withOpacity(0.35),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                _buildLabel('TAG'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _tagController,
                  hintText: 'Important, Update, Reminder...',
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return 'Enter a tag.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                _buildLabel('TOPIC'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _topicController,
                  hintText: 'Enter notice topic...',
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return 'Enter a topic.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                _buildLabel('TAG COLOR'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _presetColors.map((color) {
                    final isSelected = color.value == _selectedColor.value;
                    return GestureDetector(
                      onTap: _isSaving
                          ? null
                          : () => setState(() => _selectedColor = color),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected
                                ? (isLight ? t.primaryText : Colors.white)
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: 18),
                  Text(
                    _errorText!,
                    style: const TextStyle(color: Color(0xFFFF8A8A)),
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isLight
                          ? t.accent
                          : const Color(0xFFD4A017),
                      foregroundColor: isLight ? Colors.white : Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black,
                            ),
                          )
                        : Text(
                            widget.isEditMode
                                ? 'SAVE CHANGES'
                                : 'CREATE ANNOUNCEMENT',
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Text(
      text,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: isLight ? t.secondaryText : Colors.white.withOpacity(0.45),
        letterSpacing: 1.2,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required String? Function(String?) validator,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Container(
      decoration: BoxDecoration(
        color: isLight ? t.inputBackground : const Color(0xFF1F1F1F),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isLight ? t.border : Colors.white.withOpacity(0.07),
        ),
      ),
      child: TextFormField(
        controller: controller,
        validator: validator,
        maxLines: maxLines,
        keyboardType: keyboardType,
        style: TextStyle(color: isLight ? t.primaryText : Colors.white),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: TextStyle(
            color: isLight
                ? t.secondaryText.withOpacity(0.6)
                : Colors.white.withOpacity(0.25),
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
        ),
      ),
    );
  }

  bool _isLikelyUrl(String value) {
    final parsed = Uri.tryParse(value);
    if (parsed == null || !parsed.hasScheme) {
      return false;
    }
    final scheme = parsed.scheme.toLowerCase();
    return scheme == 'http' || scheme == 'https';
  }
}
