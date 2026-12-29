import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_theme.dart';

class PastReflectionsScreen extends StatefulWidget {
  const PastReflectionsScreen({super.key});

  @override
  State<PastReflectionsScreen> createState() => _PastReflectionsScreenState();
}

class _PastReflectionsScreenState extends State<PastReflectionsScreen> {
  String _filterRoom = 'All';
  String _filterGender = 'All';

  Widget _buildStoredPhotoWidget(
      String photoUrl, {
        double height = 180,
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
          constraints: const BoxConstraints(maxWidth: 640),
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
                _buildStoredPhotoWidget(photoUrl, height: 400),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _shareReflectionWhatsApp(Map<String, dynamic> data) {
    final date = (data['sessionDate'] ?? '').toString();
    final room = (data['room'] ?? 'C1.5').toString();
    final gender = (data['gender'] ?? 'Male').toString();
    final groupLabel = gender == 'Female' ? 'Females' : 'Males';
    final surah = (data['surah'] ?? '').toString();
    final ayahRange = (data['ayahRange'] ?? '').toString();
    final coreMessage = (data['coreMessage'] ?? '').toString();
    final personalApp = (data['personalApplication'] ?? '').toString();
    final actionItem = (data['actionItem'] ?? '').toString();
    final photoUrl = (data['photoUrl'] ?? '').toString();

    final msg = StringBuffer()
      ..writeln('*Quran Reflection Journey — Session Summary*')
      ..writeln('Date: $date | Room: $room ($groupLabel)')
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

    launchUrl(
      Uri.parse('https://wa.me/?text=${Uri.encodeComponent(msg.toString())}'),
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.parchmentLight,
      appBar: AppBar(
        backgroundColor: AppColors.richBrown,
        foregroundColor: Colors.white,
        title: Text(
          'Reflection Archive',
          style: GoogleFonts.playfairDisplay(
            fontWeight: FontWeight.bold,
            color: const Color(0xFFE5C158),
          ),
        ),
      ),
      body: Column(
        children: [
          // Filter bar for Room & Class (Males / Females)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: AppColors.cardWhite,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.bronzeGold),
                    ),
                    child: DropdownButton<String>(
                      value: _filterRoom,
                      isExpanded: true,
                      underline: const SizedBox(),
                      items: const [
                        DropdownMenuItem(value: 'All', child: Text('All Rooms')),
                        DropdownMenuItem(value: 'C1.5', child: Text('Room C1.5')),
                        DropdownMenuItem(value: 'C1.7', child: Text('Room C1.7')),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _filterRoom = val);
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
                      value: _filterGender,
                      isExpanded: true,
                      underline: const SizedBox(),
                      items: const [
                        DropdownMenuItem(
                            value: 'All', child: Text('Males & Females')),
                        DropdownMenuItem(value: 'Male', child: Text('Males Only')),
                        DropdownMenuItem(
                            value: 'Female', child: Text('Females Only')),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _filterGender = val);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('reflections')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final allDocs = snapshot.data?.docs ?? [];
                final filteredDocs = allDocs.where((doc) {
                  final d = doc.data() as Map<String, dynamic>? ?? {};
                  final roomMatch = _filterRoom == 'All' ||
                      (d['room'] ?? '').toString() == _filterRoom;
                  final genderMatch = _filterGender == 'All' ||
                      (d['gender'] ?? 'Male').toString() == _filterGender;
                  return roomMatch && genderMatch;
                }).toList();

                if (filteredDocs.isEmpty) {
                  return const Center(
                    child: Text(
                      'No reflections found for this filter.',
                      style: TextStyle(color: Colors.black54),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filteredDocs.length,
                  itemBuilder: (context, index) {
                    final doc = filteredDocs[index];
                    final data = doc.data() as Map<String, dynamic>? ?? {};
                    final studentName =
                    (data['studentName'] ?? 'Group Reflection').toString();
                    final regNo = (data['regNo'] ?? '').toString();
                    final room = (data['room'] ?? 'C1.5').toString();
                    final gender = (data['gender'] ?? 'Male').toString();
                    final groupLabel =
                    gender == 'Female' ? 'Females' : 'Males';
                    final surah = (data['surah'] ?? '').toString();
                    final ayahRange = (data['ayahRange'] ?? '').toString();
                    final coreMessage =
                    (data['coreMessage'] ?? '').toString();
                    final personalApp =
                    (data['personalApplication'] ?? '').toString();
                    final actionItem = (data['actionItem'] ?? '').toString();
                    final sessionDate =
                    (data['sessionDate'] ?? '').toString();
                    final sessionTime =
                    (data['sessionTime'] ?? '').toString();
                    final photoUrl =
                    (data['photoUrl'] ?? '').toString().trim();

                    return Card(
                      color: AppColors.cardWhite,
                      margin: const EdgeInsets.only(bottom: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: AppColors.bronzeGold.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: AppColors.richBrown,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '$sessionDate${sessionTime.isNotEmpty ? ' • $sessionTime' : ''}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                IconButton(
                                  icon: const Icon(
                                    Icons.share,
                                    color: AppColors.richBrown,
                                    size: 20,
                                  ),
                                  tooltip: 'Share Reflection',
                                  onPressed: () =>
                                      _shareReflectionWhatsApp(data),
                                ),
                                IconButton(
                                  icon: Icon(
                                    Icons.delete_outline,
                                    color: Colors.red.shade700,
                                    size: 20,
                                  ),
                                  tooltip: 'Delete Reflection',
                                  onPressed: () => FirebaseFirestore.instance
                                      .collection('reflections')
                                      .doc(doc.id)
                                      .delete(),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              regNo.isNotEmpty
                                  ? '$studentName ($regNo)'
                                  : studentName,
                              style: GoogleFonts.playfairDisplay(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: AppColors.richBrown,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Surah $surah • Ayah $ayahRange • Room $room ($groupLabel)',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.bronzeGold,
                              ),
                            ),
                            const Divider(height: 18),
                            if (coreMessage.isNotEmpty) ...[
                              RichText(
                                text: TextSpan(
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Colors.black87,
                                    height: 1.4,
                                  ),
                                  children: [
                                    const TextSpan(
                                      text: 'Core Message: ',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.richBrown,
                                      ),
                                    ),
                                    TextSpan(text: coreMessage),
                                  ],
                                ),
                              ),
                            ],
                            if (personalApp.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              RichText(
                                text: TextSpan(
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Colors.black87,
                                    height: 1.4,
                                  ),
                                  children: [
                                    const TextSpan(
                                      text: 'Application: ',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.richBrown,
                                      ),
                                    ),
                                    TextSpan(text: personalApp),
                                  ],
                                ),
                              ),
                            ],
                            if (actionItem.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              RichText(
                                text: TextSpan(
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Colors.black87,
                                    height: 1.4,
                                  ),
                                  children: [
                                    const TextSpan(
                                      text: 'Weekly Action: ',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.richBrown,
                                      ),
                                    ),
                                    TextSpan(text: actionItem),
                                  ],
                                ),
                              ),
                            ],
                            if (photoUrl.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              GestureDetector(
                                onTap: () => _openFullPhotoDialog(
                                  photoUrl: photoUrl,
                                  title: surah.isNotEmpty
                                      ? surah
                                      : studentName,
                                  subtitle:
                                  'Room $room ($groupLabel) • $sessionDate $sessionTime',
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildStoredPhotoWidget(
                                      photoUrl,
                                      height: 200,
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Tap image to view full size',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.black54,
                                      ),
                                    ),
                                  ],
                                ),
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
          ),
        ],
      ),
    );
  }
}