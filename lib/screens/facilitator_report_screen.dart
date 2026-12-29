import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/surah_list.dart';
import '../models/facilitator_report_model.dart';
import '../services/cloudinary_service.dart';
import '../services/excel_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';

class FacilitatorReportScreen extends StatefulWidget {
  const FacilitatorReportScreen({super.key});

  @override
  State<FacilitatorReportScreen> createState() =>
      _FacilitatorReportScreenState();
}

class _FacilitatorReportScreenState extends State<FacilitatorReportScreen> {
  final _firestoreService = FirestoreService();

  final _facilitatorCtrl = TextEditingController();
  final _recitorCtrl = TextEditingController();
  final _ayahRangeCtrl = TextEditingController();
  final _presentCtrl = TextEditingController();
  final _absentCtrl = TextEditingController();
  final _leaveCtrl = TextEditingController();
  final _highlightsCtrl = TextEditingController();
  final _challengesCtrl = TextEditingController();
  final _nextPlanCtrl = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  String _selectedRoom = 'C1.5';
  String _selectedGender = 'Male';
  SurahInfo? _selectedSurah;
  int _sessionRating = 5; // 1–5 Star Rating
  bool _isSaving = false;

  static const List<String> _excelHeaders = [
    'Date',
    'Room',
    'Class',
    'Facilitator Name',
    'Recitation Lead',
    'Surah Covered',
    'Ayah Range',
    'Present',
    'Absent',
    'Leave',
    'Session Rating',
    'Key Highlights',
    'Challenges Faced',
    'Next Session Plan',
  ];

  String get _formattedDate => DateFormat('yyyy-MM-dd').format(_selectedDate);
  String get _genderLabel => _selectedGender == 'Male' ? 'Males' : 'Females';

  String _ratingLabel(int rating) {
    switch (rating) {
      case 1:
        return 'Needs Improvement (1/5)';
      case 2:
        return 'Fair Session (2/5)';
      case 3:
        return 'Good Session (3/5)';
      case 4:
        return 'Very Engaging (4/5)';
      case 5:
      default:
        return 'Outstanding Session (5/5)';
    }
  }

  @override
  void dispose() {
    _facilitatorCtrl.dispose();
    _recitorCtrl.dispose();
    _ayahRangeCtrl.dispose();
    _presentCtrl.dispose();
    _absentCtrl.dispose();
    _leaveCtrl.dispose();
    _highlightsCtrl.dispose();
    _challengesCtrl.dispose();
    _nextPlanCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitReport() async {
    if (_facilitatorCtrl.text.trim().isEmpty || _selectedSurah == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter Facilitator Name and select a Surah.'),
          backgroundColor: AppColors.richBrown,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    final messenger = ScaffoldMessenger.of(context);

    final surahTitle = '${_selectedSurah!.number}. ${_selectedSurah!.name}';
    final ayahRange = _ayahRangeCtrl.text.trim().isEmpty
        ? '1-${_selectedSurah!.totalAyahs}'
        : _ayahRangeCtrl.text.trim();

    final report = FacilitatorReport(
      date: _formattedDate,
      room: _selectedRoom,
      gender: _selectedGender,
      facilitatorName: _facilitatorCtrl.text.trim(),
      recitationLead: _recitorCtrl.text.trim().isEmpty
          ? 'N/A'
          : _recitorCtrl.text.trim(),
      surahCovered: surahTitle,
      ayahRange: ayahRange,
      totalPresent: int.tryParse(_presentCtrl.text.trim()) ?? 0,
      totalAbsent: int.tryParse(_absentCtrl.text.trim()) ?? 0,
      totalLeave: int.tryParse(_leaveCtrl.text.trim()) ?? 0,
      sessionRating: _sessionRating,
      keyHighlights: _highlightsCtrl.text.trim(),
      challengesFaced: _challengesCtrl.text.trim(),
      nextSessionPlan: _nextPlanCtrl.text.trim(),
    );

    try {
      await FirebaseFirestore.instance
          .collection('facilitator_reports')
          .add({
        ...report.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      final file = await ExcelService.appendAndSaveExcel(
        fileName: 'QRJ_Facilitator_Reports',
        sheetName: 'Reports',
        headers: _excelHeaders,
        rowValues: report.toExcelRow(),
      );

      final cloudUrl = await CloudinaryService.uploadExcelFile(
        file: file,
        folderName: 'facilitator_report',
      );

      await _firestoreService.logReportMetadata(
        reportType: 'facilitator_report',
        fileName: 'QRJ_Facilitator_Reports.xlsx',
        cloudinaryUrl: cloudUrl ?? '',
        details: report.toMap(),
      );

      _facilitatorCtrl.clear();
      _recitorCtrl.clear();
      _ayahRangeCtrl.clear();
      _presentCtrl.clear();
      _absentCtrl.clear();
      _leaveCtrl.clear();
      _highlightsCtrl.clear();
      _challengesCtrl.clear();
      _nextPlanCtrl.clear();

      if (!mounted) return;
      setState(() {
        _selectedSurah = null;
        _sessionRating = 5;
      });

      _showShareReportDialog(report);
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Error saving facilitator report: $e'),
          backgroundColor: Colors.red.shade800,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showShareReportDialog(FacilitatorReport report) {
    final stars = '⭐' * report.sessionRating;
    final msg = StringBuffer()
      ..writeln('*Quran Reflection Journey — Facilitator Report*')
      ..writeln('📅 *Date:* ${report.date}')
      ..writeln(
          '🏫 *Room:* ${report.room} (${report.gender == 'Female' ? 'Females' : 'Males'})')
      ..writeln('👤 *Facilitator:* ${report.facilitatorName}')
      ..writeln('🎙️ *Recitation Lead:* ${report.recitationLead}')
      ..writeln('📖 *Surah:* ${report.surahCovered} (Ayahs ${report.ayahRange})')
      ..writeln(
          '👥 *Attendance:* Present: ${report.totalPresent} | Absent: ${report.totalAbsent} | Leave: ${report.totalLeave}')
      ..writeln('🌟 *Session Rating:* $stars (${report.sessionRating}/5)');

    if (report.keyHighlights.isNotEmpty) {
      msg.writeln('✨ *Highlights:* ${report.keyHighlights}');
    }
    if (report.challengesFaced.isNotEmpty) {
      msg.writeln('⚠️ *Challenges:* ${report.challengesFaced}');
    }
    if (report.nextSessionPlan.isNotEmpty) {
      msg.writeln('📌 *Next Session Plan:* ${report.nextSessionPlan}');
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardWhite,
        title: Text(
          'Report Submitted',
          style: GoogleFonts.playfairDisplay(
            fontWeight: FontWeight.bold,
            color: AppColors.richBrown,
          ),
        ),
        content: const Text(
          'Facilitator report saved! Would you like to share it on WhatsApp?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Done'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF25D366),
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.chat, size: 18),
            label: const Text('Share to WhatsApp'),
            onPressed: () {
              Navigator.pop(ctx);
              launchUrl(
                Uri.parse(
                    'https://wa.me/?text=${Uri.encodeComponent(msg.toString())}'),
                mode: LaunchMode.externalApplication,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStarRatingCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.bronzeGold.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Rate Session Engagement & Flow',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppColors.richBrown,
                ),
              ),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE5C158).withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$_sessionRating / 5',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: AppColors.richBrown,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) {
              final starValue = index + 1;
              final isSelected = starValue <= _sessionRating;
              return IconButton(
                iconSize: 36,
                splashRadius: 24,
                tooltip: '$starValue Star${starValue > 1 ? 's' : ''}',
                onPressed: () => setState(() => _sessionRating = starValue),
                icon: Icon(
                  isSelected ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: isSelected
                      ? const Color(0xFFD4AF37)
                      : AppColors.bronzeGold.withValues(alpha: 0.45),
                ),
              );
            }),
          ),
          Center(
            child: Text(
              _ratingLabel(_sessionRating),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.richBrown,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.parchmentLight,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Facilitator Session Report',
              style: GoogleFonts.playfairDisplay(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.richBrown,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Room $_selectedRoom • $_genderLabel',
              style: const TextStyle(fontSize: 13, color: Colors.black54),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text(_formattedDate),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.richBrown,
                      side: const BorderSide(color: AppColors.bronzeGold),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _selectedDate,
                        firstDate: DateTime(2023),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) {
                        setState(() => _selectedDate = picked);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: AppColors.cardWhite,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.bronzeGold),
                    ),
                    child: DropdownButton<String>(
                      value: _selectedRoom,
                      isExpanded: true,
                      underline: const SizedBox(),
                      items: const [
                        DropdownMenuItem(
                            value: 'C1.5', child: Text('Room C1.5')),
                        DropdownMenuItem(
                            value: 'C1.7', child: Text('Room C1.7')),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedRoom = val);
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: AppColors.cardWhite,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.bronzeGold),
                    ),
                    child: DropdownButton<String>(
                      value: _selectedGender,
                      isExpanded: true,
                      underline: const SizedBox(),
                      items: const [
                        DropdownMenuItem(value: 'Male', child: Text('Males')),
                        DropdownMenuItem(
                            value: 'Female', child: Text('Females')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedGender = val);
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _facilitatorCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Facilitator Name',
                      filled: true,
                      fillColor: AppColors.cardWhite,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _recitorCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Recitation Lead',
                      filled: true,
                      fillColor: AppColors.cardWhite,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownSearch<SurahInfo>(
              items: (filter, _) {
                final q = filter.trim().toLowerCase();
                if (q.isEmpty) return kQuranSurahs;
                return kQuranSurahs.where((s) {
                  return s.number.toString() == q ||
                      s.name.toLowerCase().contains(q) ||
                      s.meaning.toLowerCase().contains(q);
                }).toList();
              },
              selectedItem: _selectedSurah,
              itemAsString: (SurahInfo s) => s.displayLabel,
              compareFn: (a, b) => a.number == b.number,
              popupProps: PopupProps.menu(
                showSearchBox: true,
                searchFieldProps: const TextFieldProps(
                  decoration: InputDecoration(
                    hintText: 'Search Surah...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                ),
                menuProps: MenuProps(
                  backgroundColor: AppColors.cardWhite,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              decoratorProps: const DropDownDecoratorProps(
                decoration: InputDecoration(
                  labelText: 'Surah Covered (1–114)',
                  prefixIcon: Icon(Icons.menu_book, color: AppColors.richBrown),
                  filled: true,
                  fillColor: AppColors.cardWhite,
                  border: OutlineInputBorder(),
                ),
              ),
              onChanged: (SurahInfo? surah) {
                setState(() {
                  _selectedSurah = surah;
                  if (surah != null) {
                    _ayahRangeCtrl.text = '1-${surah.totalAyahs}';
                  }
                });
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _ayahRangeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Ayah Range',
                      filled: true,
                      fillColor: AppColors.cardWhite,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _presentCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Present',
                      filled: true,
                      fillColor: AppColors.cardWhite,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _absentCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Absent',
                      filled: true,
                      fillColor: AppColors.cardWhite,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _leaveCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Leave',
                      filled: true,
                      fillColor: AppColors.cardWhite,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Interactive 5-Star Rating Widget
            _buildStarRatingCard(),
            const SizedBox(height: 14),
            TextField(
              controller: _highlightsCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Key Session Highlights & Reflections',
                alignLabelWithHint: true,
                filled: true,
                fillColor: AppColors.cardWhite,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _challengesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Challenges / Follow-up Needed (Optional)',
                alignLabelWithHint: true,
                filled: true,
                fillColor: AppColors.cardWhite,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nextPlanCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Plan for Next Session',
                alignLabelWithHint: true,
                filled: true,
                fillColor: AppColors.cardWhite,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _submitReport,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.richBrown,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.assignment_turned_in),
                label: Text(
                  _isSaving
                      ? 'Submitting Report...'
                      : 'Submit Facilitator Report',
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Recent Submitted Reports',
              style: GoogleFonts.playfairDisplay(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.richBrown,
              ),
            ),
            const SizedBox(height: 10),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('facilitator_reports')
                  .orderBy('createdAt', descending: true)
                  .limit(20)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'No facilitator reports submitted yet.',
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
                    final report = FacilitatorReport.fromMap(doc.id, data);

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
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${report.surahCovered} • Room ${report.room} (${report.gender == 'Female' ? 'Females' : 'Males'})',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: AppColors.richBrown,
                                    ),
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: List.generate(5, (i) {
                                    return Icon(
                                      i < report.sessionRating
                                          ? Icons.star_rounded
                                          : Icons.star_outline_rounded,
                                      size: 18,
                                      color: const Color(0xFFD4AF37),
                                    );
                                  }),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Facilitator: ${report.facilitatorName} • Date: ${report.date}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.black54,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Present: ${report.totalPresent} | Absent: ${report.totalAbsent} | Leave: ${report.totalLeave}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.richBrown,
                              ),
                            ),
                            if (report.keyHighlights.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                report.keyHighlights,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ],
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