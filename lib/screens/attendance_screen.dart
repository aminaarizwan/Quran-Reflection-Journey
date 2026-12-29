import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/cloudinary_service.dart';
import '../services/excel_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final _nameCtrl = TextEditingController();
  final _regCtrl = TextEditingController();
  final _firestoreService = FirestoreService();

  final List _attendees = [];
  String _selectedRoom = 'C1.5';
  String _selectedGender = 'Male'; // 'Male' or 'Female'
  DateTime _selectedDate = DateTime.now();
  Uint8List? _attendancePhotoBytes;
  String _attendancePhotoName = '';
  bool _isSaving = false;

  String get _formattedDate => DateFormat('yyyy-MM-dd').format(_selectedDate);
  String get _genderLabel => _selectedGender == 'Male' ? 'Males' : 'Females';

  Future<void> _pickAttendancePhoto() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.image,
        withData: true,
        allowMultiple: false,
      );
      if (result == null || result.files.isEmpty) return;

      final picked = result.files.first;
      if (picked.bytes == null) return;

      if (!mounted) return;
      setState(() {
        _attendancePhotoBytes = picked.bytes;
        _attendancePhotoName = picked.name;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not open picker ($e). If on Web, run a full Stop & Run.',
          ),
          backgroundColor: AppColors.richBrown,
        ),
      );
    }
  }

  Future<void> _showAddRoomDialog() async {
    final controller = TextEditingController();
    final newRoom = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.cardWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Add New Room',
          style: TextStyle(
            color: AppColors.richBrown,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Room Name (e.g., C1.8, B2.1)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Colors.black54),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.richBrown,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) {
                Navigator.pop(dialogCtx, text);
              }
            },
            child: const Text('Save Room'),
          ),
        ],
      ),
    );

    if (newRoom != null && newRoom.isNotEmpty) {
      await _firestoreService.addRoom(newRoom);
      if (!mounted) return;
      setState(() => _selectedRoom = newRoom);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Room $newRoom saved and selected!'),
          backgroundColor: AppColors.richBrown,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _addAttendee() {
    final name = _nameCtrl.text.trim();
    final reg = _regCtrl.text.trim().toUpperCase();
    if (name.isEmpty) return;

    setState(() {
      _attendees.add({
        'name': name,
        'regNo': reg.isEmpty ? 'N/A' : reg,
        'status': 'Present',
        'room': _selectedRoom,
        'gender': _selectedGender,
        'date': _formattedDate,
      });
      _nameCtrl.clear();
      _regCtrl.clear();
    });
  }

  void _loadSavedRoomRoster(List masterDocs) {
    int added = 0;
    setState(() {
      for (final doc in masterDocs) {
        final d = doc.data() as Map<String, dynamic>? ?? {};
        final docRoom = (d['defaultRoom'] ?? '').toString();
        final docGender = (d['gender'] ?? 'Male').toString();

        if (docRoom == _selectedRoom && docGender == _selectedGender) {
          final name = (d['name'] ?? '').toString().trim();
          final regNo = (d['regNo'] ?? 'N/A').toString().trim();
          final alreadyExists = _attendees.any((r) {
            final row = r as Map;
            return (regNo.isNotEmpty &&
                regNo != 'N/A' &&
                row['regNo'] == regNo) ||
                row['name']?.toString().toLowerCase() == name.toLowerCase();
          });
          if (!alreadyExists && name.isNotEmpty) {
            _attendees.add({
              'name': name,
              'regNo': regNo.isEmpty ? 'N/A' : regNo,
              'status': 'Present',
              'room': _selectedRoom,
              'gender': _selectedGender,
              'date': _formattedDate,
            });
            added++;
          }
        }
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added > 0
              ? 'Loaded $added $_genderLabel for Room $_selectedRoom (marked Present).'
              : 'All saved $_genderLabel for Room $_selectedRoom are already loaded.',
        ),
        backgroundColor: AppColors.richBrown,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// Quick Save: Saves ONLY the attendance picture to Cloudinary + Firestore.
  Future<void> _saveAttendancePhotoOnly() async {
    if (_attendancePhotoBytes == null || _isSaving) return;

    setState(() => _isSaving = true);
    final messenger = ScaffoldMessenger.of(context);
    final now = DateTime.now();
    final dateStr = _formattedDate;
    final timeStr = DateFormat('hh:mm a').format(now);
    final fileTitle =
        'QRJ_Attendance_Photo_${_selectedRoom}_${_genderLabel}_$dateStr';

    try {
      final uploadedPhotoUrl = await CloudinaryService.uploadImageBytes(
        bytes: _attendancePhotoBytes!,
        fileName: _attendancePhotoName,
        folderName: 'attendance',
      );

      await _firestoreService.saveAttendanceSheet(
        title: fileTitle,
        room: _selectedRoom,
        gender: _selectedGender,
        date: dateStr,
        time: timeStr,
        attendees: [
          {
            'name': 'Photo Record ($_attendancePhotoName)',
            'regNo': 'PHOTO-ONLY',
            'status': 'Present',
            'room': _selectedRoom,
            'gender': _selectedGender,
            'date': dateStr,
          }
        ],
        photoUrl: uploadedPhotoUrl,
      );

      if (!mounted) return;
      setState(() {
        _attendancePhotoBytes = null;
        _attendancePhotoName = '';
      });

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Picture uploaded to Cloudinary & saved for $_selectedRoom ($_genderLabel)!',
          ),
          backgroundColor: AppColors.richBrown,
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Upload error: $e'),
          backgroundColor: Colors.red.shade800,
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  /// Full Save: Saves the attendee roster AND optional picture together.
  Future<void> _saveAttendanceInstantly() async {
    if (_attendees.isEmpty || _isSaving) return;

    setState(() => _isSaving = true);
    final messenger = ScaffoldMessenger.of(context);
    final now = DateTime.now();
    final dateStr = _formattedDate;
    final timeStr = DateFormat('hh:mm a').format(now);
    final fileTitle = 'QRJ_Attendance_${_selectedRoom}_${_genderLabel}_$dateStr';
    final snapshotList =
    _attendees.map((e) => Map<String, String>.from(e as Map)).toList();

    try {
      String uploadedPhotoUrl = '';
      if (_attendancePhotoBytes != null) {
        uploadedPhotoUrl = await CloudinaryService.uploadImageBytes(
          bytes: _attendancePhotoBytes!,
          fileName: _attendancePhotoName,
          folderName: 'attendance',
        );
      }

      await _firestoreService.saveAttendanceSheet(
        title: fileTitle,
        room: _selectedRoom,
        gender: _selectedGender,
        date: dateStr,
        time: timeStr,
        attendees: snapshotList,
        photoUrl: uploadedPhotoUrl,
      );

      if (!mounted) return;
      setState(() {
        _attendees.clear();
        _attendancePhotoBytes = null;
        _attendancePhotoName = '';
      });

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Saved Room $_selectedRoom ($_genderLabel) attendance sheet!',
          ),
          backgroundColor: AppColors.richBrown,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Error saving attendance: $e'),
          backgroundColor: Colors.red.shade800,
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _buildStoredPhotoWidget(
      String photoUrl, {
        double height = 140,
        double? width = double.infinity,
      }) {
    if (photoUrl.isEmpty) return const SizedBox.shrink();
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: photoUrl.startsWith('data:image')
          ? Image.memory(
        base64Decode(photoUrl.split(',').last),
        height: height,
        width: width,
        fit: BoxFit.cover,
      )
          : Image.network(
        photoUrl,
        height: height,
        width: width,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          height: height,
          width: width,
          color: Colors.black12,
          alignment: Alignment.center,
          child: const Icon(Icons.broken_image, color: Colors.black45),
        ),
      ),
    );
  }

  void _openFullPhotoDialog({
    required String photoUrl,
    required String title,
    required String subtitle,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.cardWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: AppColors.richBrown,
                            ),
                          ),
                          Text(
                            subtitle,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _buildStoredPhotoWidget(photoUrl, height: 380),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatAttendanceShareMessage({
    required String title,
    required String room,
    required String gender,
    required String date,
    String time = '',
    String photoUrl = '',
    required List rows,
  }) {
    int presentCount = 0;
    int leaveCount = 0;
    int absentCount = 0;
    final groupLabel = gender == 'Female' ? 'Females' : 'Males';

    final buffer = StringBuffer()
      ..writeln('*Quran Reflection Journey - Attendance Sheet*')
      ..writeln('📄 *Sheet:* $title.xlsx')
      ..writeln('🏫 *Room:* $room ($groupLabel)')
      ..writeln('📅 *Date:* $date${time.isNotEmpty ? ' ($time)' : ''}')
      ..writeln('👥 *Total:* ${rows.length}')
      ..writeln('');

    for (int i = 0; i < rows.length; i++) {
      final r = Map<String, dynamic>.from(rows[i] as Map);
      final name = (r['name'] ?? '').toString();
      final regNo = (r['regNo'] ?? 'N/A').toString();
      final status = (r['status'] ?? 'Present').toString();

      if (status == 'Present') presentCount++;
      if (status == 'Leave' || status == 'Late') leaveCount++;
      if (status == 'Absent') absentCount++;

      buffer.writeln('${i + 1}. $name ($regNo) — *$status*');
    }

    buffer
      ..writeln('')
      ..writeln(
        '✅ Present: $presentCount | 📝 Leave: $leaveCount | ❌ Absent: $absentCount',
      );

    if (photoUrl.startsWith('http')) {
      buffer.writeln('📸 *Attendance Photo:* $photoUrl');
    }

    return buffer.toString();
  }

  void _showShareAttendanceSheet({
    required String title,
    required String room,
    required String gender,
    required String date,
    String time = '',
    String photoUrl = '',
    required List rows,
  }) {
    if (rows.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add at least one attendee before sharing.'),
          backgroundColor: AppColors.richBrown,
        ),
      );
      return;
    }

    final text = _formatAttendanceShareMessage(
      title: title,
      room: room,
      gender: gender,
      date: date,
      time: time,
      photoUrl: photoUrl,
      rows: rows,
    );

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.parchmentLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Text(
                    'Share Attendance Sheet',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.richBrown,
                    ),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const SizedBox(
                    width: 40,
                    height: 40,
                    child: Center(child: _WhatsAppLogoIcon(size: 36)),
                  ),
                  title: const Text(
                    'WhatsApp',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Send attendance roster on WhatsApp'),
                  onTap: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    Navigator.pop(sheetContext);
                    final whatsappUri = Uri.parse(
                      'https://wa.me/?text=${Uri.encodeComponent(text)}',
                    );
                    final launched = await launchUrl(
                      whatsappUri,
                      mode: LaunchMode.externalApplication,
                    );
                    if (!launched) {
                      await Clipboard.setData(ClipboardData(text: text));
                      messenger.showSnackBar(
                        const SnackBar(
                          content:
                          Text('Copied to clipboard! Paste in WhatsApp.'),
                          backgroundColor: AppColors.richBrown,
                        ),
                      );
                    }
                  },
                ),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.richBrown,
                    child:
                    Icon(Icons.share, color: Color(0xFFE5C158), size: 20),
                  ),
                  title: const Text(
                    'More Apps (Outlook, Teams, Email, etc.)',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Open device & browser share menu'),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    await Share.share(text, subject: '$title ($date)');
                  },
                ),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                    AppColors.bronzeGold.withValues(alpha: 0.25),
                    child: const Icon(Icons.copy,
                        color: AppColors.richBrown, size: 20),
                  ),
                  title: const Text(
                    'Copy Attendance Summary',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Copy full roster to clipboard'),
                  onTap: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    Navigator.pop(sheetContext);
                    await Clipboard.setData(ClipboardData(text: text));
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('Attendance list copied to clipboard!'),
                        backgroundColor: AppColors.richBrown,
                      ),
                    );
                  },
                ),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                    AppColors.bronzeGold.withValues(alpha: 0.25),
                    child: const Icon(
                      Icons.table_view,
                      color: AppColors.richBrown,
                      size: 20,
                    ),
                  ),
                  title: const Text(
                    'Download Excel File (.xlsx)',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle:
                  const Text('Save spreadsheet locally to attach anywhere'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    ExcelService.downloadAttendanceSheet(
                      fileName: title,
                      room: '$room (${gender == 'Female' ? 'Females' : 'Males'})',
                      date: date,
                      rows: rows,
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openSheetPreviewDialog(Map<String, dynamic> sheetData) {
    final rows = sheetData['rows'] as List? ?? [];
    final title = (sheetData['title'] ?? 'Attendance Sheet').toString();
    final room = (sheetData['room'] ?? 'C1.5').toString();
    final gender = (sheetData['gender'] ?? 'Male').toString();
    final date = (sheetData['date'] ?? '').toString();
    final time = (sheetData['time'] ?? '').toString();
    final photoUrl = (sheetData['photoUrl'] ?? '').toString();

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.cardWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680, maxHeight: 600),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$title.xlsx',
                        style: GoogleFonts.playfairDisplay(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.richBrown,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                Text(
                  'Room $room (${gender == 'Female' ? 'Females' : 'Males'}) • $date • $time',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
                if (photoUrl.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _buildStoredPhotoWidget(photoUrl, height: 180),
                ],
                const SizedBox(height: 12),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.vertical,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        headingRowColor: WidgetStateProperty.all(
                          AppColors.richBrown,
                        ),
                        headingTextStyle: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                        columns: const [
                          DataColumn(label: Text('#')),
                          DataColumn(label: Text('Attendee Name')),
                          DataColumn(label: Text('Reg No')),
                          DataColumn(label: Text('Status')),
                        ],
                        rows: List.generate(rows.length, (i) {
                          final r = Map<String, dynamic>.from(rows[i] as Map);
                          return DataRow(
                            cells: [
                              DataCell(Text('${i + 1}')),
                              DataCell(Text((r['name'] ?? '').toString())),
                              DataCell(Text((r['regNo'] ?? '').toString())),
                              DataCell(
                                  Text((r['status'] ?? 'Present').toString())),
                            ],
                          );
                        }),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _showShareAttendanceSheet(
                            title: title,
                            room: room,
                            gender: gender,
                            date: date,
                            time: time,
                            photoUrl: photoUrl,
                            rows: rows,
                          );
                        },
                        icon: const Icon(Icons.share, size: 18),
                        label: const Text('Share'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => ExcelService.downloadAttendanceSheet(
                          fileName: title,
                          room:
                          '$room (${gender == 'Female' ? 'Females' : 'Males'})',
                          date: date,
                          rows: rows,
                        ),
                        icon: const Icon(Icons.download, size: 18),
                        label: const Text('Download .xlsx'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _regCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.parchmentLight,
        body: Column(
          children: [
            Container(
              color: AppColors.richBrown,
              child: const TabBar(
                indicatorColor: Color(0xFFE5C158),
                labelColor: Color(0xFFE5C158),
                unselectedLabelColor: Color(0xFFFDF8F2),
                tabs: [
                  Tab(
                      icon: Icon(Icons.person_add_alt_1),
                      text: 'Take Attendance'),
                  Tab(icon: Icon(Icons.table_view), text: 'Saved Excel Sheets'),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _buildTakeAttendanceTab(),
                  _buildSavedExcelSheetsTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClassSavedAttendancePicturesStrip() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestoreService.streamAttendanceSheets(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        final matchingPhotos = docs.where((doc) {
          final d = doc.data() as Map<String, dynamic>? ?? {};
          final photoUrl = (d['photoUrl'] ?? '').toString().trim();
          final docRoom = (d['room'] ?? 'C1.5').toString();
          final docGender = (d['gender'] ?? 'Male').toString();
          return photoUrl.isNotEmpty &&
              docRoom == _selectedRoom &&
              docGender == _selectedGender;
        }).toList();

        if (matchingPhotos.isEmpty) {
          return const SizedBox.shrink();
        }

        return Container(
          margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.cardWhite,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.bronzeGold.withValues(alpha: 0.45),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.photo_library_outlined,
                    size: 18,
                    color: AppColors.richBrown,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Saved Attendance Pictures • Room $_selectedRoom ($_genderLabel) — ${matchingPhotos.length}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppColors.richBrown,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 135,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: matchingPhotos.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final doc = matchingPhotos[index];
                    final d = doc.data() as Map<String, dynamic>? ?? {};
                    final photoUrl = (d['photoUrl'] ?? '').toString();
                    final date = (d['date'] ?? '').toString();
                    final time = (d['time'] ?? '').toString();

                    return GestureDetector(
                      onTap: () => _openFullPhotoDialog(
                        photoUrl: photoUrl,
                        title: 'Attendance Sheet Photo',
                        subtitle:
                        'Room $_selectedRoom ($_genderLabel) • $date $time',
                      ),
                      child: Container(
                        width: 145,
                        decoration: BoxDecoration(
                          color: AppColors.parchmentLight,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.bronzeGold.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(9),
                                ),
                                child: _buildStoredPhotoWidget(
                                  photoUrl,
                                  height: 90,
                                  width: 145,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 4),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '$date\n$time',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.richBrown,
                                      ),
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () => _firestoreService
                                        .deleteAttendanceSheet(doc.id),
                                    child: Icon(
                                      Icons.delete_outline,
                                      size: 16,
                                      color: Colors.red.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTakeAttendanceTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestoreService.streamMasterRoster(),
      builder: (context, rosterSnap) {
        final masterDocs = rosterSnap.data?.docs ?? [];
        final roomGenderSavedCount = masterDocs.where((d) {
          final data = d.data() as Map<String, dynamic>? ?? {};
          return (data['defaultRoom'] ?? '') == _selectedRoom &&
              (data['gender'] ?? 'Male') == _selectedGender;
        }).length;

        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header: Title + Room Dropdown (with Add Room) + Gender + Date
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Text(
                      'Session Roster',
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.richBrown,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Dynamic Room Dropdown with Add Room
                        StreamBuilder<List<String>>(
                          stream: _firestoreService.streamRooms(),
                          builder: (context, roomSnap) {
                            final rooms = roomSnap.data ?? ['C1.5', 'C1.7'];
                            final currentRoom = rooms.contains(_selectedRoom)
                                ? _selectedRoom
                                : rooms.first;

                            return Container(
                              padding:
                              const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: AppColors.cardWhite,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.bronzeGold),
                              ),
                              child: DropdownButton<String>(
                                value: currentRoom,
                                underline: const SizedBox(),
                                icon: const Icon(
                                  Icons.meeting_room_outlined,
                                  size: 18,
                                  color: AppColors.richBrown,
                                ),
                                items: [
                                  ...rooms.map(
                                        (room) => DropdownMenuItem<String>(
                                      value: room,
                                      child: Text(
                                        'Room $room',
                                        style: const TextStyle(
                                          color: AppColors.richBrown,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const DropdownMenuItem<String>(
                                    value: '__ADD_ROOM__',
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.add_circle_outline,
                                          size: 18,
                                          color: AppColors.richBrown,
                                        ),
                                        SizedBox(width: 6),
                                        Text(
                                          'Add Room',
                                          style: TextStyle(
                                            color: AppColors.richBrown,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val == '__ADD_ROOM__') {
                                    _showAddRoomDialog();
                                  } else if (val != null) {
                                    setState(() => _selectedRoom = val);
                                  }
                                },
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 8),
                        // Date Picker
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
                              initialDate: _selectedDate,
                              firstDate: DateTime(2023),
                              lastDate: DateTime(2030),
                            );
                            if (picked != null) {
                              setState(() => _selectedDate = picked);
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Gender Toggle
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const SizedBox(
                          width: double.infinity,
                          child: Text('Males', textAlign: TextAlign.center),
                        ),
                        selected: _selectedGender == 'Male',
                        color: WidgetStateProperty.all(
                          _selectedGender == 'Male'
                              ? AppColors.richBrown
                              : AppColors.cardWhite,
                        ),
                        checkmarkColor: const Color(0xFFE5C158),
                        labelStyle: TextStyle(
                          color: _selectedGender == 'Male'
                              ? Colors.white
                              : AppColors.richBrown,
                          fontWeight: FontWeight.bold,
                        ),
                        onSelected: (_) =>
                            setState(() => _selectedGender = 'Male'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ChoiceChip(
                        label: const SizedBox(
                          width: double.infinity,
                          child: Text('Females', textAlign: TextAlign.center),
                        ),
                        selected: _selectedGender == 'Female',
                        color: WidgetStateProperty.all(
                          _selectedGender == 'Female'
                              ? AppColors.richBrown
                              : AppColors.cardWhite,
                        ),
                        checkmarkColor: const Color(0xFFE5C158),
                        labelStyle: TextStyle(
                          color: _selectedGender == 'Female'
                              ? Colors.white
                              : AppColors.richBrown,
                          fontWeight: FontWeight.bold,
                        ),
                        onSelected: (_) =>
                            setState(() => _selectedGender = 'Female'),
                      ),
                    ),
                  ],
                ),
              ),

              // Load Saved Roster Button
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: OutlinedButton.icon(
                  onPressed: roomGenderSavedCount == 0
                      ? null
                      : () => _loadSavedRoomRoster(masterDocs),
                  icon: const Icon(Icons.group_add_outlined, size: 18),
                  label: Text(
                    'Load Saved $_genderLabel for Room $_selectedRoom ($roomGenderSavedCount)',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.richBrown,
                    side: const BorderSide(color: AppColors.bronzeGold),
                  ),
                ),
              ),

              // Add Attendee Card
              Container(
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.cardWhite,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.bronzeGold.withValues(alpha: 0.45),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: _nameCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Student Name',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _regCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Reg No',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.richBrown,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 14),
                          ),
                          onPressed: _addAttendee,
                          child: const Icon(Icons.add),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Optional Photo Attachment Row
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: _pickAttendancePhoto,
                          icon: const Icon(Icons.camera_alt_outlined, size: 18),
                          label: Text(
                            _attendancePhotoBytes == null
                                ? 'Attach Sheet Photo'
                                : 'Change Photo',
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.richBrown,
                            side: const BorderSide(color: AppColors.bronzeGold),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (_attendancePhotoBytes != null) ...[
                          Expanded(
                            child: Text(
                              _attendancePhotoName,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.black54,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Remove photo',
                            icon: Icon(Icons.close,
                                size: 18, color: Colors.red.shade700),
                            onPressed: () => setState(() {
                              _attendancePhotoBytes = null;
                              _attendancePhotoName = '';
                            }),
                          ),
                        ],
                      ],
                    ),
                    if (_attendancePhotoBytes != null) ...[
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.memory(
                          _attendancePhotoBytes!,
                          height: 140,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed:
                          _isSaving ? null : _saveAttendancePhotoOnly,
                          icon: const Icon(Icons.cloud_upload_outlined,
                              size: 18),
                          label: Text(
                            _isSaving
                                ? 'Uploading...'
                                : 'Save Photo Only to DB',
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.richBrown,
                            side: const BorderSide(color: AppColors.richBrown),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Saved Pictures Strip for this Room + Gender
              _buildClassSavedAttendancePicturesStrip(),

              // Current Roster List
              if (_attendees.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No students added yet. Add manually or load the saved roster.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black54),
                  ),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _attendees.length,
                  itemBuilder: (context, index) {
                    final row = _attendees[index] as Map;
                    final status = (row['status'] ?? 'Present').toString();

                    return Card(
                      color: AppColors.cardWhite,
                      margin: const EdgeInsets.only(bottom: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: AppColors.bronzeGold.withValues(alpha: 0.35),
                        ),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.richBrown,
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(
                          (row['name'] ?? '').toString(),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.richBrown,
                          ),
                        ),
                        subtitle: Text(
                          '${row['regNo']} • Room ${row['room']}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            DropdownButton<String>(
                              value: status,
                              underline: const SizedBox(),
                              items: ['Present', 'Late', 'Leave', 'Absent']
                                  .map(
                                    (s) => DropdownMenuItem<String>(
                                  value: s,
                                  child: Text(
                                    s,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: s == 'Present'
                                          ? Colors.green.shade800
                                          : (s == 'Absent'
                                          ? Colors.red.shade800
                                          : Colors.orange.shade800),
                                    ),
                                  ),
                                ),
                              )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => row['status'] = val);
                                }
                              },
                            ),
                            IconButton(
                              icon: Icon(Icons.delete_outline,
                                  color: Colors.red.shade700, size: 20),
                              onPressed: () =>
                                  setState(() => _attendees.removeAt(index)),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

              // Save / Share Action Buttons
              if (_attendees.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _showShareAttendanceSheet(
                            title:
                            'QRJ_Attendance_${_selectedRoom}_${_genderLabel}_$_formattedDate',
                            room: _selectedRoom,
                            gender: _selectedGender,
                            date: _formattedDate,
                            rows: _attendees,
                          ),
                          icon: const Icon(Icons.share, size: 18),
                          label: const Text('Share'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.richBrown,
                            side: const BorderSide(color: AppColors.richBrown),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed:
                          _isSaving ? null : _saveAttendanceInstantly,
                          icon: const Icon(Icons.save_alt, size: 18),
                          label: Text(_isSaving ? 'Saving...' : 'Save Sheet'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.richBrown,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSavedExcelSheetsTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestoreService.streamAttendanceSheets(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No saved attendance sheets yet.',
                style: TextStyle(color: Colors.black54),
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data() as Map<String, dynamic>? ?? {};
            final title = (data['title'] ?? 'Attendance Sheet').toString();
            final room = (data['room'] ?? 'C1.5').toString();
            final gender = (data['gender'] ?? 'Male').toString();
            final date = (data['date'] ?? '').toString();
            final time = (data['time'] ?? '').toString();
            final present = data['presentCount'] ?? 0;
            final absent = data['absentCount'] ?? 0;
            final total = data['totalCount'] ?? 0;
            final photoUrl = (data['photoUrl'] ?? '').toString();
            final rows = data['rows'] as List? ?? [];

            return Card(
              color: AppColors.cardWhite,
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: AppColors.bronzeGold.withValues(alpha: 0.4),
                ),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(14),
                leading: const CircleAvatar(
                  backgroundColor: AppColors.richBrown,
                  child: Icon(Icons.table_view, color: Color(0xFFE5C158)),
                ),
                title: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                    color: AppColors.richBrown,
                  ),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Room $room (${gender == 'Female' ? 'Females' : 'Males'}) • $date $time\nPresent: $present | Absent: $absent | Total: $total',
                    style: const TextStyle(fontSize: 12, height: 1.35),
                  ),
                ),
                trailing: PopupMenuButton<String>(
                  onSelected: (val) {
                    if (val == 'view') {
                      _openSheetPreviewDialog(data);
                    } else if (val == 'share') {
                      _showShareAttendanceSheet(
                        title: title,
                        room: room,
                        gender: gender,
                        date: date,
                        time: time,
                        photoUrl: photoUrl,
                        rows: rows,
                      );
                    } else if (val == 'download') {
                      ExcelService.downloadAttendanceSheet(
                        fileName: title,
                        room:
                        '$room (${gender == 'Female' ? 'Females' : 'Males'})',
                        date: date,
                        rows: rows,
                      );
                    } else if (val == 'delete') {
                      _firestoreService.deleteAttendanceSheet(doc.id);
                    }
                  },
                  itemBuilder: (ctx) => [
                    const PopupMenuItem(value: 'view', child: Text('Preview')),
                    const PopupMenuItem(value: 'share', child: Text('Share')),
                    const PopupMenuItem(
                        value: 'download', child: Text('Download .xlsx')),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        'Delete',
                        style: TextStyle(color: Colors.red.shade700),
                      ),
                    ),
                  ],
                ),
                onTap: () => _openSheetPreviewDialog(data),
              ),
            );
          },
        );
      },
    );
  }
}

class _WhatsAppLogoIcon extends StatelessWidget {
  final double size;
  const _WhatsAppLogoIcon({this.size = 24});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _WhatsAppPainter(),
    );
  }
}

class _WhatsAppPainter extends CustomPainter {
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