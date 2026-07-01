import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:flutter_volume_controller/flutter_volume_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

@pragma("vm:entry-point")
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.transparent,
        body: FloatingVolumeOverlay(),
      ),
    ),
  );
}

class FloatingVolumeOverlay extends StatefulWidget {
  const FloatingVolumeOverlay({super.key});

  @override
  State<FloatingVolumeOverlay> createState() => _FloatingVolumeOverlayState();
}

class _FloatingVolumeOverlayState extends State<FloatingVolumeOverlay> {
  bool _isExpanded = false;
  double _currentVolume = 0.0;
  late final StreamController<double> _volumeStreamController;
  StreamSubscription<double>? _volumeSubscription;

  @override
  void initState() {
    super.initState();
    _volumeStreamController = StreamController<double>();

    // Register listener which feeds our StreamController
    FlutterVolumeController.addListener((volume) {
      if (!_volumeStreamController.isClosed) {
        _volumeStreamController.add(volume);
      }
    });

    // Subscribe to the StreamController's stream
    _volumeSubscription = _volumeStreamController.stream.listen((volume) {
      // OPTIMIZATION RULE: Only call setState if the value is different from current state
      if (mounted && volume != _currentVolume) {
        setState(() {
          _currentVolume = volume;
        });
      }
    });

    _fetchInitialVolume();
  }

  Future<void> _fetchInitialVolume() async {
    try {
      final vol = await FlutterVolumeController.getVolume();
      if (vol != null && mounted) {
        setState(() {
          _currentVolume = vol;
        });
      }
    } catch (e) {
      debugPrint('Error fetching volume: $e');
    }
  }

  @override
  void dispose() {
    _volumeSubscription?.cancel();
    _volumeStreamController.close();
    FlutterVolumeController.removeListener();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        width: _isExpanded ? 220 : 64,
        height: 64,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: Colors.white24, width: 1.5),
          boxShadow: const [
            BoxShadow(
              color: Colors.black45,
              blurRadius: 10,
              spreadRadius: 2,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          child: SizedBox(
            width: _isExpanded ? 220 : 64,
            height: 64,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: _isExpanded
                  ? [
                      IconButton(
                        icon: const Icon(Icons.volume_down, color: Colors.white, size: 24),
                        onPressed: () async {
                          await FlutterVolumeController.lowerVolume(null);
                        },
                        tooltip: 'Volume Down',
                      ),
                      InkWell(
                        onTap: () async {
                          await FlutterOverlayWindow.resizeOverlay(80, 80, true);
                          setState(() {
                            _isExpanded = false;
                          });
                        },
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.close, color: Colors.redAccent, size: 20),
                            const SizedBox(height: 2),
                            Text(
                              '${(_currentVolume * 100).toInt()}%',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.volume_up, color: Colors.white, size: 24),
                        onPressed: () async {
                          await FlutterVolumeController.raiseVolume(null);
                        },
                        tooltip: 'Volume Up',
                      ),
                    ]
                  : [
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 52,
                            height: 52,
                            child: CircularProgressIndicator(
                              value: _currentVolume,
                              strokeWidth: 3,
                              color: Colors.blueAccent,
                              backgroundColor: Colors.white12,
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              _currentVolume == 0
                                  ? Icons.volume_mute
                                  : _currentVolume < 0.5
                                      ? Icons.volume_down
                                      : Icons.volume_up,
                              color: Colors.white,
                              size: 24,
                            ),
                            onPressed: () async {
                              await FlutterOverlayWindow.resizeOverlay(220, 80, true);
                              setState(() {
                                _isExpanded = true;
                              });
                            },
                            tooltip: 'Expand',
                          ),
                        ],
                      ),
                    ],
            ),
          ),
        ),
      ),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Floating Volume Controller',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: Colors.blueAccent,
        scaffoldBackgroundColor: const Color(0xFF121212),
        colorScheme: const ColorScheme.dark(
          primary: Colors.blueAccent,
          secondary: Colors.blue,
          surface: Color(0xFF121212),
        ),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _hasPermission = false;
  bool _isOverlayActive = false;

  @override
  void initState() {
    super.initState();
    
    // Defer heavy platform channel status calls until after the first frame renders completely
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkStatus();
    });
  }

  Future<void> _checkStatus() async {
    final hasPerm = await FlutterOverlayWindow.isPermissionGranted();
    final isActive = await FlutterOverlayWindow.isActive();
    if (mounted) { // Added a mounting safety check
      setState(() {
        _hasPermission = hasPerm;
        _isOverlayActive = isActive;
      });
    }
  }
  Future<void> _requestPermission() async {
    final status = await FlutterOverlayWindow.requestPermission();
    setState(() {
      _hasPermission = status ?? false;
    });
  }

  Future<void> _toggleOverlay() async {
    if (!_hasPermission) {
      await _requestPermission();
      if (!_hasPermission) return;
    }

    if (_isOverlayActive) {
      await FlutterOverlayWindow.closeOverlay();
    } else {
      await FlutterOverlayWindow.showOverlay(
        height: 80,
        width: 80,
        alignment: OverlayAlignment.center,
        enableDrag: true,
        overlayTitle: "Volume Controller",
        overlayContent: "Tap to adjust volume",
      );
    }
    await _checkStatus();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0F2027),
              Color(0xFF203A43),
              Color(0xFF2C5364),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Icon
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white12),
                    ),
                    child: const Icon(
                      Icons.volume_up_rounded,
                      size: 72,
                      color: Colors.blueAccent,
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Title
                  const Text(
                    'Assistive Volume',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Floating volume controller for Android',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 40),
                  // Status Info Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.black26,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Overlay Permission:',
                              style: TextStyle(color: Colors.white70),
                            ),
                            Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: _hasPermission ? Colors.green : Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _hasPermission ? 'Granted' : 'Required',
                                  style: TextStyle(
                                    color: _hasPermission ? Colors.green : Colors.redAccent,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const Divider(height: 24, color: Colors.white10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Overlay Status:',
                              style: TextStyle(color: Colors.white70),
                            ),
                            Text(
                              _isOverlayActive ? 'Running' : 'Stopped',
                              style: TextStyle(
                                color: _isOverlayActive ? Colors.blueAccent : Colors.white54,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                  // Action buttons
                  if (!_hasPermission)
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blueAccent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 2,
                        ),
                        onPressed: _requestPermission,
                        icon: const Icon(Icons.vpn_key_rounded),
                        label: const Text(
                          'Grant Overlay Permission',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    )
                  else
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isOverlayActive ? Colors.redAccent : Colors.blueAccent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 2,
                        ),
                        onPressed: _toggleOverlay,
                        icon: Icon(_isOverlayActive ? Icons.stop_rounded : Icons.play_arrow_rounded),
                        label: Text(
                          _isOverlayActive ? 'Stop Floating Controller' : 'Start Floating Controller',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
