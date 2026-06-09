import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/database_service.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  static const platform = MethodChannel('com.example.floating_character/overlay');
  List<Map<String, dynamic>> _screenTimeRules = [];
  String _selectedCharacter = 'owl';
  double _overlaySize = 200;
  bool _autoAnimations = true;

  final List<Map<String, String>> _characters = [
    {'label': '🦉 Owl',   'value': 'owl'},
    {'label': '🐱 Cat',   'value': 'cat'},
    {'label': '🤖 Robot', 'value': 'robot'},
  ];

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _loadScreenTimeRules();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _selectedCharacter = prefs.getString('character') ?? 'owl';
      _overlaySize = prefs.getDouble('overlaySize') ?? 200;
      _autoAnimations = prefs.getBool('autoAnimations') ?? true;
    });
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('character', _selectedCharacter);
    await prefs.setDouble('overlaySize', _overlaySize);
    await prefs.setBool('autoAnimations', _autoAnimations);
    await platform.invokeMethod('updateSize', {'size': _overlaySize});
  }

  Future<void> _loadScreenTimeRules() async {
    final rules = await DatabaseService.instance.getAllScreenTimeRules();
    setState(() => _screenTimeRules = rules);
  }

  Future<void> _pickCustomSound() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Place MP3 files in assets/sounds/ and rebuild")),
    );
  }

  Future<void> _addScreenTimeRule() async {
    final nameController = TextEditingController();
    final packageController = TextEditingController();
    final limitController = TextEditingController(text: '60');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          left: 20, right: 20, top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Add App Limit',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                hintText: 'App name (e.g. YouTube)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: packageController,
              decoration: InputDecoration(
                hintText: 'Package (e.g. com.google.android.youtube)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: limitController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: 'Daily limit in minutes',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  if (nameController.text.trim().isEmpty ||
                      packageController.text.trim().isEmpty) return;
                  await DatabaseService.instance.insertScreenTimeRule({
                    'appName': nameController.text.trim(),
                    'packageName': packageController.text.trim(),
                    'limitMinutes': int.tryParse(limitController.text) ?? 60,
                    'isBlocked': 0,
                  });
                  Navigator.pop(context);
                  _loadScreenTimeRules();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Add Limit'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('⚙️ Settings'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [

          _sectionHeader('Character'),
          const SizedBox(height: 8),
          Row(
            children: _characters.map((c) {
              final selected = _selectedCharacter == c['value'];
              return GestureDetector(
                onTap: () {
                  setState(() => _selectedCharacter = c['value']!);
                  _saveSettings();
                },
                child: Container(
                  margin: const EdgeInsets.only(right: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: selected ? Colors.black : Colors.grey[100],
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: selected ? Colors.black : Colors.grey[300]!),
                  ),
                  child: Text(c['label']!,
                      style: TextStyle(
                        color: selected ? Colors.white : Colors.black,
                        fontWeight: FontWeight.w500,
                      )),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),

          _sectionHeader('Overlay Size'),
          Slider(
            value: _overlaySize,
            min: 80,
            max: 350,
            divisions: 10,
            activeColor: Colors.black,
            label: '${_overlaySize.toInt()}px',
            onChanged: (v) => setState(() => _overlaySize = v),
            onChangeEnd: (v) => _saveSettings(),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Small', style: TextStyle(color: Colors.black45, fontSize: 12)),
              Text('${_overlaySize.toInt()}px',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const Text('Large', style: TextStyle(color: Colors.black45, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 20),

          _sectionHeader('Behaviour'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Smart Auto-Animations',
                style: TextStyle(fontWeight: FontWeight.w500)),
            subtitle: const Text(
              'Owl reacts based on time and app usage',
              style: TextStyle(fontSize: 12, color: Colors.black45),
            ),
            value: _autoAnimations,
            activeColor: Colors.black,
            onChanged: (v) {
              setState(() => _autoAnimations = v);
              _saveSettings();
            },
          ),
          const SizedBox(height: 20),

          _sectionHeader('Custom Sound'),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _pickCustomSound,
              icon: const Icon(Icons.music_note, color: Colors.black),
              label: const Text('Pick Custom MP3',
                  style: TextStyle(color: Colors.black)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.black),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 20),

          _sectionHeader('App Screen Time Limits'),
          const SizedBox(height: 4),
          const Text(
            'Owl will warn and hard-block these apps when limit is reached',
            style: TextStyle(color: Colors.black45, fontSize: 12),
          ),
          const SizedBox(height: 12),
          ..._screenTimeRules.map((rule) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[200]!),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(rule['appName'],
                              style: const TextStyle(fontWeight: FontWeight.w500)),
                          Text('${rule['limitMinutes']} min/day  •  ${rule['packageName']}',
                              style: const TextStyle(color: Colors.black45, fontSize: 11)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () async {
                        await DatabaseService.instance.deleteScreenTimeRule(rule['id']);
                        _loadScreenTimeRules();
                      },
                    ),
                  ],
                ),
              )),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _addScreenTimeRule,
              icon: const Icon(Icons.add, color: Colors.black),
              label: const Text('Add App Limit',
                  style: TextStyle(color: Colors.black)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.black),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Text(title,
        style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: Colors.black45,
            letterSpacing: 0.5));
  }
}
