class ReflectionModel {
  final String dateDay;
  final String name;
  final String registrationNo;
  final String surah;
  final String ayatRukuNo;
  final String classTime;
  final String reflection;

  ReflectionModel({
    required this.dateDay,
    required this.name,
    required this.registrationNo,
    required this.surah,
    required this.ayatRukuNo,
    required this.classTime,
    required this.reflection,
  });

  List<String> toExcelRow() => [
    dateDay,
    name,
    registrationNo,
    surah,
    ayatRukuNo,
    classTime,
    reflection,
  ];

  Map<String, dynamic> toMap() => {
    'date_day': dateDay,
    'name': name,
    'reg_no': registrationNo,
    'surah': surah,
    'ayat_ruku': ayatRukuNo,
    'class_time': classTime,
    'reflection': reflection,
  };
}