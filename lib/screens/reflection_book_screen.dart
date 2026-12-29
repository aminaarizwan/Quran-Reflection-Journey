import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/surah_list.dart';
import '../services/cloudinary_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import 'past_reflections_screen.dart';

class ReflectionBookScreen extends StatefulWidget {
  const ReflectionBookScreen({super.key});

  @override
  State<ReflectionBookScreen> createState() => _ReflectionBookScreenState();
}

class _ReflectionBookScreenState extends State<ReflectionBookScreen> {
  final _firestoreService = FirestoreService();

  final _studentNameCtrl = TextEditingController();
  final _regNoCtrl = TextEditingController();
  final _ayahRangeCtrl = TextEditingController();
  final _coreMessageCtrl = TextEditingController();
  final _personalAppCtrl = TextEditingController();
  final _actionItemCtrl = TextEditingController();

  SurahInfo? _selectedSurah;
  DateTime _sessionDate = DateTime.now();
  String _selectedRoom = 'C1.5';
  String _selectedGender = 'Male';
  Uint8List? _photoBytes;
  String _photoFileName = '';
  bool _isSaving = false;

  @override
  void dispose() {
    _studentNameCtrl.dispose();
    _regNoCtrl.dispose();
    _ayahRangeCtrl.dispose();
    _coreMessageCtrl.dispose();
    _personalAppCtrl.dispose();
    _actionItemCtrl.dispose();
    super.dispose();
  }

  String get _formattedDate => DateFormat('yyyy-MM-dd').format(_sessionDate);
  String get _formattedTime => DateFormat('hh:mm a').format(DateTime.now());
  String get _genderLabel => _selectedGender == 'Male' ? 'Males' : 'Females';

  String _extractRoom(Map<String, dynamic> d) {
    final explicit = (d['room'] ?? '').toString().trim();
    if (explicit.isNotEmpty) return explicit;
    final name = (d['studentName'] ?? '').toString();
    if (name.contains('C1.7')) return 'C1.7';
    return 'C1.5';
  }

  String _extractGender(Map<String, dynamic> d) {
    final explicit = (d['gender'] ?? '').toString().trim();
    if (explicit.isNotEmpty) return explicit;
    final name = (d['studentName'] ?? '').toString();
    if (name.contains('Females')) return 'Female';
    return 'Male';
  }

  Future<void> _pickReflectionPhoto() async {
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
        _photoBytes = picked.bytes;
        _photoFileName = picked.name;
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

  /// Quick Save: Uploads ONLY the reflection picture to Cloudinary & saves to Firestore.
  Future<void> _saveReflectionPhotoOnly() async {
    if (_photoBytes == null || _isSaving) return;

    setState(() => _isSaving = true);
    final messenger = ScaffoldMessenger.of(context);

    final surahTitle = _selectedSurah != null
        ? '${_selectedSurah!.number}. ${_selectedSurah!.name}'
        : 'Reflection Photo Note';
    final ayahRange = _ayahRangeCtrl.text.trim().isEmpty
        ? (_selectedSurah != null ? '1-${_selectedSurah!.totalAyahs}' : 'Photo')
        : _ayahRangeCtrl.text.trim();
    final studentName = _studentNameCtrl.text.trim().isEmpty
        ? 'Group Reflection Photo (Room $_selectedRoom • $_genderLabel)'
        : _studentNameCtrl.text.trim();
    final coreMessage = _coreMessageCtrl.text.trim().isEmpty
        ? 'Saved reflection picture ($_photoFileName) — view attached image.'
        : _coreMessageCtrl.text.trim();

    try {
      final uploadedPhotoUrl = await CloudinaryService.uploadImageBytes(
        bytes: _photoBytes!,
        fileName: _photoFileName,
        folderName: 'reflections',
      );

      await _firestoreService.addReflection(
        studentName: studentName,
        regNo: _regNoCtrl.text.trim().toUpperCase(),
        room: _selectedRoom,
        gender: _selectedGender,
        surah: surahTitle,
        ayahRange: ayahRange,
        coreMessage: coreMessage,
        personalApplication: _personalAppCtrl.text.trim(),
        actionItem: _actionItemCtrl.text.trim(),
        sessionDate: _formattedDate,
        sessionTime: _formattedTime,
        photoUrl: uploadedPhotoUrl,
      );

      if (!mounted) return;
      setState(() {
        _photoBytes = null;
        _photoFileName = '';
      });

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Picture uploaded to Cloudinary & saved for Room $_selectedRoom ($_genderLabel)!',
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

  /// Full Save: Saves the full typed reflection AND optional picture together.
  Future<void> _submitReflection() async {
    if (_selectedSurah == null || _coreMessageCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Select a Surah and enter Core Message, or use "Save Picture Only" above.',
          ),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    final surahTitle = '${_selectedSurah!.number}. ${_selectedSurah!.name}';
    final ayahRange = _ayahRangeCtrl.text.trim().isEmpty
        ? '1-${_selectedSurah!.totalAyahs}'
        : _ayahRangeCtrl.text.trim();
    final studentName = _studentNameCtrl.text.trim().isEmpty
        ? 'Group Reflection (Room $_selectedRoom • $_genderLabel)'
        : _studentNameCtrl.text.trim();
    final regNo = _regNoCtrl.text.trim().toUpperCase();
    final coreMessage = _coreMessageCtrl.text.trim();
    final personalApp = _personalAppCtrl.text.trim();
    final actionItem = _actionItemCtrl.text.trim();

    try {
      String uploadedPhotoUrl = '';
      if (_photoBytes != null) {
        uploadedPhotoUrl = await CloudinaryService.uploadImageBytes(
          bytes: _photoBytes!,
          fileName: _photoFileName,
          folderName: 'reflections',
        );
      }

      await _firestoreService.addReflection(
        studentName: studentName,
        regNo: regNo,
        room: _selectedRoom,
        gender: _selectedGender,
        surah: surahTitle,
        ayahRange: ayahRange,
        coreMessage: coreMessage,
        personalApplication: personalApp,
        actionItem: actionItem,
        sessionDate: _formattedDate,
        sessionTime: _formattedTime,
        photoUrl: uploadedPhotoUrl,
      );

      _studentNameCtrl.clear();
      _regNoCtrl.clear();
      _ayahRangeCtrl.clear();
      _coreMessageCtrl.clear();
      _personalAppCtrl.clear();
      _actionItemCtrl.clear();
      setState(() {
        _selectedSurah = null;
        _photoBytes = null;
        _photoFileName = '';
      });

      if (!mounted) return;
      _showShareDialog(
        surah: surahTitle,
        ayahRange: ayahRange,
        coreMessage: coreMessage,
        personalApp: personalApp,
        actionItem: actionItem,
        photoUrl: uploadedPhotoUrl,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save reflection: $e'),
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

  /// Displays all saved reflection photos uploaded for the currently selected Room & Class (Males or Females)
  Widget _buildClassSavedPicturesStrip() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestoreService.streamReflections(),
      builder: (context, snapshot) {
        final allDocs = snapshot.data?.docs ?? [];
        final matchingPhotoDocs = allDocs.where((doc) {
          final data = doc.data() as Map<String, dynamic>? ?? {};
          final photoUrl = (data['photoUrl'] ?? '').toString().trim();
          final docGender = _extractGender(data);
          final docRoom = _extractRoom(data);
          return photoUrl.isNotEmpty &&
              docGender == _selectedGender &&
              docRoom == _selectedRoom;
        }).toList();

        if (matchingPhotoDocs.isEmpty) {
          return const SizedBox.shrink();
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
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
                      'Saved Reflection Pictures • Room $_selectedRoom ($_genderLabel) — ${matchingPhotoDocs.length}',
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
                height: 142,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: matchingPhotoDocs.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final doc = matchingPhotoDocs[index];
                    final data = doc.data() as Map<String, dynamic>? ?? {};
                    final photoUrl = (data['photoUrl'] ?? '').toString();
                    final date = (data['sessionDate'] ?? '').toString();
                    final time = (data['sessionTime'] ?? '').toString();
                    final surah =
                    (data['surah'] ?? 'Reflection Photo').toString();

                    return GestureDetector(
                      onTap: () => _openFullPhotoDialog(
                        photoUrl: photoUrl,
                        title: surah,
                        subtitle:
                        'Room $_selectedRoom ($_genderLabel) • $date $time',
                      ),
                      child: Container(
                        width: 150,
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
                                  height: 95,
                                  width: 150,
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
                                      '$surah\n$date',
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
                                        .deleteReflection(doc.id),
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

  void _showShareDialog({
    required String surah,
    required String ayahRange,
    required String coreMessage,
    required String personalApp,
    required String actionItem,
    String photoUrl = '',
  }) {
    final msg = StringBuffer()
      ..writeln('*Quran Reflection Journey — Session Summary*')
      ..writeln('Date: $_formattedDate | Room: $_selectedRoom ($_genderLabel)')
      ..writeln('*Surah:* $surah (Ayahs $ayahRange)')
      ..writeln('*Core Message:* $coreMessage');
    if (personalApp.isNotEmpty) {
      msg.writeln('*Personal Application:* $personalApp');
    }
    if (actionItem.isNotEmpty) {
      msg.writeln('*Weekly Action Item:* $actionItem');
    }
    if (photoUrl.startsWith('http')) {
      msg.writeln('*Reflection Photo:* $photoUrl');
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardWhite,
        title: Text(
          'Reflection Saved',
          style: GoogleFonts.playfairDisplay(
            fontWeight: FontWeight.bold,
            color: AppColors.richBrown,
          ),
        ),
        content: const Text(
          'Share this formatted reflection summary with the WhatsApp group?',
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

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Session Reflection Book',
                style: GoogleFonts.playfairDisplay(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.richBrown,
                ),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.auto_stories, size: 16),
                label: const Text('Archive'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.richBrown,
                  side: const BorderSide(color: AppColors.richBrown),
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PastReflectionsScreen(),
                  ),
                ),
              ),
            ],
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
                      initialDate: _sessionDate,
                      firstDate: DateTime(2023),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) setState(() => _sessionDate = picked);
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
                      DropdownMenuItem(value: 'C1.5', child: Text('Room C1.5')),
                      DropdownMenuItem(value: 'C1.7', child: Text('Room C1.7')),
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
                      DropdownMenuItem(value: 'Female', child: Text('Females')),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedGender = val);
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Quick Reflection Picture Upload & Instant Save Card
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.cardWhite,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.bronzeGold.withValues(alpha: 0.65),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.add_a_photo_outlined,
                      color: AppColors.richBrown,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _photoBytes != null
                                ? 'Selected: $_photoFileName'
                                : 'Quick Reflection Picture ($_selectedRoom $_genderLabel)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: AppColors.richBrown,
                            ),
                          ),
                          const Text(
                            'Save photo immediately now & write text later',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE5C158),
                        foregroundColor: AppColors.richBrown,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                      ),
                      onPressed: _pickReflectionPhoto,
                      icon: const Icon(Icons.upload_file, size: 16),
                      label: Text(
                          _photoBytes == null ? 'Choose Photo' : 'Change'),
                    ),
                    if (_photoBytes != null)
                      IconButton(
                        tooltip: 'Remove Picture',
                        icon: Icon(
                          Icons.close,
                          color: Colors.red.shade700,
                          size: 18,
                        ),
                        onPressed: () => setState(() {
                          _photoBytes = null;
                          _photoFileName = '';
                        }),
                      ),
                  ],
                ),
                if (_photoBytes != null) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.memory(
                      _photoBytes!,
                      height: 160,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.richBrown,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                    onPressed: _isSaving ? null : _saveReflectionPhotoOnly,
                    icon: const Icon(Icons.bookmark_added, size: 18),
                    label: Text(
                      _isSaving
                          ? 'Saving Picture...'
                          : 'Save Picture Only (Quick Capture)',
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Live Saved Pictures Gallery for Selected Class (Males or Females)
          _buildClassSavedPicturesStrip(),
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
                  hintText:
                  'Search by Surah name, number (1-114), or meaning...',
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
                labelText: 'Select Surah (1–114)',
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
                  decoration: InputDecoration(
                    labelText: 'Ayah Range',
                    hintText: _selectedSurah != null
                        ? '1-${_selectedSurah!.totalAyahs}'
                        : 'e.g., 1-10',
                    filled: true,
                    fillColor: AppColors.cardWhite,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _studentNameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Contributor / Group (Optional)',
                    filled: true,
                    fillColor: AppColors.cardWhite,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _coreMessageCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Core Message & Key Takeaways',
              alignLabelWithHint: true,
              filled: true,
              fillColor: AppColors.cardWhite,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _personalAppCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Personal / Group Application',
              alignLabelWithHint: true,
              filled: true,
              fillColor: AppColors.cardWhite,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _actionItemCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Action Item for the Week',
              alignLabelWithHint: true,
              filled: true,
              fillColor: AppColors.cardWhite,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _submitReflection,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.richBrown,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                _isSaving ? 'Saving Reflection...' : 'Save & Share Reflection',
              ),
            ),
          ),
        ],
      ),
    );
  }
}