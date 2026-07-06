import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:flutter_volume_controller/flutter_volume_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

// Removed old FloatingVolumeOverlay implementation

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
  static const _batteryChannel = MethodChannel('com.example.assistive_touch/battery');
  bool _hasPermission = false;
  bool _isOverlayActive = false;
  bool _isBatteryOptimized = false;
  bool _isOverlayRunning = false;

  @override
  void initState() {
    super.initState();
    
    // Defer heavy platform channel status calls until after the first frame renders completely
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkStatus();
      _checkBatteryStatus();
      _checkOverlayStatus();
    });
  }

  Future<void> _checkStatus() async {
    final hasPerm = await FlutterOverlayWindow.isPermissionGranted();
    final isActive = await FlutterOverlayWindow.isActive();
    if (mounted) { // Added a mounting safety check
      setState(() {
        _hasPermission = hasPerm;
        _isOverlayActive = isActive;
        _isOverlayRunning = isActive;
      });
    }
  }

  Future<void> _checkOverlayStatus() async {
    final bool isActive = await FlutterOverlayWindow.isActive();
    if (mounted) {
      setState(() {
        _isOverlayRunning = isActive;
      });
    }
  }

  Future<void> _checkBatteryStatus() async {
    try {
      final bool isOptimized = await _batteryChannel.invokeMethod('isBatteryOptimized');
      if (mounted) {
        setState(() {
          _isBatteryOptimized = isOptimized;
        });
      }
    } catch (e) {
      debugPrint('Error checking battery status: $e');
    }
  }

  Future<void> _requestBatteryExemption() async {
    try {
      await _batteryChannel.invokeMethod('requestExemption');
      // Re-verify status shortly after returning from system settings screen
      Future.delayed(const Duration(seconds: 2), _checkBatteryStatus);
    } catch (e) {
      debugPrint('Error requesting exemption: $e');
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

    if (_isOverlayRunning) {
      await FlutterOverlayWindow.closeOverlay();
      setState(() {
        _isOverlayRunning = false;
      });
    } else {
      try {
        await FlutterOverlayWindow.showOverlay(
          height: WindowSize.matchParent,
          width: WindowSize.matchParent,
          alignment: OverlayAlignment.center,
          enableDrag: true,
          overlayTitle: "Volume Controller",
          overlayContent: "Tap to adjust volume",
        );
        debugPrint('showOverlay() completed without throwing');
      } catch (e, stack) {
        debugPrint('showOverlay() ERROR: $e');
        debugPrint('STACK: $stack');
      }

      await Future.delayed(const Duration(milliseconds: 800));
      final active = await FlutterOverlayWindow.isActive();
      debugPrint('isActive after delay: $active');

      setState(() {
        _isOverlayRunning = true;
      });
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
                              _isOverlayRunning ? 'Running' : 'Stopped',
                              style: TextStyle(
                                color: _isOverlayRunning ? Colors.green : Colors.white54,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (_isBatteryOptimized) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                      ),
                      child: Column(
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.warning_amber_rounded, color: Colors.amber),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Performance Restricted',
                                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.amber),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Aggressive system power savings may kill your overlay bubble unexpectedly in the background.',
                            style: TextStyle(fontSize: 13, color: Colors.white70),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.amber,
                                side: const BorderSide(color: Colors.amber),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              onPressed: _requestBatteryExemption,
                              child: const Text('Whitelist Application'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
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
                          backgroundColor: _isOverlayRunning ? Colors.redAccent : Colors.blueAccent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 2,
                        ),
                        onPressed: _toggleOverlay,
                        icon: Icon(_isOverlayRunning ? Icons.stop_rounded : Icons.play_arrow_rounded),
                        label: Text(
                          _isOverlayRunning ? 'Stop Floating Controller' : 'Start Floating Controller',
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

@pragma("vm:entry-point")
void overlayMain() {
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: OverlayControllerBubble(),
  ));
}

class OverlayControllerBubble extends StatefulWidget {
  const OverlayControllerBubble({super.key});

  @override
  State<OverlayControllerBubble> createState() => _OverlayControllerBubbleState();
}

class _OverlayControllerBubbleState extends State<OverlayControllerBubble> {
  double _currentVolume = 0.5;
  bool _isExpanded = false;
  double? _lastNonZeroVolume;

  @override
  void initState() {
    super.initState();
    _fetchInitialVolume();
    FlutterVolumeController.addListener((volume) {
      if (mounted) {
        setState(() {
          _currentVolume = volume;
        });
      }
    });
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
    FlutterVolumeController.removeListener();
    super.dispose();
  }

  Widget _buildIconButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        splashColor: Colors.white.withOpacity(0.2),
        highlightColor: Colors.white.withOpacity(0.1),
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withOpacity(0.05),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }

  Widget _buildCollapsedBubble() {
    return Center(
      key: const ValueKey('collapsed'),
      child: GestureDetector(
        onTap: () {
          setState(() {
            _isExpanded = true;
          });
        },
        onVerticalDragUpdate: (details) {
          final double delta = -details.delta.dy / 200.0;
          final double newVolume = (_currentVolume + delta).clamp(0.0, 1.0);
          if (newVolume != _currentVolume) {
            if ((_currentVolume * 10).floor() != (newVolume * 10).floor()) {
              HapticFeedback.lightImpact();
            }
            setState(() {
              _currentVolume = newVolume;
            });
            FlutterVolumeController.setVolume(newVolume);
          }
        },
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF1A1F2E).withOpacity(0.85),
            border: Border.all(
              color: Colors.blueAccent.withOpacity(0.6),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.blueAccent.withOpacity(0.3),
                blurRadius: 8,
                spreadRadius: 1,
              )
            ],
          ),
          child: const Icon(
            Icons.volume_up_rounded,
            color: Colors.white,
            size: 24,
          ),
        ),
      ),
    );
  }

  Widget _buildExpandedPanel() {
    return Stack(
      key: const ValueKey('expanded'),
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              setState(() {
                _isExpanded = false;
              });
            },
            child: const SizedBox.expand(),
          ),
        ),
        Center(
          child: GestureDetector(
            onTap: () {}, // Prevent tap from bubbling to background
            child: Container(
              width: 220,
              height: 160,
              decoration: BoxDecoration(
                color: const Color(0xFF1A1F2E).withOpacity(0.85),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.blueAccent.withOpacity(0.3),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: Colors.white30,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _isExpanded = false;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        color: Colors.transparent,
                        child: const Icon(
                          Icons.close_rounded,
                          color: Colors.white70,
                          size: 16,
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    top: 24,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _buildIconButton(
                                icon: Icons.volume_up_rounded,
                                onTap: () {
                                  final double newVol = (_currentVolume + 0.1).clamp(0.0, 1.0);
                                  setState(() {
                                    _currentVolume = newVol;
                                  });
                                  FlutterVolumeController.setVolume(newVol);
                                },
                              ),
                              _buildIconButton(
                                icon: Icons.volume_down_rounded,
                                onTap: () {
                                  final double newVol = (_currentVolume - 0.1).clamp(0.0, 1.0);
                                  setState(() {
                                    _currentVolume = newVol;
                                  });
                                  FlutterVolumeController.setVolume(newVol);
                                },
                              ),
                              _buildIconButton(
                                icon: _currentVolume == 0.0 ? Icons.volume_mute_rounded : Icons.volume_off_rounded,
                                onTap: () {
                                  if (_currentVolume > 0.0) {
                                    _lastNonZeroVolume = _currentVolume;
                                    setState(() {
                                      _currentVolume = 0.0;
                                    });
                                    FlutterVolumeController.setVolume(0.0);
                                  } else {
                                    final double restoreVol = _lastNonZeroVolume ?? 0.5;
                                    setState(() {
                                      _currentVolume = restoreVol;
                                    });
                                    FlutterVolumeController.setVolume(restoreVol);
                                  }
                                },
                              ),
                            ],
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _buildIconButton(
                                icon: Icons.home_rounded,
                                onTap: () => debugPrint('Home pressed'),
                              ),
                              _buildIconButton(
                                icon: Icons.arrow_back_rounded,
                                onTap: () => debugPrint('Back pressed'),
                              ),
                              _buildIconButton(
                                icon: Icons.apps_rounded,
                                onTap: () => debugPrint('Recents pressed'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      switchInCurve: Curves.easeOutBack,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) {
        return ScaleTransition(
          scale: animation,
          child: child,
        );
      },
      child: _isExpanded ? _buildExpandedPanel() : _buildCollapsedBubble(),
    );
  }
}
