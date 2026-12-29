import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_theme.dart';

class FacultyDutiesScreen extends StatefulWidget {
  const FacultyDutiesScreen({super.key});

  @override
  State<FacultyDutiesScreen> createState() => _FacultyDutiesScreenState();
}

class _FacultyDutiesScreenState extends State<FacultyDutiesScreen> {
  final _facultyNameCtrl = TextEditingController();
  final _facultyTitleCtrl = TextEditingController();
  final _studentNameCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  DateTime _eventDate = DateTime.now();
  String _selectedRole = 'Faculty'; // 'Faculty' or 'Student'
  bool _isSaving = false;

  // Class checkboxes
  final Map<String, bool> _selectedClasses = {
    'C1.5 • Males': true,
    'C1.5 • Females': false,
    'C1.7 • Males': false,
    'C1.7 • Females': false,
  };

  // Student duty checkboxes for inviting faculty
  final Map<String, bool> _selectedDuties = {
    'Send Formal Invitation': true,
    'Welcome & Reception': false,
    'Room & Seating Setup': false,
    'Refreshments': false,
    'Hosting / Moderation': false,
    'Follow-up & Thank You Note': false,
  };

  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? 'default';

  CollectionReference get _dutiesRef => FirebaseFirestore.instance
      .collection('users')
      .doc(_uid)
      .collection('faculty_duties');

  String get _formattedDate => DateFormat('yyyy-MM-dd').format(_eventDate);

  @override
  void dispose() {
    _facultyNameCtrl.dispose();
    _facultyTitleCtrl.dispose();
    _studentNameCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  List<String> get _activeClasses => _selectedClasses.entries
      .where((e) => e.value)
      .map((e) => e.key)
      .toList();

  List<String> get _activeDuties => _selectedDuties.entries
      .where((e) => e.value)
      .map((e) => e.key)
      .toList();

  Future<void> _saveRecord() async {
    final activeClasses = _activeClasses;
    final activeDuties = _activeDuties;

    if (activeClasses.isEmpty) {
      _showSnack('Please check at least one class.');
      return;
    }

    if (_selectedRole == 'Faculty' && _facultyNameCtrl.text.trim().isEmpty) {
      _showSnack('Enter the faculty member name to invite.');
      return;
    }

    if (_selectedRole == 'Student' && _studentNameCtrl.text.trim().isEmpty) {
      _showSnack('Enter the student name assigned to this duty.');
      return;
    }

    setState(() => _isSaving = true);

    try {
      await _dutiesRef.add({
        'role': _selectedRole,
        'facultyName': _facultyNameCtrl.text.trim(),
        'facultyTitle': _facultyTitleCtrl.text.trim(),
        'studentName': _studentNameCtrl.text.trim(),
        'classes': activeClasses,
        'duties': activeDuties,
        'notes': _notesCtrl.text.trim(),
        'date': _formattedDate,
        'status': 'Pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      _facultyNameCtrl.clear();
      _facultyTitleCtrl.clear();
      _studentNameCtrl.clear();
      _notesCtrl.clear();

      if (!mounted) return;
      _showSnack(
        _selectedRole == 'Faculty'
            ? 'Faculty invitation & assigned student duties saved!'
            : 'Student duty assignment saved!',
      );
    } catch (e) {
      if (!mounted) return;
      _showSnack('Error saving: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _shareViaWhatsApp(Map<String, dynamic> data) {
    final role = (data['role'] ?? 'Faculty').toString();
    final faculty = (data['facultyName'] ?? '').toString();
    final title = (data['facultyTitle'] ?? '').toString();
    final student = (data['studentName'] ?? '').toString();
    final classes = (data['classes'] as List? ?? []).join(', ');
    final duties = (data['duties'] as List? ?? []).join('\n• ');
    final date = (data['date'] ?? '').toString();
    final notes = (data['notes'] ?? '').toString();

    final buffer = StringBuffer()
      ..writeln('*Quran Reflection Journey — Faculty Invite & Duties*')
      ..writeln('📅 *Date:* $date')
      ..writeln('🏫 *Classes:* $classes');

    if (role == 'Faculty' || faculty.isNotEmpty) {
      buffer.writeln(
          '👨‍🏫 *Faculty:* $faculty${title.isNotEmpty ? ' ($title)' : ''}');
    }
    if (student.isNotEmpty) {
      buffer.writeln('🎓 *Assigned Student(s):* $student');
    }
    if (duties.isNotEmpty) {
      buffer.writeln('\n*Duties:*\n• $duties');
    }
    if (notes.isNotEmpty) {
      buffer.writeln('\n*Notes:* $notes');
    }

    launchUrl(
      Uri.parse(
        'https://wa.me/?text=${Uri.encodeComponent(buffer.toString())}',
      ),
      mode: LaunchMode.externalApplication,
    );
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red.shade800 : AppColors.richBrown,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.parchmentLight,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Role Selection Card: Student vs Faculty
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.richBrown,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Select Role to Manage',
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          avatar: Icon(
                            Icons.school,
                            size: 18,
                            color: _selectedRole == 'Student'
                                ? AppColors.richBrown
                                : const Color(0xFFFDF8F2),
                          ),
                          label: const SizedBox(
                            width: double.infinity,
                            child: Text('Student', textAlign: TextAlign.center),
                          ),
                          selected: _selectedRole == 'Student',
                          color: WidgetStateProperty.all(
                            _selectedRole == 'Student'
                                ? const Color(0xFFE5C158)
                                : const Color(0xFF4A2E1B),
                          ),
                          checkmarkColor: AppColors.richBrown,
                          labelStyle: TextStyle(
                            color: _selectedRole == 'Student'
                                ? AppColors.richBrown
                                : const Color(0xFFFDF8F2),
                            fontWeight: FontWeight.bold,
                          ),
                          onSelected: (_) =>
                              setState(() => _selectedRole = 'Student'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ChoiceChip(
                          avatar: Icon(
                            Icons.badge_outlined,
                            size: 18,
                            color: _selectedRole == 'Faculty'
                                ? AppColors.richBrown
                                : const Color(0xFFFDF8F2),
                          ),
                          label: const SizedBox(
                            width: double.infinity,
                            child: Text('Faculty', textAlign: TextAlign.center),
                          ),
                          selected: _selectedRole == 'Faculty',
                          color: WidgetStateProperty.all(
                            _selectedRole == 'Faculty'
                                ? const Color(0xFFE5C158)
                                : const Color(0xFF4A2E1B),
                          ),
                          checkmarkColor: AppColors.richBrown,
                          labelStyle: TextStyle(
                            color: _selectedRole == 'Faculty'
                                ? AppColors.richBrown
                                : const Color(0xFFFDF8F2),
                            fontWeight: FontWeight.bold,
                          ),
                          onSelected: (_) =>
                              setState(() => _selectedRole = 'Faculty'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Form Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.bronzeGold.withValues(alpha: 0.45),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _selectedRole == 'Faculty'
                            ? 'Invite Faculty Member'
                            : 'Assign Student Duty',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: AppColors.richBrown,
                        ),
                      ),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.calendar_today, size: 15),
                        label: Text(
                          _formattedDate,
                          style: const TextStyle(fontSize: 12),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.richBrown,
                          side: const BorderSide(color: AppColors.bronzeGold),
                        ),
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _eventDate,
                            firstDate: DateTime(2023),
                            lastDate: DateTime(2030),
                          );
                          if (picked != null) {
                            setState(() => _eventDate = picked);
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (_selectedRole == 'Faculty') ...[
                    TextField(
                      controller: _facultyNameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Faculty Name',
                        prefixIcon:
                        Icon(Icons.person, color: AppColors.richBrown),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _facultyTitleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Designation / Department (Optional)',
                        prefixIcon:
                        Icon(Icons.work_outline, color: AppColors.richBrown),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],

                  TextField(
                    controller: _studentNameCtrl,
                    decoration: InputDecoration(
                      labelText: _selectedRole == 'Faculty'
                          ? 'Assigned Student(s) for Hosting / Invite'
                          : 'Student Name',
                      prefixIcon:
                      const Icon(Icons.school, color: AppColors.richBrown),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Respective Class Checkboxes
                  const Text(
                    'Select Respective Class(es)',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: AppColors.richBrown,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    runSpacing: 0,
                    children: _selectedClasses.keys.map((className) {
                      return SizedBox(
                        width: 165,
                        child: CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          controlAffinity: ListTileControlAffinity.leading,
                          activeColor: AppColors.richBrown,
                          title: Text(
                            className,
                            style: const TextStyle(fontSize: 13),
                          ),
                          value: _selectedClasses[className],
                          onChanged: (val) => setState(
                                () => _selectedClasses[className] = val ?? false,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const Divider(height: 20),

                  // Duties Checkboxes
                  const Text(
                    'Assign Duties (to Invite & Host Faculty)',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: AppColors.richBrown,
                    ),
                  ),
                  const SizedBox(height: 4),
                  ..._selectedDuties.keys.map((duty) {
                    return CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      controlAffinity: ListTileControlAffinity.leading,
                      activeColor: AppColors.richBrown,
                      title: Text(duty, style: const TextStyle(fontSize: 13)),
                      value: _selectedDuties[duty],
                      onChanged: (val) =>
                          setState(() => _selectedDuties[duty] = val ?? false),
                    );
                  }),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _notesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Additional Notes / Instructions (Optional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.richBrown,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: _isSaving ? null : _saveRecord,
                      icon: const Icon(Icons.save_alt, size: 18),
                      label: Text(
                        _isSaving
                            ? 'Saving...'
                            : (_selectedRole == 'Faculty'
                            ? 'Save Faculty Invite & Duties'
                            : 'Save Student Duty'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Saved Assignments List
            Text(
              'Scheduled Invites & Assigned Duties',
              style: GoogleFonts.playfairDisplay(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.richBrown,
              ),
            ),
            const SizedBox(height: 10),
            StreamBuilder<QuerySnapshot>(
              stream:
              _dutiesRef.orderBy('createdAt', descending: true).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.cardWhite,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'No faculty invitations or student duties assigned yet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54),
                    ),
                  );
                }

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map<String, dynamic>? ?? {};
                    final role = (data['role'] ?? 'Faculty').toString();
                    final faculty = (data['facultyName'] ?? '').toString();
                    final student = (data['studentName'] ?? '').toString();
                    final date = (data['date'] ?? '').toString();
                    final classes = (data['classes'] as List? ?? []).join(', ');
                    final duties = (data['duties'] as List? ?? []).join(' • ');
                    final isDone = (data['status'] ?? 'Pending') == 'Done';

                    return Card(
                      color: AppColors.cardWhite,
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: AppColors.bronzeGold.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: role == 'Faculty'
                                        ? AppColors.richBrown
                                        : const Color(0xFFE5C158),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    role,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: role == 'Faculty'
                                          ? Colors.white
                                          : AppColors.richBrown,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  date,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.black54,
                                  ),
                                ),
                                const Spacer(),
                                Checkbox(
                                  activeColor: Colors.green.shade700,
                                  value: isDone,
                                  onChanged: (val) => doc.reference.update({
                                    'status': (val ?? false) ? 'Done' : 'Pending',
                                  }),
                                ),
                                IconButton(
                                  icon: Icon(
                                    Icons.delete_outline,
                                    color: Colors.red.shade700,
                                    size: 20,
                                  ),
                                  onPressed: () => doc.reference.delete(),
                                ),
                              ],
                            ),
                            if (faculty.isNotEmpty)
                              Text(
                                'Faculty: $faculty',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.richBrown,
                                  fontSize: 14,
                                ),
                              ),
                            if (student.isNotEmpty)
                              Text(
                                'Student(s): $student',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            const SizedBox(height: 4),
                            Text(
                              'Classes: $classes',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.black87,
                              ),
                            ),
                            if (duties.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  'Duties: $duties',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.black54,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF25D366),
                                  side: const BorderSide(
                                    color: Color(0xFF25D366),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                ),
                                icon: const Icon(Icons.chat, size: 16),
                                label: const Text(
                                  'Share on WhatsApp',
                                  style: TextStyle(fontSize: 12),
                                ),
                                onPressed: () => _shareViaWhatsApp(data),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}