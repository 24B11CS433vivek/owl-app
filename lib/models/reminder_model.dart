class Reminder {
  int? id;
  String title;
  String message;
  DateTime scheduledTime;
  bool isRepeating;
  String repeatType; // 'none', 'daily', 'weekly'
  String animation;  // which owl animation to show
  String sound;      // sound file name
  bool isActive;
  bool hardBlock;    // block phone until dismissed

  Reminder({
    this.id,
    required this.title,
    required this.message,
    required this.scheduledTime,
    this.isRepeating = false,
    this.repeatType = 'none',
    this.animation = 'assets/wave.json',
    this.sound = 'birds',
    this.isActive = true,
    this.hardBlock = false,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'message': message,
    'scheduledTime': scheduledTime.toIso8601String(),
    'isRepeating': isRepeating ? 1 : 0,
    'repeatType': repeatType,
    'animation': animation,
    'sound': sound,
    'isActive': isActive ? 1 : 0,
    'hardBlock': hardBlock ? 1 : 0,
  };

  factory Reminder.fromMap(Map<String, dynamic> map) => Reminder(
    id: map['id'],
    title: map['title'],
    message: map['message'],
    scheduledTime: DateTime.parse(map['scheduledTime']),
    isRepeating: map['isRepeating'] == 1,
    repeatType: map['repeatType'] ?? 'none',
    animation: map['animation'] ?? 'assets/wave.json',
    sound: map['sound'] ?? 'birds',
    isActive: map['isActive'] == 1,
    hardBlock: map['hardBlock'] == 1,
  );
}
