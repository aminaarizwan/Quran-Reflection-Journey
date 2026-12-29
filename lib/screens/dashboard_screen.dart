import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../constants/app_constants.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/engagement_chart.dart';
import '../widgets/qr_modal_dialog.dart';
import 'attendance_screen.dart';
import 'facilitator_report_screen.dart';
import 'faculty_duties_screen.dart';
import 'login_screen.dart';
import 'notifications_screen.dart';
import 'past_reflections_screen.dart';
import 'reflection_book_screen.dart';

class DashboardScreen extends StatefulWidget {
  final bool isAdmin;
  const DashboardScreen({super.key, this.isAdmin = false});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;
  int _selectedYear = DateTime.now().year;
  int _selectedMonth = DateTime.now().month;
  String _selectedRoom = 'All'; // 'All', 'C1.5', 'C1.7'
  String _selectedGender = 'All'; // 'All', 'Male', 'Female'
  bool _isNotificationsMuted = false;
  final Set<String> _readNotificationIds = {};
  final _authService = AuthService();
  final _firestoreService = FirestoreService();

  static const List<String> _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  List<int> _availableYears() {
    final currentYear = DateTime.now().year;
    return List.generate(7, (i) => (currentYear - 3) + i);
  }

  void _selectTabFromDrawer(BuildContext drawerContext, int index) {
    Navigator.of(drawerContext).pop();
    setState(() => _selectedIndex = index);
  }

  void _pushScreenFromDrawer(BuildContext drawerContext, Widget screen) {
    Navigator.of(drawerContext).pop();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  void _openNotificationsPage() {
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (context, animation, secondaryAnimation) =>
        const NotificationsScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final slideAnim = Tween<Offset>(
            begin: const Offset(0.0, 0.08),
            end: Offset.zero,
          ).animate(
            CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            ),
          );
          final fadeAnim = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOut,
          );

          return FadeTransition(
            opacity: fadeAnim,
            child: SlideTransition(
              position: slideAnim,
              child: child,
            ),
          );
        },
      ),
    );
  }

  Widget _buildNotificationBellButton() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestoreService.streamNotifications(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        final totalCount = docs.length;
        final unreadCount = docs
            .where((doc) => !_readNotificationIds.contains(doc.id))
            .length;

        return PopupMenuButton<String>(
          tooltip: 'Notifications',
          color: AppColors.cardWhite,
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          onSelected: (value) async {
            final messenger = ScaffoldMessenger.of(context);
            if (value == 'show') {
              _openNotificationsPage();
            } else if (value == 'mark_read') {
              setState(() {
                for (final doc in docs) {
                  _readNotificationIds.add(doc.id);
                }
              });
              messenger.showSnackBar(
                const SnackBar(
                  content: Text('All notifications marked as read.'),
                  backgroundColor: AppColors.richBrown,
                  duration: Duration(seconds: 2),
                ),
              );
            } else if (value == 'mute') {
              setState(() => _isNotificationsMuted = !_isNotificationsMuted);
              messenger.showSnackBar(
                SnackBar(
                  content: Text(
                    _isNotificationsMuted
                        ? 'Notification badge muted.'
                        : 'Notifications unmuted.',
                  ),
                  backgroundColor: AppColors.richBrown,
                  duration: const Duration(seconds: 2),
                ),
              );
            } else if (value == 'clear') {
              await _firestoreService.clearAllNotifications();
              setState(() => _readNotificationIds.clear());
              messenger.showSnackBar(
                const SnackBar(
                  content: Text('All notifications cleared.'),
                  backgroundColor: AppColors.richBrown,
                  duration: Duration(seconds: 2),
                ),
              );
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'show',
              child: Row(
                children: [
                  const Icon(
                    Icons.notifications_outlined,
                    color: AppColors.richBrown,
                    size: 19,
                  ),
                  const SizedBox(width: 10),
                  Text('Show ($totalCount)'),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'mark_read',
              enabled: unreadCount > 0,
              child: Row(
                children: [
                  Icon(
                    Icons.done_all,
                    color: unreadCount > 0
                        ? AppColors.richBrown
                        : Colors.black38,
                    size: 19,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Mark as Read',
                    style: TextStyle(
                      color:
                      unreadCount > 0 ? Colors.black87 : Colors.black38,
                    ),
                  ),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'mute',
              child: Row(
                children: [
                  Icon(
                    _isNotificationsMuted
                        ? Icons.notifications_active_outlined
                        : Icons.notifications_off_outlined,
                    color: AppColors.richBrown,
                    size: 19,
                  ),
                  const SizedBox(width: 10),
                  Text(_isNotificationsMuted ? 'Unmute' : 'Mute'),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'clear',
              child: Row(
                children: [
                  Icon(
                    Icons.delete_sweep_outlined,
                    color: Colors.red.shade700,
                    size: 19,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Clear All',
                    style: TextStyle(color: Colors.red.shade700),
                  ),
                ],
              ),
            ),
          ],
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                Icon(
                  _isNotificationsMuted
                      ? Icons.notifications_off_outlined
                      : Icons.notifications_outlined,
                  color: AppColors.richBrown,
                  size: 25,
                ),
                if (!_isNotificationsMuted && unreadCount > 0)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 18,
                        minHeight: 18,
                      ),
                      child: Text(
                        unreadCount > 99 ? '99+' : '$unreadCount',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                          height: 1.0,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildExecutiveHome(),
      const AttendanceScreen(),
      const ReflectionBookScreen(),
      const FacilitatorReportScreen(),
      const FacultyDutiesScreen(),
    ];

    return Scaffold(
      backgroundColor: AppColors.parchmentLight,
      drawer: _buildNavigationDrawer(),
      appBar: AppBar(
        backgroundColor: AppColors.cardWhite,
        elevation: 0,
        leading: Builder(
          builder: (btnContext) => IconButton(
            icon: const Icon(
              Icons.menu,
              color: AppColors.richBrown,
              size: 26,
            ),
            tooltip: 'Open Navigation Menu',
            onPressed: () => Scaffold.of(btnContext).openDrawer(),
          ),
        ),
        title: Text(
          AppConstants.appName,
          style: GoogleFonts.playfairDisplay(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.richBrown,
          ),
        ),
        actions: [
          _buildNotificationBellButton(),
          IconButton(
            tooltip: 'WhatsApp Group',
            onPressed: () => showDialog(
              context: context,
              builder: (_) => const QrModalDialog(),
            ),
            icon: const _WhatsAppIcon(size: 22),
          ),
          TextButton(
            onPressed: () async {
              final navigator = Navigator.of(context);
              await _authService.signOut();
              if (!mounted) return;
              navigator.pushReplacement(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            },
            child: const Text(
              'Sign Out',
              style:
              TextStyle(color: Colors.black54, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
      body: pages[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        backgroundColor: AppColors.cardWhite,
        indicatorColor: AppColors.bronzeGold.withValues(alpha: 0.2),
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: AppColors.richBrown),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check, color: AppColors.richBrown),
            label: 'Attendance',
          ),
          NavigationDestination(
            icon: Icon(Icons.edit_note_outlined),
            selectedIcon: Icon(Icons.edit_note, color: AppColors.richBrown),
            label: 'Reflect',
          ),
          NavigationDestination(
            icon: Icon(Icons.assessment_outlined),
            selectedIcon: Icon(Icons.assessment, color: AppColors.richBrown),
            label: 'Reports',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups, color: AppColors.richBrown),
            label: 'Duties',
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationDrawer() {
    return Builder(
      builder: (drawerContext) => Drawer(
        backgroundColor: AppColors.parchmentLight,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 48, 20, 22),
              decoration: const BoxDecoration(
                color: AppColors.richBrown,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color:
                            const Color(0xFFE5C158).withValues(alpha: 0.6),
                          ),
                        ),
                        child: const Icon(
                          Icons.menu_book_rounded,
                          color: Color(0xFFE5C158),
                          size: 26,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon:
                        const Icon(Icons.close, color: Color(0xFFFDF8F2)),
                        tooltip: 'Close Menu',
                        onPressed: () => Navigator.of(drawerContext).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    AppConstants.appName,
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFFFDF8F2),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Facilitator Portal',
                    style: TextStyle(
                      fontSize: 12,
                      color: const Color(0xFFE5C158).withValues(alpha: 0.95),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding:
                const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                children: [
                  _drawerNavTile(
                    icon: Icons.home_rounded,
                    title: 'Executive Dashboard',
                    subtitle: 'Overview & room/gender analytics',
                    selected: _selectedIndex == 0,
                    onTap: () => _selectTabFromDrawer(drawerContext, 0),
                  ),
                  _drawerNavTile(
                    icon: Icons.fact_check_rounded,
                    title: 'Take Attendance',
                    subtitle: 'Rooms C1.5 & C1.7 (Males & Females)',
                    selected: _selectedIndex == 1,
                    onTap: () => _selectTabFromDrawer(drawerContext, 1),
                  ),
                  _drawerNavTile(
                    icon: Icons.edit_note_rounded,
                    title: 'Reflection Book',
                    subtitle: 'Write & save new session reflection',
                    selected: _selectedIndex == 2,
                    onTap: () => _selectTabFromDrawer(drawerContext, 2),
                  ),
                  _drawerNavTile(
                    icon: Icons.auto_stories_rounded,
                    title: 'Saved Reflection',
                    subtitle: 'Browse all past session reflections',
                    selected: false,
                    onTap: () => _pushScreenFromDrawer(
                      drawerContext,
                      const PastReflectionsScreen(),
                    ),
                  ),
                  _drawerNavTile(
                    icon: Icons.assessment_rounded,
                    title: 'Facilitator Session Report',
                    subtitle: 'Log report, download Excel & share',
                    selected: _selectedIndex == 3,
                    onTap: () => _selectTabFromDrawer(drawerContext, 3),
                  ),
                  _drawerNavTile(
                    icon: Icons.groups_rounded,
                    title: 'Faculty Invite & Duties',
                    subtitle: 'Assign student duties & class checkboxes',
                    selected: _selectedIndex == 4,
                    onTap: () => _selectTabFromDrawer(drawerContext, 4),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                    child: Divider(),
                  ),
                  _drawerNavTile(
                    icon: Icons.notifications_active_rounded,
                    title: 'Notifications & Reminders',
                    subtitle: 'Wednesday session schedule & alerts',
                    selected: false,
                    onTap: () => _pushScreenFromDrawer(
                      drawerContext,
                      const NotificationsScreen(),
                    ),
                  ),
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    leading: const SizedBox(
                      width: 36,
                      height: 36,
                      child: Center(child: _WhatsAppIcon(size: 26)),
                    ),
                    title: const Text(
                      'WhatsApp Community',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.richBrown,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: const Text(
                      'Open group QR code & invite link',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                    onTap: () {
                      Navigator.of(drawerContext).pop();
                      showDialog(
                        context: context,
                        builder: (_) => const QrModalDialog(),
                      );
                    },
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: Icon(Icons.logout, color: Colors.red.shade700),
                title: Text(
                  'Sign Out',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.red.shade700,
                  ),
                ),
                onTap: () async {
                  final navigator = Navigator.of(context);
                  Navigator.of(drawerContext).pop();
                  await _authService.signOut();
                  if (!mounted) return;
                  navigator.pushReplacement(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _drawerNavTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: selected
            ? AppColors.bronzeGold.withValues(alpha: 0.22)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: selected
            ? Border.all(color: AppColors.bronzeGold.withValues(alpha: 0.6))
            : null,
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: Icon(
          icon,
          color: AppColors.richBrown,
          size: 24,
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: selected ? FontWeight.bold : FontWeight.w600,
            color: AppColors.richBrown,
            fontSize: 14,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 12, color: Colors.black54),
        ),
        trailing: selected
            ? const Icon(Icons.chevron_right, color: AppColors.richBrown)
            : null,
        onTap: onTap,
      ),
    );
  }

  Widget _buildExecutiveHome() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestoreService.streamAttendance(),
      builder: (context, attSnap) {
        return StreamBuilder<QuerySnapshot>(
          stream: _firestoreService.streamReflections(),
          builder: (context, refSnap) {
            final attDocs = attSnap.data?.docs ?? [];
            final refDocs = refSnap.data?.docs ?? [];

            final selectedMonthDate =
            DateTime(_selectedYear, _selectedMonth, 1);
            final daysInMonth = DateUtils.getDaysInMonth(
              _selectedYear,
              _selectedMonth,
            );
            final monthPrefix = DateFormat('yyyy-MM').format(selectedMonthDate);

            final dateLabels = <String>[];
            final dateKeys = <String>[];
            for (int day = 1; day <= daysInMonth; day++) {
              final dt = DateTime(_selectedYear, _selectedMonth, day);
              dateLabels.add(DateFormat('d').format(dt));
              dateKeys.add(DateFormat('yyyy-MM-dd').format(dt));
            }

            final dailyAtt = List<double>.filled(daysInMonth, 0);
            final dailyRef = List<double>.filled(daysInMonth, 0);

            int maleAttendanceTotal = 0;
            int femaleAttendanceTotal = 0;
            int monthReflectionTotal = 0;

            for (final doc in attDocs) {
              final data = doc.data() as Map<String, dynamic>? ?? {};
              final dateStr = (data['date'] ?? '').toString();
              final roomStr = (data['room'] ?? '').toString();
              final genderStr = (data['gender'] ?? 'Male').toString();
              final statusStr = (data['status'] ?? 'Present').toString();

              if (_selectedRoom != 'All' && roomStr != _selectedRoom) continue;
              if (_selectedGender != 'All' && genderStr != _selectedGender) {
                continue;
              }

              if (dateStr.startsWith(monthPrefix) && statusStr != 'Absent') {
                if (genderStr == 'Female') {
                  femaleAttendanceTotal++;
                } else {
                  maleAttendanceTotal++;
                }
                for (int i = 0; i < daysInMonth; i++) {
                  if (dateStr.startsWith(dateKeys[i])) {
                    dailyAtt[i] += 1;
                    break;
                  }
                }
              }
            }

            final monthAttendanceTotal =
                maleAttendanceTotal + femaleAttendanceTotal;

            for (final doc in refDocs) {
              final data = doc.data() as Map<String, dynamic>? ?? {};
              final dateStr = (data['sessionDate'] ?? '').toString();
              final roomStr = (data['room'] ?? '').toString();
              final genderStr = (data['gender'] ?? '').toString();

              if (_selectedRoom != 'All' && roomStr != _selectedRoom) continue;
              if (_selectedGender != 'All' &&
                  genderStr.isNotEmpty &&
                  genderStr != _selectedGender) {
                continue;
              }

              if (dateStr.startsWith(monthPrefix)) {
                monthReflectionTotal++;
                for (int i = 0; i < daysInMonth; i++) {
                  if (dateStr.startsWith(dateKeys[i])) {
                    dailyRef[i] += 1;
                    break;
                  }
                }
              }
            }

            final reflectionPercentages =
            List<double>.generate(daysInMonth, (i) {
              if (dailyAtt[i] == 0) {
                return dailyRef[i] > 0 ? 100.0 : 0.0;
              }
              return ((dailyRef[i] / dailyAtt[i]) * 100.0).clamp(0.0, 100.0);
            });

            final monthCompletionRate = monthAttendanceTotal == 0
                ? (monthReflectionTotal > 0 ? 100 : 0)
                : ((monthReflectionTotal / monthAttendanceTotal) * 100)
                .round()
                .clamp(0, 100);

            final yearOptions = _availableYears();

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.richBrown,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Facilitator Overview',
                          style: GoogleFonts.playfairDisplay(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Session Schedule: Wednesdays • Rooms C1.5 & C1.7 • Males & Females',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: ['All', 'C1.5', 'C1.7'].map((room) {
                            final isSelected = _selectedRoom == room;
                            return ChoiceChip(
                              label: Text(
                                room == 'All' ? 'All Rooms' : 'Room $room',
                              ),
                              selected: isSelected,
                              onSelected: (_) =>
                                  setState(() => _selectedRoom = room),
                              color: WidgetStateProperty.all(
                                isSelected
                                    ? const Color(0xFFE5C158)
                                    : const Color(0xFF4A2E1B),
                              ),
                              checkmarkColor: AppColors.richBrown,
                              side: BorderSide(
                                color: isSelected
                                    ? const Color(0xFFE5C158)
                                    : const Color(0xFFE5C158)
                                    .withValues(alpha: 0.55),
                              ),
                              labelStyle: TextStyle(
                                color: isSelected
                                    ? AppColors.richBrown
                                    : const Color(0xFFFDF8F2),
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: ['All', 'Male', 'Female'].map((g) {
                            final isSelected = _selectedGender == g;
                            final label = g == 'All'
                                ? 'All Groups'
                                : (g == 'Male' ? 'Males Only' : 'Females Only');
                            return ChoiceChip(
                              label: Text(label),
                              selected: isSelected,
                              onSelected: (_) =>
                                  setState(() => _selectedGender = g),
                              color: WidgetStateProperty.all(
                                isSelected
                                    ? const Color(0xFFE5C158)
                                    : const Color(0xFF4A2E1B),
                              ),
                              checkmarkColor: AppColors.richBrown,
                              side: BorderSide(
                                color: isSelected
                                    ? const Color(0xFFE5C158)
                                    : const Color(0xFFE5C158)
                                    .withValues(alpha: 0.55),
                              ),
                              labelStyle: TextStyle(
                                color: isSelected
                                    ? AppColors.richBrown
                                    : const Color(0xFFFDF8F2),
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      _metricTile('Males', '$maleAttendanceTotal'),
                      const SizedBox(width: 8),
                      _metricTile('Females', '$femaleAttendanceTotal'),
                      const SizedBox(width: 8),
                      _metricTile('Reflections', '$monthReflectionTotal'),
                      const SizedBox(width: 8),
                      _metricTile('Completion', '$monthCompletionRate%'),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      Text(
                        'Date-Wise Analytics (${_selectedRoom == 'All' ? 'All Rooms' : 'Room $_selectedRoom'} • ${_selectedGender == 'All' ? 'All' : '${_selectedGender}s'})',
                        style: GoogleFonts.playfairDisplay(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppColors.richBrown,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: AppColors.cardWhite,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.bronzeGold),
                            ),
                            child: DropdownButton<int>(
                              value: _selectedMonth,
                              underline: const SizedBox(),
                              icon: const Icon(
                                Icons.calendar_month,
                                size: 18,
                                color: AppColors.richBrown,
                              ),
                              items: List.generate(12, (idx) {
                                final monthNum = idx + 1;
                                return DropdownMenuItem<int>(
                                  value: monthNum,
                                  child: Text(
                                    _monthNames[idx],
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.richBrown,
                                      fontSize: 13,
                                    ),
                                  ),
                                );
                              }),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _selectedMonth = val);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: AppColors.cardWhite,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.bronzeGold),
                            ),
                            child: DropdownButton<int>(
                              value: _selectedYear,
                              underline: const SizedBox(),
                              icon: const Icon(
                                Icons.expand_more,
                                size: 18,
                                color: AppColors.richBrown,
                              ),
                              items: yearOptions.map((yr) {
                                return DropdownMenuItem<int>(
                                  value: yr,
                                  child: Text(
                                    '$yr',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.richBrown,
                                      fontSize: 13,
                                    ),
                                  ),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _selectedYear = val);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: (daysInMonth * 36.0).clamp(
                        MediaQuery.of(context).size.width - 40,
                        1400.0,
                      ),
                      child: MonthlyAttendanceHistogram(
                        months: dateLabels,
                        attendanceCounts: dailyAtt,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: (daysInMonth * 36.0).clamp(
                        MediaQuery.of(context).size.width - 40,
                        1400.0,
                      ),
                      child: ReflectionPercentageBarChart(
                        months: dateLabels,
                        percentages: reflectionPercentages,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _metricTile(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.bronzeGold.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: GoogleFonts.playfairDisplay(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.richBrown,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}

class _WhatsAppIcon extends StatelessWidget {
  final double size;
  const _WhatsAppIcon({this.size = 22});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _WhatsAppLogoPainter(),
    );
  }
}

class _WhatsAppLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bubblePaint = Paint()
      ..color = const Color(0xFF25D366)
      ..style = PaintingStyle.fill;

    final path = Path()
      ..addOval(Rect.fromLTWH(w * 0.06, h * 0.04, w * 0.88, h * 0.86))
      ..moveTo(w * 0.22, h * 0.78)
      ..lineTo(w * 0.08, h * 0.96)
      ..lineTo(w * 0.34, h * 0.86)
      ..close();

    canvas.drawPath(path, bubblePaint);

    final phonePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.11
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final handset = Path()
      ..moveTo(w * 0.36, h * 0.32)
      ..cubicTo(
        w * 0.33,
        h * 0.48,
        w * 0.50,
        h * 0.64,
        w * 0.66,
        h * 0.61,
      );

    canvas.drawPath(handset, phonePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}