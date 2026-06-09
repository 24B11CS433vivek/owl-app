import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/reminder_model.dart';
import '../services/database_service.dart';

class ReminderPage extends StatefulWidget {
  const ReminderPage({super.key});

  @override
  State<ReminderPage> createState() => _ReminderPageState();
}

class _ReminderPageState extends State<ReminderPage> {
  List<Reminder> _reminders = [];

  final List<Map<String, String>> _animations = [
    {'label': '😴 Idle',    'file': 'assets/idle.json'},
    {'label': '👋 Wave',    'file': 'assets/wave.json'},
    {'label': '💃 Dance',   'file': 'assets/dance.json'},
    {'label': '😴 Sleep',   'file': 'assets/sleep.json'},
    {'label': '😡 Angry',   'file': 'assets/angry.json'},
    {'label': '📚 Study',   'file': 'assets/study.json'},
    {'label': '💣 Bomb',    'file': 'assets/bomb.json'},
    {'label': '✨ Vibe',    'file': 'assets/vibe.json'},
    {'label': '🕷️ Spider', 'file': 'assets/spider.json'},
    {'label': '🔔 Popup',   'file': 'assets/popup.json'},
  ];

  final List<Map<String, String>> _sounds = [
    {'label': '🐦 Birds',   'file': 'birds'},
    {'label': '⏰ Alarm',   'file': 'alarm'},
    {'label': '🔔 Notify',  'file': 'notify'},
  ];

  @override
  void initState() {
    super.initState();
    _loadReminders();
  }

  Future<void> _loadReminders() async {
    final reminders = await DatabaseService.instance.getAllReminders();
    setState(() => _reminders = reminders);
  }

  Future<void> _deleteReminder(int id) async {
    await DatabaseService.instance.deleteReminder(id);
    // cancel scheduled alarm
    const platform = MethodChannel('com.example.floating_character/alarm');
    await platform.invokeMethod('cancelAlarm', {'id': id});
    _loadReminders();
  }

  Future<void> _toggleReminder(Reminder reminder) async {
    reminder.isActive = !reminder.isActive;
    await DatabaseService.instance.updateReminder(reminder);
    const platform = MethodChannel('com.example.floating_character/alarm');
    if (reminder.isActive) {
      await platform.invokeMethod('scheduleAlarm', {
        'id': reminder.id,
        'title': reminder.title,
        'message': reminder.message,
        'animation': reminder.animation,
        'sound': reminder.sound,
        'hardBlock': reminder.hardBlock,
        'scheduledTime': reminder.scheduledTime.toIso8601String(),
        'isRepeating': reminder.isRepeating,
        'repeatType': reminder.repeatType,
      });
    } else {
      await platform.invokeMethod('cancelAlarm', {'id': reminder.id});
    }
    _loadReminders();
  }

  void _showAddDialog() {
    final titleController = TextEditingController();
    final messageController = TextEditingController();
    DateTime selectedTime = DateTime.now().add(const Duration(minutes: 5));
    String selectedAnimation = 'assets/wave.json';
    String selectedSound = 'birds';
    bool isRepeating = false;
    String repeatType = 'none';
    bool hardBlock = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Add Reminder',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),

                // Title
                TextField(
                  controller: titleController,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: 'Reminder title (e.g. Wake up!)',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 12),

                // Message
                TextField(
                  controller: messageController,
                  decoration: InputDecoration(
                    hintText: 'Message to display on screen',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 12),

                // Time picker
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Scheduled Time',
                      style: TextStyle(fontWeight: FontWeight.w500)),
                  subtitle: Text(
                    '${selectedTime.day}/${selectedTime.month}/${selectedTime.year}  ${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}',
                    style: const TextStyle(color: Colors.black54),
                  ),
                  trailing: const Icon(Icons.access_time),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: selectedTime,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (date != null) {
                      final time = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.fromDateTime(selectedTime),
                      );
                      if (time != null) {
                        setSheet(() {
                          selectedTime = DateTime(
                            date.year, date.month, date.day,
                            time.hour, time.minute,
                          );
                        });
                      }
                    }
                  },
                ),
                const Divider(),

                // Animation picker
                const Text('Animation',
                    style: TextStyle(fontWeight: FontWeight.w500)),
                const SizedBox(height: 8),
                SizedBox(
                  height: 40,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _animations.length,
                    itemBuilder: (context, i) {
                      final a = _animations[i];
                      final selected = selectedAnimation == a['file'];
                      return GestureDetector(
                        onTap: () => setSheet(() => selectedAnimation = a['file']!),
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: selected ? Colors.black : Colors.grey[100],
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(a['label']!,
                              style: TextStyle(
                                color: selected ? Colors.white : Colors.black,
                                fontSize: 12,
                              )),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),

                // Sound picker
                const Text('Sound',
                    style: TextStyle(fontWeight: FontWeight.w500)),
                const SizedBox(height: 8),
                Row(
                  children: _sounds.map((s) {
                    final selected = selectedSound == s['file'];
                    return GestureDetector(
                      onTap: () => setSheet(() => selectedSound = s['file']!),
                      child: Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: selected ? Colors.black : Colors.grey[100],
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(s['label']!,
                            style: TextStyle(
                              color: selected ? Colors.white : Colors.black,
                              fontSize: 12,
                            )),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),

                // Repeat
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Repeat',
                      style: TextStyle(fontWeight: FontWeight.w500)),
                  value: isRepeating,
                  activeColor: Colors.black,
                  onChanged: (v) => setSheet(() {
                    isRepeating = v;
                    repeatType = v ? 'daily' : 'none';
                  }),
                ),
                if (isRepeating) ...[
                  Row(
                    children: ['daily', 'weekly'].map((type) {
                      final selected = repeatType == type;
                      return GestureDetector(
                        onTap: () => setSheet(() => repeatType = type),
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: selected ? Colors.black : Colors.grey[100],
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(type,
                              style: TextStyle(
                                color: selected ? Colors.white : Colors.black,
                                fontSize: 12,
                              )),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                ],

                // Hard block
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Hard Block Screen',
                      style: TextStyle(fontWeight: FontWeight.w500)),
                  subtitle: const Text(
                    'Owl covers entire screen until dismissed',
                    style: TextStyle(fontSize: 12, color: Colors.black45),
                  ),
                  value: hardBlock,
                  activeColor: Colors.black,
                  onChanged: (v) => setSheet(() => hardBlock = v),
                ),

                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (titleController.text.trim().isEmpty) return;
                      final reminder = Reminder(
                        title: titleController.text.trim(),
                        message: messageController.text.trim().isEmpty
                            ? titleController.text.trim()
                            : messageController.text.trim(),
                        scheduledTime: selectedTime,
                        animation: selectedAnimation,
                        sound: selectedSound,
                        isRepeating: isRepeating,
                        repeatType: repeatType,
                        hardBlock: hardBlock,
                      );
                      final id = await DatabaseService.instance.insertReminder(reminder);
                      reminder.id = id;
                      const platform = MethodChannel('com.example.floating_character/alarm');
                      await platform.invokeMethod('scheduleAlarm', {
                        'id': id,
                        'title': reminder.title,
                        'message': reminder.message,
                        'animation': reminder.animation,
                        'sound': reminder.sound,
                        'hardBlock': reminder.hardBlock,
                        'scheduledTime': reminder.scheduledTime.toIso8601String(),
                        'isRepeating': reminder.isRepeating,
                        'repeatType': reminder.repeatType,
                      });
                      Navigator.pop(context);
                      _loadReminders();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Set Reminder'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('⏰ Reminders'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        backgroundColor: Colors.black,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: _reminders.isEmpty
          ? const Center(
              child: Text('No reminders yet.\nTap + to add one.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black45)),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _reminders.length,
              itemBuilder: (context, index) {
                final r = _reminders[index];
                return Dismissible(
                  key: Key(r.id.toString()),
                  direction: DismissDirection.endToStart,
                  onDismissed: (_) => _deleteReminder(r.id!),
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: r.isActive ? Colors.white : Colors.grey[100],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(r.title,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15)),
                              const SizedBox(height: 4),
                              Text(r.message,
                                  style: const TextStyle(
                                      color: Colors.black54, fontSize: 12)),
                              const SizedBox(height: 4),
                              Text(
                                '${r.scheduledTime.day}/${r.scheduledTime.month}/${r.scheduledTime.year}  ${r.scheduledTime.hour.toString().padLeft(2, '0')}:${r.scheduledTime.minute.toString().padLeft(2, '0')}${r.isRepeating ? '  🔁 ${r.repeatType}' : ''}',
                                style: const TextStyle(
                                    color: Colors.black45, fontSize: 11),
                              ),
                              if (r.hardBlock)
                                const Text('🔒 Hard block',
                                    style: TextStyle(
                                        color: Colors.red,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500)),
                            ],
                          ),
                        ),
                        Switch(
                          value: r.isActive,
                          activeColor: Colors.black,
                          onChanged: (_) => _toggleReminder(r),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
