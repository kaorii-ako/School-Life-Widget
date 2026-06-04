class ClassroomAssignment {
  final String id;
  final String courseId;
  final String courseName;
  final String title;
  final DateTime? dueDate;
  final bool submitted;

  const ClassroomAssignment({
    required this.id,
    required this.courseId,
    required this.courseName,
    required this.title,
    this.dueDate,
    required this.submitted,
  });

  bool get isOverdue =>
      dueDate != null && dueDate!.isBefore(DateTime.now()) && !submitted;

  bool get isDueSoon =>
      dueDate != null &&
      !submitted &&
      dueDate!.isAfter(DateTime.now()) &&
      dueDate!.difference(DateTime.now()).inHours < 24;
}
