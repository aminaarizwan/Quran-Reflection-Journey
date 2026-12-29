class AttendanceModel {
  final String dateDay;
  final String name;
  final String registrationNo;
  String status; // 'Present', 'Absent', or 'On Leave'

  AttendanceModel({
    required this.dateDay,
    required this.name,
    required this.registrationNo,
    this.status = 'Present',
  });

  List<String> toExcelRow() => [
    dateDay,
    name,
    registrationNo,
    status,
  ];
}