class FacilitatorReport {
  final String id;
  final String date;
  final String room;
  final String gender;
  final String facilitatorName;
  final String recitationLead;
  final String surahCovered;
  final String ayahRange;
  final int totalPresent;
  final int totalAbsent;
  final int totalLeave;
  final int sessionRating; // 1 to 5 stars
  final String keyHighlights;
  final String challengesFaced;
  final String nextSessionPlan;

  FacilitatorReport({
    this.id = '',
    required this.date,
    required this.room,
    required this.gender,
    required this.facilitatorName,
    required this.recitationLead,
    required this.surahCovered,
    required this.ayahRange,
    required this.totalPresent,
    required this.totalAbsent,
    required this.totalLeave,
    this.sessionRating = 5,
    required this.keyHighlights,
    required this.challengesFaced,
    required this.nextSessionPlan,
  });

  Map<String, dynamic> toMap() {
    return {
      'date': date,
      'room': room,
      'gender': gender,
      'facilitatorName': facilitatorName,
      'recitationLead': recitationLead,
      'surahCovered': surahCovered,
      'ayahRange': ayahRange,
      'totalPresent': totalPresent,
      'totalAbsent': totalAbsent,
      'totalLeave': totalLeave,
      'sessionRating': sessionRating,
      'keyHighlights': keyHighlights,
      'challengesFaced': challengesFaced,
      'nextSessionPlan': nextSessionPlan,
    };
  }

  factory FacilitatorReport.fromMap(String id, Map<String, dynamic> map) {
    return FacilitatorReport(
      id: id,
      date: (map['date'] ?? '').toString(),
      room: (map['room'] ?? 'C1.5').toString(),
      gender: (map['gender'] ?? 'Male').toString(),
      facilitatorName: (map['facilitatorName'] ?? '').toString(),
      recitationLead: (map['recitationLead'] ?? '').toString(),
      surahCovered: (map['surahCovered'] ?? '').toString(),
      ayahRange: (map['ayahRange'] ?? '').toString(),
      totalPresent: int.tryParse((map['totalPresent'] ?? 0).toString()) ?? 0,
      totalAbsent: int.tryParse((map['totalAbsent'] ?? 0).toString()) ?? 0,
      totalLeave: int.tryParse((map['totalLeave'] ?? 0).toString()) ?? 0,
      sessionRating: int.tryParse((map['sessionRating'] ?? 5).toString()) ?? 5,
      keyHighlights: (map['keyHighlights'] ?? '').toString(),
      challengesFaced: (map['challengesFaced'] ?? '').toString(),
      nextSessionPlan: (map['nextSessionPlan'] ?? '').toString(),
    );
  }

  List<dynamic> toExcelRow() {
    return [
      date,
      room,
      gender == 'Female' ? 'Females' : 'Males',
      facilitatorName,
      recitationLead,
      surahCovered,
      ayahRange,
      totalPresent,
      totalAbsent,
      totalLeave,
      '$sessionRating / 5 ★',
      keyHighlights,
      challengesFaced,
      nextSessionPlan,
    ];
  }
}