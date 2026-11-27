import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

enum NotificationType { reminder, progress, tip }

class AppNotification {
  final String id;
  final String title;
  final String body;
  final DateTime time;
  final NotificationType type;
  final String? actionLabel;
  bool isRead;

  AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.time,
    required this.type,
    this.actionLabel,
    this.isRead = false,
  });
}

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  static const Color _bg = Color(0xFF111111);
  static const Color _card = Color(0xFF171718);
  static const Color _border = Color(0xFF2A2A2C);
  static const Color _accent = Color(0xFFFF9800); // orange
  static const Color _accentDeep = Color(0xFFF57C00);

  NotificationType? _filter; // null = All

  // Sample data. Replace with your Firestore / service data later.
  late List<AppNotification> _items = [
    AppNotification(
      id: '1',
      title: 'Time to log your weight',
      body: 'Your weekly weigh-in is due. Keep your history up to date.',
      time: DateTime.now().subtract(const Duration(minutes: 20)),
      type: NotificationType.reminder,
      actionLabel: 'Log weight',
    ),
    AppNotification(
      id: '2',
      title: 'Great progress',
      body: 'Your BMI moved into the Normal range. Keep it up.',
      time: DateTime.now().subtract(const Duration(hours: 3)),
      type: NotificationType.progress,
      actionLabel: 'View progress',
    ),
    AppNotification(
      id: '3',
      title: 'Daily tip',
      body: 'Drinking water before meals can help you eat less.',
      time: DateTime.now().subtract(const Duration(days: 1, hours: 2)),
      type: NotificationType.tip,
      isRead: true,
    ),
    AppNotification(
      id: '4',
      title: '7-day streak',
      body: 'You have checked in 7 days in a row. Keep going.',
      time: DateTime.now().subtract(const Duration(days: 3)),
      type: NotificationType.progress,
      isRead: true,
    ),
  ];

  int get _unreadCount => _items.where((n) => !n.isRead).length;

  // ---------- type styling ----------

  Color _typeColor(NotificationType t) {
    switch (t) {
      case NotificationType.reminder:
        return _accent;
      case NotificationType.progress:
        return const Color(0xFF4CAF50);
      case NotificationType.tip:
        return const Color(0xFF4DA3FF);
    }
  }

  IconData _typeIcon(NotificationType t) {
    switch (t) {
      case NotificationType.reminder:
        return Icons.alarm_rounded;
      case NotificationType.progress:
        return Icons.trending_up_rounded;
      case NotificationType.tip:
        return Icons.lightbulb_outline_rounded;
    }
  }

  String _typeLabel(NotificationType t) {
    switch (t) {
      case NotificationType.reminder:
        return 'Reminder';
      case NotificationType.progress:
        return 'Progress';
      case NotificationType.tip:
        return 'Tip';
    }
  }

  // ---------- actions ----------

  void _markAllRead() {
    setState(() {
      for (final n in _items) {
        n.isRead = true;
      }
    });
  }

  void _onAction(AppNotification n) {
    setState(() => n.isRead = true);
    // TODO: navigate, e.g. Navigator.pushNamed(context, '/details');
  }

  Future<void> _clearAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Clear all notifications?',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          'This removes every notification from the list.',
          style: GoogleFonts.poppins(color: Colors.white60, fontSize: 12.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.poppins(color: Colors.white60),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Clear all',
              style: GoogleFonts.poppins(
                color: _accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (ok == true) setState(() => _items = []);
  }

  void _dismiss(AppNotification n) {
    final index = _items.indexOf(n);
    setState(() => _items.remove(n));

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF222222),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Text(
            'Notification removed',
            style: GoogleFonts.poppins(color: Colors.white, fontSize: 12),
          ),
          action: SnackBarAction(
            label: 'Undo',
            textColor: _accent,
            onPressed: () => setState(() => _items.insert(index, n)),
          ),
        ),
      );
  }

  // ---------- helpers ----------

  bool _isToday(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  String _timeAgo(DateTime t) {
    final diff = DateTime.now().difference(t);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    return '${diff.inDays}d ago';
  }

  Widget _reveal(int index, Widget child) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 350 + index * 80),
      curve: Curves.easeOutCubic,
      builder: (context, t, c) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, (1 - t) * 16), child: c),
      ),
      child: child,
    );
  }

  // ---------- build ----------

  @override
  Widget build(BuildContext context) {
    final visible =
    _items.where((n) => _filter == null || n.type == _filter).toList();
    final today = visible.where((n) => _isToday(n.time)).toList();
    final earlier = visible.where((n) => !_isToday(n.time)).toList();

    var i = 0; // running index for staggered animation

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: true,
        title: Column(
          children: [
            Text(
              "NOTIFICATION",
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.orange,
              ),
            ),
            SizedBox(width: 180, child: Divider(color: Colors.white)),
          ],
        ),
        actions: [
          if (_items.isNotEmpty)
            PopupMenuButton<String>(
              color: _card,
              icon: const Icon(Icons.more_vert_rounded, color: Colors.white70),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              onSelected: (v) {
                if (v == 'read') _markAllRead();
                if (v == 'clear') _clearAll();
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'read',
                  child: Text(
                    'Mark all as read',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 13,
                    ),
                  ),
                ),
                PopupMenuItem(
                  value: 'clear',
                  child: Text(
                    'Clear all',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: _items.isEmpty
            ? _buildEmptyState()
            : ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
          children: [
            _buildSummaryCard(),
            const SizedBox(height: 16),
            _buildFilterChips(),
            const SizedBox(height: 10),
            if (visible.isEmpty) _buildFilteredEmpty(),
            if (today.isNotEmpty) ...[
              _sectionLabel('Today'),
              ...today.map((n) => _reveal(i++, _buildTile(n))),
            ],
            if (earlier.isNotEmpty) ...[
              _sectionLabel('Earlier'),
              ...earlier.map((n) => _reveal(i++, _buildTile(n))),
            ],
          ],
        ),
      ),
    );
  }

  // ---------- summary banner ----------

  Widget _buildSummaryCard() {
    final hasUnread = _unreadCount > 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _accent.withValues(alpha: 0.22),
            _accentDeep.withValues(alpha: 0.06),
          ],
        ),
        border: Border.all(color: _accent.withValues(alpha: 0.30)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_accent, _accentDeep],
              ),
              boxShadow: [
                BoxShadow(
                  color: _accent.withValues(alpha: 0.35),
                  blurRadius: 16,
                ),
              ],
            ),
            child: Icon(
              hasUnread
                  ? Icons.notifications_active_rounded
                  : Icons.notifications_none_rounded,
              color: Colors.black,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasUnread
                      ? '$_unreadCount new ${_unreadCount == 1 ? 'notification' : 'notifications'}'
                      : 'You’re all caught up',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hasUnread
                      ? 'Tap a card to mark it as read'
                      : 'No unread notifications',
                  style: GoogleFonts.poppins(
                    color: Colors.white54,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          if (hasUnread)
            GestureDetector(
              onTap: _markAllRead,
              child: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Mark all read',
                  style: GoogleFonts.poppins(
                    color: _accent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ---------- filter chips ----------

  Widget _buildFilterChips() {
    Widget chip(String label, NotificationType? type, int count) {
      final selected = _filter == type;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: GestureDetector(
          onTap: () => setState(() => _filter = type),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? _accent : _card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: selected ? _accent : _border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    color: selected ? Colors.black : Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '$count',
                  style: GoogleFonts.poppins(
                    color: selected ? Colors.black54 : Colors.white30,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    int countOf(NotificationType t) => _items.where((n) => n.type == t).length;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          chip('All', null, _items.length),
          chip('Reminders', NotificationType.reminder,
              countOf(NotificationType.reminder)),
          chip('Progress', NotificationType.progress,
              countOf(NotificationType.progress)),
          chip('Tips', NotificationType.tip, countOf(NotificationType.tip)),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 10),
      child: Text(
        text,
        style: GoogleFonts.poppins(
          color: Colors.white54,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // ---------- notification card ----------

  Widget _buildTile(AppNotification n) {
    final color = _typeColor(n.type);
    final unread = !n.isRead;

    return Dismissible(
      key: ValueKey(n.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _dismiss(n),
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.only(right: 22),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: _accent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(22),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: _accent),
      ),
      child: GestureDetector(
        onTap: () => setState(() => n.isRead = true),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            color: unread ? null : _card,
            gradient: unread
                ? LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [color.withValues(alpha: 0.14), _card],
            )
                : null,
            border: Border.all(
              color: unread ? color.withValues(alpha: 0.40) : _border,
            ),
            boxShadow: unread
                ? [
              BoxShadow(
                color: color.withValues(alpha: 0.10),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ]
                : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // icon tile
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      color.withValues(alpha: unread ? 0.32 : 0.16),
                      color.withValues(alpha: unread ? 0.14 : 0.08),
                    ],
                  ),
                ),
                child: Icon(_typeIcon(n.type), color: color, size: 22),
              ),
              const SizedBox(width: 12),

              // content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            _typeLabel(n.type),
                            style: GoogleFonts.poppins(
                              color: color,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _timeAgo(n.time),
                          style: GoogleFonts.poppins(
                            color: Colors.white30,
                            fontSize: 10,
                          ),
                        ),
                        const Spacer(),
                        if (unread)
                          Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: color.withValues(alpha: 0.6),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      n.title,
                      style: GoogleFonts.poppins(
                        color: unread ? Colors.white : Colors.white70,
                        fontSize: 14,
                        fontWeight: unread ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      n.body,
                      style: GoogleFonts.poppins(
                        color: unread ? Colors.white60 : Colors.white38,
                        fontSize: 11.5,
                        height: 1.45,
                      ),
                    ),
                    if (unread && n.actionLabel != null) ...[
                      const SizedBox(height: 12),
                      GestureDetector(
                        onTap: () => _onAction(n),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                n.actionLabel!,
                                style: GoogleFonts.poppins(
                                  color: Colors.black,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.arrow_forward_rounded,
                                size: 14,
                                color: Colors.black,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- empty states ----------

  Widget _buildFilteredEmpty() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Text(
          'Nothing in this category yet.',
          style: GoogleFonts.poppins(color: Colors.white38, fontSize: 12.5),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    _accent.withValues(alpha: 0.22),
                    _accent.withValues(alpha: 0.04),
                  ],
                ),
              ),
              child: const Icon(
                Icons.notifications_none_rounded,
                color: _accent,
                size: 44,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'You’re all caught up',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Reminders, progress updates and tips\nwill show up here.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                color: Colors.white38,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}