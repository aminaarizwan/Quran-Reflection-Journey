import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const String _facilitatorUid = 'xVV6gZtBx5ZsWUn9bJ1n';

  String get currentFacilitatorEmail =>
      FirebaseAuth.instance.currentUser?.email ??
          'quranreflectionjourneyy@gmail.com';

  DocumentReference get _userDoc {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? _facilitatorUid;
    return _db.collection('users').doc(uid);
  }

  void _broadcastUpdate(WriteBatch? batch, String title, String message) {
    final notifRef = _userDoc.collection('notifications').doc();
    final payload = {
      'id': notifRef.id,
      'title': title,
      'message': message,
      'date': DateFormat('yyyy-MM-dd • hh:mm a').format(DateTime.now()),
      'createdAt': FieldValue.serverTimestamp(),
    };
    if (batch != null) {
      batch.set(notifRef, payload);
    } else {
      notifRef.set(payload);
    }
  }

  Future<void> recordDeviceLogin({required String platform}) async {
    await _userDoc.set({
      'initialized': true,
      'email': currentFacilitatorEmail,
      'lastLoginAt': FieldValue.serverTimestamp(),
      'lastDevice': platform,
    }, SetOptions(merge: true));
  }

  // ==================== ROOMS ====================

  Stream<List<String>> streamRooms() {
    return _userDoc.collection('rooms').orderBy('name').snapshots().map((snap) {
      final rooms = <String>{'C1.5', 'C1.7'};
      for (final doc in snap.docs) {
        final data = doc.data();
        final name = (data['name'] ?? '').toString().trim();
        if (name.isNotEmpty) rooms.add(name);
      }
      return rooms.toList();
    });
  }

  Future<void> addRoom(String roomName) async {
    final cleaned = roomName.trim();
    if (cleaned.isEmpty) return;

    final batch = _db.batch();
    final roomRef = _userDoc.collection('rooms').doc(cleaned);
    batch.set(
      roomRef,
      {
        'name': cleaned,
        'addedBy': currentFacilitatorEmail,
        'createdAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    _broadcastUpdate(
      batch,
      'New Room Added',
      'Room $cleaned is now available for classes.',
    );

    await batch.commit();
  }

  // ==================== MASTER ROSTER (ROOM + GENDER) ====================

  Stream<QuerySnapshot> streamMasterRoster() {
    return _userDoc.collection('master_roster').orderBy('name').snapshots();
  }

  Future<void> addOrUpdateRosterStudent({
    required String name,
    required String regNo,
    required String defaultRoom,
    required String gender,
  }) async {
    final cleanName = name.trim();
    final cleanReg = regNo.trim().toUpperCase();
    if (cleanName.isEmpty) return;

    final docId = cleanReg.isNotEmpty && cleanReg != 'N/A'
        ? cleanReg.replaceAll(RegExp(r'[^A-Z0-9_-]'), '_')
        : '${cleanName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_-]'), '_')}_${gender.toLowerCase()}';

    await _userDoc.collection('master_roster').doc(docId).set({
      'id': docId,
      'name': cleanName,
      'regNo': cleanReg.isEmpty ? 'N/A' : cleanReg,
      'defaultRoom': defaultRoom.trim(),
      'gender': gender.trim(),
      'updatedBy': currentFacilitatorEmail,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> removeRosterStudent(String id) async {
    await _userDoc.collection('master_roster').doc(id).delete();
  }

  // ==================== REFLECTIONS ====================

  Future<void> addReflection({
    required String studentName,
    required String regNo,
    required String surah,
    required String ayahRange,
    required String coreMessage,
    required String personalApplication,
    required String actionItem,
    required String sessionDate,
    String sessionTime = '',
    String room = 'C1.5',
    String gender = 'Male',
    String photoUrl = '',
  }) async {
    final batch = _db.batch();
    final docRef = _userDoc.collection('reflections').doc();
    batch.set(docRef, {
      'id': docRef.id,
      'studentName': studentName.trim(),
      'regNo': regNo.trim(),
      'room': room.trim(),
      'gender': gender.trim(),
      'surah': surah.trim(),
      'ayahRange': ayahRange.trim(),
      'coreMessage': coreMessage.trim(),
      'personalApplication': personalApplication.trim(),
      'actionItem': actionItem.trim(),
      'sessionDate': sessionDate,
      'sessionTime': sessionTime,
      'photoUrl': photoUrl,
      'facilitator': currentFacilitatorEmail,
      'createdAt': FieldValue.serverTimestamp(),
    });

    _broadcastUpdate(
      batch,
      'New Reflection Saved',
      '${studentName.trim()} ($room • $gender) • Surah ${surah.trim()}',
    );

    await batch.commit();
  }

  Stream<QuerySnapshot> streamReflections() {
    return _userDoc
        .collection('reflections')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<void> deleteReflection(String id) async {
    await _userDoc.collection('reflections').doc(id).delete();
  }

  Future<void> clearAllReflections() async {
    final snap = await _userDoc.collection('reflections').get();
    if (snap.docs.isEmpty) return;
    final batch = _db.batch();
    for (final doc in snap.docs) {
      batch.delete(doc.reference);
    }
    _broadcastUpdate(
      batch,
      'Reflections Cleared',
      'All archived reflections were cleared.',
    );
    await batch.commit();
  }

  // ==================== ATTENDANCE & EXCEL SHEETS ====================

  Future<void> markAttendance({
    required String studentName,
    required String regNo,
    required String room,
    required String gender,
    required String date,
    required String status,
  }) async {
    final docRef = _userDoc.collection('attendance').doc();
    await docRef.set({
      'id': docRef.id,
      'studentName': studentName.trim(),
      'regNo': regNo.trim(),
      'room': room.trim(),
      'gender': gender.trim(),
      'date': date,
      'status': status,
      'facilitator': currentFacilitatorEmail,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> saveAttendanceSheet({
    required String title,
    required String room,
    required String gender,
    required String date,
    required String time,
    required List attendees,
    String photoUrl = '',
  }) async {
    if (attendees.isEmpty) return;

    final batch = _db.batch();
    int presentCount = 0;
    int lateCount = 0;
    int absentCount = 0;
    int maleCount = 0;
    int femaleCount = 0;

    final isPhotoOnly = attendees.length == 1 &&
        ((attendees.first as Map)['regNo'] ?? '').toString() == 'PHOTO-ONLY';

    if (!isPhotoOnly) {
      for (final student in attendees) {
        final row = student as Map;
        final cleanName = (row['name'] ?? '').toString().trim();
        final cleanReg =
        (row['regNo'] ?? 'N/A').toString().trim().toUpperCase();
        final status = (row['status'] ?? 'Present').toString();
        final studentGender = (row['gender'] ?? gender).toString();

        if (status == 'Present') presentCount++;
        if (status == 'Late' || status == 'Leave') lateCount++;
        if (status == 'Absent') absentCount++;

        if (status != 'Absent') {
          if (studentGender == 'Female') {
            femaleCount++;
          } else {
            maleCount++;
          }
        }

        final attRef = _userDoc.collection('attendance').doc();
        batch.set(attRef, {
          'id': attRef.id,
          'studentName': cleanName,
          'regNo': cleanReg,
          'room': room,
          'gender': studentGender,
          'date': date,
          'status': status,
          'facilitator': currentFacilitatorEmail,
          'createdAt': FieldValue.serverTimestamp(),
        });

        if (cleanName.isNotEmpty) {
          final rosterId = cleanReg.isNotEmpty && cleanReg != 'N/A'
              ? cleanReg.replaceAll(RegExp(r'[^A-Z0-9_-]'), '_')
              : '${cleanName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_-]'), '_')}_${studentGender.toLowerCase()}';
          final rosterRef = _userDoc.collection('master_roster').doc(rosterId);
          batch.set(
            rosterRef,
            {
              'id': rosterId,
              'name': cleanName,
              'regNo': cleanReg.isEmpty ? 'N/A' : cleanReg,
              'defaultRoom': room,
              'gender': studentGender,
              'updatedBy': currentFacilitatorEmail,
              'updatedAt': FieldValue.serverTimestamp(),
            },
            SetOptions(merge: true),
          );
        }
      }
    }

    final sheetRef = _userDoc.collection('attendance_sheets').doc();
    batch.set(sheetRef, {
      'id': sheetRef.id,
      'title': title,
      'room': room,
      'gender': gender,
      'date': date,
      'time': time,
      'presentCount': presentCount,
      'lateCount': lateCount,
      'absentCount': absentCount,
      'maleCount': maleCount,
      'femaleCount': femaleCount,
      'totalCount': isPhotoOnly ? 0 : attendees.length,
      'photoUrl': photoUrl,
      'rows': attendees,
      'facilitator': currentFacilitatorEmail,
      'createdAt': FieldValue.serverTimestamp(),
    });

    _broadcastUpdate(
      batch,
      isPhotoOnly ? 'Attendance Photo Saved' : 'Attendance Sheet Saved',
      isPhotoOnly
          ? 'Room $room ($gender • $date) • Quick Photo Capture'
          : 'Room $room ($gender • $date) • M:$maleCount F:$femaleCount',
    );

    await batch.commit();
  }

  Stream<QuerySnapshot> streamAttendance() {
    return _userDoc.collection('attendance').snapshots();
  }

  Stream<QuerySnapshot> streamAttendanceSheets() {
    return _userDoc
        .collection('attendance_sheets')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<void> deleteAttendanceSheet(String id) async {
    await _userDoc.collection('attendance_sheets').doc(id).delete();
  }

  // ==================== FACILITATOR REPORTS ====================

  Future<void> addFacilitatorReport(Map<String, dynamic> reportData) async {
    final docRef = _userDoc.collection('facilitator_reports').doc();
    await docRef.set({
      'id': docRef.id,
      ...reportData,
      'facilitator': currentFacilitatorEmail,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<QuerySnapshot> streamFacilitatorReports() {
    return _userDoc
        .collection('facilitator_reports')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<void> logReportMetadata({
    required String reportType,
    required String fileName,
    required String cloudinaryUrl,
    required Map<String, dynamic> details,
  }) async {
    final batch = _db.batch();
    final docRef = _userDoc.collection('reports').doc();
    batch.set(docRef, {
      'id': docRef.id,
      'reportType': reportType,
      'fileName': fileName,
      'cloudinaryUrl': cloudinaryUrl,
      'details': details,
      'facilitator': currentFacilitatorEmail,
      'createdAt': FieldValue.serverTimestamp(),
    });

    _broadcastUpdate(
      batch,
      'Facilitator Report Updated',
      'Saved $fileName to database.',
    );

    await batch.commit();
  }

  Stream<QuerySnapshot> streamReports() {
    return _userDoc
        .collection('reports')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // ==================== NOTIFICATIONS ====================

  Future<void> addNotification({
    required String title,
    required String message,
    required String date,
  }) async {
    final docRef = _userDoc.collection('notifications').doc();
    await docRef.set({
      'id': docRef.id,
      'title': title.trim(),
      'message': message.trim(),
      'date': date,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<QuerySnapshot> streamNotifications() {
    return _userDoc
        .collection('notifications')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<void> deleteNotification(String id) async {
    await _userDoc.collection('notifications').doc(id).delete();
  }

  Future<void> clearAllNotifications() async {
    final snap = await _userDoc.collection('notifications').get();
    if (snap.docs.isEmpty) return;
    final batch = _db.batch();
    for (final doc in snap.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  // ==================== PROGRAM SETTINGS ====================

  Stream<DocumentSnapshot> streamProgramDetails() {
    return _userDoc.collection('settings').doc('program_info').snapshots();
  }

  Future<void> updateProgramDetails({
    required String mode,
    required String duration,
    required List<String> rooms,
  }) async {
    final batch = _db.batch();
    batch.set(
      _userDoc.collection('settings').doc('program_info'),
      {
        'mode': mode,
        'duration': duration,
        'rooms': rooms,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    _broadcastUpdate(
      batch,
      'Program Settings Updated',
      'Rooms: ${rooms.join(", ")} • Duration: $duration',
    );
    await batch.commit();
  }
}