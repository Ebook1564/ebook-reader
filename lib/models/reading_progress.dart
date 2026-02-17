class ReadingProgress {
  final String bookId;
  final int chapterIndex;
  final double progressPercentage;
  final DateTime lastRead;

  ReadingProgress({
    required this.bookId,
    required this.chapterIndex,
    required this.progressPercentage,
    required this.lastRead,
  });

  Map<String, dynamic> toJson() => {
    'bookId': bookId,
    'chapterIndex': chapterIndex,
    'progressPercentage': progressPercentage,
    'lastRead': lastRead.millisecondsSinceEpoch,
  };

  factory ReadingProgress.fromJson(Map<String, dynamic> json) => ReadingProgress(
    bookId: json['bookId'],
    chapterIndex: json['chapterIndex'],
    progressPercentage: json['progressPercentage'],
    lastRead: DateTime.fromMillisecondsSinceEpoch(json['lastRead']),
  );
}
