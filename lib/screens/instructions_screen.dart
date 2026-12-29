import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants/app_constants.dart';
import '../theme/app_theme.dart';

class InstructionsScreen extends StatefulWidget {
  const InstructionsScreen({super.key});

  @override
  State<InstructionsScreen> createState() => _InstructionsScreenState();
}

class _InstructionsScreenState extends State<InstructionsScreen> {
  int _secondsRemaining = 30 * 60;
  Timer? _timer;
  bool _isRunning = false;

  final _steps = const [
    {
      'step': '1. Opening Recitation & Tafseer',
      'detail':
      'Recitation at the start of which the Tafseer is being played to ground the session.',
    },
    {
      'step': '2. 30-Minute QRJ Playlist',
      'detail':
      '30 min QRJ Playlist is the course content for the session.',
    },
    {
      'step': '3. Self-Check Moments',
      'detail':
      'Self check moments to ask from the attendees to do a self analysis.',
    },
    {
      'step': '4. Task from Today\'s Module',
      'detail':
      'Task from today\'s Module is given by facilitator to the Students of Quran.',
    },
  ];

  final _corePrinciples = const [
    {
      'title': 'Mind Reset',
      'desc':
      'Throughout the journey, students are reminded of their intention: Why are we here?',
    },
    {
      'title': 'The Quran Speaks to You',
      'desc':
      'Every ayah becomes a personal mirror for reflection, growth, and transformation.',
    },
    {
      'title': 'Ruku-by-Ruku Structure',
      'desc':
      'Each Ruku is explored through its central theme, practical life application, and a clear Core Message that students can carry beyond the session.',
    },
    {
      'title': 'Reflective Tafseer Style',
      'desc':
      'The approach focuses on accessible and meaningful reflection rather than heavy scholarly discussion.',
    },
    {
      'title': 'Life Application',
      'desc':
      'Every Ruku concludes with a practical Core Message that connects the Quran\'s lessons directly to the student\'s present life, choices, relationships, and character.',
    },
    {
      'title': 'Self-Check Moment',
      'desc':
      'Students develop a lifelong habit of self-accountability, reflection, and examining themselves before Allah.',
    },
  ];

  void _toggleTimer() {
    if (_isRunning) {
      _timer?.cancel();
      setState(() => _isRunning = false);
    } else {
      setState(() => _isRunning = true);
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (_secondsRemaining > 0) {
          setState(() => _secondsRemaining--);
        } else {
          timer.cancel();
          setState(() => _isRunning = false);
        }
      });
    }
  }

  String get _formattedTime {
    final mins = (_secondsRemaining ~/ 60).toString().padLeft(2, '0');
    final secs = (_secondsRemaining % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Instructions & Program Guide')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. 30-Minute QRJ Playlist Timer
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.darkMahogany, AppColors.richBrown],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                const Text(
                  '30-Min QRJ Playlist Timer',
                  style: TextStyle(
                    color: AppColors.warmAmber,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _formattedTime,
                  style: const TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.bold,
                    color: AppColors.sandCream,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _toggleTimer,
                      icon: Icon(_isRunning ? Icons.pause : Icons.play_arrow),
                      label: Text(_isRunning ? 'Pause' : 'Start 30m Timer'),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.sandCream,
                        side: const BorderSide(color: AppColors.sandCream),
                      ),
                      onPressed: () => launchUrl(
                        Uri.parse(AppConstants.qrjPlaylistUrl),
                        mode: LaunchMode.externalApplication,
                      ),
                      icon: const Icon(Icons.playlist_play),
                      label: const Text('Open Playlist'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // 2. Facilitator Instructions Section
          Text(
            'Instructions for Facilitators',
            style: GoogleFonts.playfairDisplay(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.richBrown,
            ),
          ),
          const SizedBox(height: 10),
          ...List.generate(_steps.length, (index) {
            final item = _steps[index];
            return Card(
              color: AppColors.cardWhite,
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                leading: CircleAvatar(
                  backgroundColor: AppColors.bronzeGold,
                  foregroundColor: Colors.white,
                  child: Text('${index + 1}'),
                ),
                title: Text(
                  item['step']!,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.richBrown,
                  ),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(item['detail']!),
                ),
              ),
            );
          }),

          const Divider(color: AppColors.sandCream, height: 32, thickness: 1.5),

          // 3. About the Program Section
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.cardWhite,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.bronzeGold, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'About the Program',
                  style: GoogleFonts.playfairDisplay(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.richBrown,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Quran Reflection Journey is a structured, immersive programme designed to help students build a deep and living relationship with the Quran—one para at a time.',
                  style: TextStyle(height: 1.5, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 10),
                const Text(
                  'This programme is now available for educational institutions as a fully supported, ready-to-run course at no cost. Whether you are joining as an individual learner or bringing the programme to your school, college, university, or educational centre, you can take part in this complete Quranic reflection journey.',
                  style: TextStyle(height: 1.5, color: Colors.black87),
                ),
                const SizedBox(height: 16),
                const Text(
                  'The Complete Journey Covers:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.richBrown,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 10),
                const Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _ProgramStatChip(icon: Icons.menu_book, label: '30 Paras of the Complete Quran'),
                    _ProgramStatChip(icon: Icons.format_list_numbered, label: '558 Rukus'),
                    _ProgramStatChip(icon: Icons.schedule, label: 'Approximately 47.6 Hours'),
                    _ProgramStatChip(icon: Icons.calendar_month, label: 'Flexible Academic Delivery'),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          // 4. Core Principles Section
          Text(
            'Core Principles',
            style: GoogleFonts.playfairDisplay(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.richBrown,
            ),
          ),
          const SizedBox(height: 12),
          ..._corePrinciples.map(
                (principle) => Card(
              color: AppColors.cardWhite,
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: AppColors.sandCream, width: 1.2),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.auto_awesome, color: AppColors.bronzeGold, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            principle['title']!,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: AppColors.richBrown,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      principle['desc']!,
                      style: const TextStyle(height: 1.45, color: Colors.black87),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _ProgramStatChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _ProgramStatChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.parchmentLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.sandCream),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.bronzeGold),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.darkMahogany,
              ),
            ),
          ),
        ],
      ),
    );
  }
}