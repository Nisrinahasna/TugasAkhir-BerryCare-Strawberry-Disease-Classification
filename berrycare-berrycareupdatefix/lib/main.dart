import 'package:flutter/material.dart';
import 'pages/splash_screen.dart';
import 'services/tflite_service.dart';
import 'services/connectivity_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize services in background (tidak perlu await di sini karena splash screen akan handle loading)
  _initializeServices();

  runApp(const BerryCareApp());
}

Future<void> _initializeServices() async {
  try {
    // Initialize TFLite service
    await TFLiteService().loadModel();

    // Initialize connectivity service
    await ConnectivityService().initialize();

    print("✅ All services initialized");
  } catch (e) {
    print("❌ Service initialization error: $e");
  }
}

class BerryCareApp extends StatelessWidget {
  const BerryCareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BerryCare',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: const Color(0xFF8AA75A),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF8AA75A)),
        fontFamily: 'Roboto',
        useMaterial3: true,
      ),
      home: const SplashScreen(), // Tetap menggunakan splash screen
    );
  }
}

class MyWidget extends StatelessWidget {
  const MyWidget({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(); // Ganti dengan widget yang diinginkan
  }
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: Text('My App')),
        body: Center(
          child: const Text('Contoh'),
        ), // Tambahkan const jika widget statis
      ),
    );
  }
}

class ModeBanner extends StatefulWidget {
  @override
  _ModeBannerState createState() => _ModeBannerState();
}

class _ModeBannerState extends State<ModeBanner> {
  bool _showModeBanner = true;
  bool _isOnlineMode = true;
  final ValueNotifier<Offset> _bannerOffset = ValueNotifier<Offset>(
    Offset.zero,
  );

  void _toggleMode() {
    setState(() {
      _isOnlineMode = !_isOnlineMode;
      _showModeBanner = true;
    });
    _bannerOffset.value = const Offset(0, 1); // Mulai dari bawah
    Future.delayed(const Duration(milliseconds: 10), () {
      _bannerOffset.value = Offset.zero; // Slide ke atas (masuk)
    });
    TFLiteService().setMode(_isOnlineMode);

    Future.delayed(const Duration(seconds: 2), () {
      _bannerOffset.value = const Offset(0, 1); // Slide ke bawah (keluar)
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) {
          setState(() {
            _showModeBanner = false;
          });
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Konten lainnya di sini
        if (_showModeBanner)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              bottom: true,
              top: false,
              left: false,
              right: false,
              child: ValueListenableBuilder<Offset>(
                valueListenable: _bannerOffset,
                builder: (context, offset, child) => AnimatedSlide(
                  offset: offset,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    color: _isOnlineMode ? Colors.lightBlue : Colors.orange,
                    child: Center(
                      child: Text(
                        _isOnlineMode ? 'Mode: Online' : 'Mode: Offline',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
