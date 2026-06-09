import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

const platform = MethodChannel('com.example.floating_character/overlay');
const installChannel = MethodChannel('com.example.floating_character/install');

const String githubUser = '24B11CS433vivek';
const String githubRepo = 'owl-app';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: Colors.white,
        primaryColor: Colors.black,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _currentAnimation = 'assets/idle.json';
  String _currentState = 'Idle';
  double _downloadProgress = 0;
  bool _isDownloading = false;

  final List<Map<String, dynamic>> _states = [
    {'label': '😴 Idle',    'file': 'assets/idle.json',   'state': 'Idle'},
    {'label': '👋 Wave',    'file': 'assets/wave.json',   'state': 'Wave'},
    {'label': '💃 Dance',   'file': 'assets/dance.json',  'state': 'Dance'},
    {'label': '😴 Sleep',   'file': 'assets/sleep.json',  'state': 'Sleep'},
    {'label': '😡 Angry',   'file': 'assets/angry.json',  'state': 'Angry'},
    {'label': '📚 Study',   'file': 'assets/study.json',  'state': 'Study'},
    {'label': '💣 Bomb',    'file': 'assets/bomb.json',   'state': 'Bomb'},
    {'label': '✨ Vibe',    'file': 'assets/vibe.json',   'state': 'Vibe'},
    {'label': '🕷️ Spider', 'file': 'assets/spider.json', 'state': 'Spider'},
    {'label': '🔔 Popup',   'file': 'assets/popup.json',  'state': 'Popup'},
  ];

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 1), () => _checkForUpdate());
  }

  Future<void> _checkForUpdate() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final currentVersion = packageInfo.version;

      final dio = Dio();
      final response = await dio.get(
        'https://api.github.com/repos/$githubUser/$githubRepo/releases/latest',
        options: Options(headers: {'Accept': 'application/vnd.github.v3+json'}),
      );

      final latestVersion = response.data['tag_name'].toString().replaceAll('v', '');
      final apkUrl = response.data['assets'][0]['browser_download_url'];

      if (latestVersion != currentVersion) {
        _showUpdateDialog(latestVersion, apkUrl);
      }
    } catch (e) {
      debugPrint('Update check failed: $e');
    }
  }

  void _showUpdateDialog(String newVersion, String apkUrl) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('🦉 Update Available!',
              style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Lottie.asset('assets/vibe.json', width: 100, height: 100),
              const SizedBox(height: 12),
              Text('New version $newVersion is available!',
                  style: const TextStyle(color: Colors.black54)),
              const SizedBox(height: 16),
              if (_isDownloading) ...[
                LinearProgressIndicator(
                  value: _downloadProgress,
                  backgroundColor: Colors.grey[200],
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.black),
                ),
                const SizedBox(height: 8),
                Text('${(_downloadProgress * 100).toStringAsFixed(0)}%',
                    style: const TextStyle(color: Colors.black54)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Later', style: TextStyle(color: Colors.black45)),
            ),
            if (!_isDownloading)
              ElevatedButton(
                onPressed: () async {
                  setDialogState(() => _isDownloading = true);
                  await _downloadAndInstall(apkUrl, setDialogState);
                },
                child: const Text('🚀 Update Now'),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _downloadAndInstall(String apkUrl, StateSetter setDialogState) async {
    try {
      final dir = await getExternalStorageDirectory();
      final savePath = '${dir!.path}/update.apk';

      final dio = Dio();
      await dio.download(
        apkUrl,
        savePath,
        onReceiveProgress: (received, total) {
          if (total != -1) {
            setDialogState(() => _downloadProgress = received / total);
          }
        },
      );

      await installChannel.invokeMethod('installApk', {'path': savePath});
    } catch (e) {
      debugPrint('Download failed: $e');
    }
  }

  void _switchAnimation(String file, String state) {
    setState(() {
      _currentAnimation = file;
      _currentState = state;
    });
    platform.invokeMethod('switchAnimation', {'file': file});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🦉 Owl Character'),
        actions: [
          IconButton(
            icon: const Icon(Icons.system_update),
            onPressed: _checkForUpdate,
          )
        ],
      ),
      body: Column(
        children: [
          Container(
            height: 200,
            color: Colors.grey[100],
            child: Center(
              child: Lottie.asset(_currentAnimation, width: 180, height: 180),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text('Current: $_currentState',
                style: const TextStyle(color: Colors.black54, fontSize: 14)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      await platform.invokeMethod('showOverlay', {'file': _currentAnimation});
                    },
                    child: const Text('🚀 Show on Screen'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[200],
                      foregroundColor: Colors.black,
                    ),
                    onPressed: () async {
                      await platform.invokeMethod('hideOverlay');
                    },
                    child: const Text('❌ Hide'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text('Tap to preview & switch animation:',
              style: TextStyle(color: Colors.black45, fontSize: 12)),
          const SizedBox(height: 8),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: 1,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: _states.length,
              itemBuilder: (context, index) {
                final s = _states[index];
                final isSelected = _currentAnimation == s['file'];
                return GestureDetector(
                  onTap: () => _switchAnimation(s['file'], s['state']),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.black : Colors.grey[100],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? Colors.black : Colors.grey[300]!,
                        width: 2,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Lottie.asset(s['file'], width: 60, height: 60),
                        const SizedBox(height: 4),
                        Text(s['label'],
                            style: TextStyle(
                              color: isSelected ? Colors.white : Colors.black,
                              fontSize: 10,
                            ),
                            textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
