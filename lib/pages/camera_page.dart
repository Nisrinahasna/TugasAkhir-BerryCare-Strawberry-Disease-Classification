import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import '../services/tflite_service.dart';
import '../services/connectivity_service.dart';
import 'result_page.dart';

class CameraPage extends StatefulWidget {
  const CameraPage({super.key});

  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> with WidgetsBindingObserver {
  CameraController? _controller;
  List<CameraDescription>? _cameras;
  bool _isLoading = false;
  File? _imageFile;
  late TFLiteService _tfliteService;
  late ConnectivityService _connectivityService;
  bool _isModelReady = false;
  bool _isOnlineMode = true;
  bool _isOnline = true;
  bool _showModeBanner = false;

  FlashMode _currentFlashMode = FlashMode.off;

  late final ValueNotifier<Offset> _bannerOffset;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCamera();
    _initializeServices();
    _bannerOffset = ValueNotifier(const Offset(0, 1)); // Mulai di bawah layar
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    _tfliteService.dispose();
    _bannerOffset.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final CameraController? cameraController = _controller;
    if (cameraController == null || !cameraController.value.isInitialized) {
      return;
    }
    if (state == AppLifecycleState.inactive) {
      cameraController.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initializeCamera();
    }
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras!.isNotEmpty) {
        _controller = CameraController(
          _cameras![0],
          ResolutionPreset.high,
        );
        await _controller!.initialize();
        await _controller!.setFlashMode(_currentFlashMode);
        if (mounted) {
          setState(() {});
        }
      }
    } catch (e) {
      print('Error initializing camera: $e');
    }
  }

  Future<void> _initializeServices() async {
    try {
      _tfliteService = TFLiteService();
      _connectivityService = ConnectivityService();
      await _connectivityService.initialize();
      await _tfliteService.loadModel();
      setState(() {
        _isModelReady = _tfliteService.isModelLoaded;
        _isOnline = _connectivityService.isOnline;
      });
    } catch (e) {
      print('❌ Error initializing services: $e');
      setState(() {
        _isOnlineMode = true;
      });
    }
  }

  Future<void> _takePicture() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    try {
      final XFile picture = await _controller!.takePicture();
      setState(() {
        _imageFile = File(picture.path);
      });
    } catch (e) {
      print('Error taking picture: $e');
      _showErrorDialog('Gagal mengambil foto');
    }
  }

  Future<String> _saveImageToPermanentStorage(String originalPath) async {
    try {
      final Directory appDir = await getApplicationDocumentsDirectory();
      final String fileName =
          'berrycare_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final String permanentPath = path.join(appDir.path, fileName);
      await File(originalPath).copy(permanentPath);
      return permanentPath;
    } catch (e) {
      throw Exception('Gagal menyimpan gambar: $e');
    }
  }

  // --- INI ADALAH SATU-SATUNYA VERSI _handlePredict YANG BENAR ---
  Future<void> _handlePredict() async {
    if (_imageFile == null) {
      _showErrorDialog('Gambar belum dipilih');
      return;
    }

    if (!_isOnlineMode && !_isModelReady) {
      _showErrorDialog(
          'Mode offline dipilih tapi model tidak tersedia. Aktifkan mode online atau tunggu model dimuat.');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      print("🎯 Starting camera prediction process...");
      final Uint8List imageBytes = await _imageFile!.readAsBytes();

      // Panggil service untuk mendapatkan hasil prediksi
      final DateTime startTime = DateTime.now(); // Catat waktu mulai

      // Proses prediksi (misal API call)
      final Map<String, dynamic> result =
          await _tfliteService.predictWithMode(imageBytes);

      final DateTime endTime = DateTime.now(); // Catat waktu selesai
      final double elapsedSeconds = endTime.difference(startTime).inMilliseconds / 1000.0;

      // Tambahkan waktu proses ke result
      result['elapsed'] = elapsedSeconds;

      // Navigasi ke ResultPage
      navigateToResultPage(context, result, _imageFile!.path);
    } catch (e) {
      print('❌ Error predicting: $e');
      _showErrorDialog('Error prediksi: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _toggleMode() {
    setState(() {
      _isOnlineMode = !_isOnlineMode;
      _showModeBanner = true;
    });
    _bannerOffset.value = const Offset(0, 1); // Mulai dari bawah
    Future.delayed(const Duration(milliseconds: 10), () {
      _bannerOffset.value = Offset.zero; // Slide ke atas (masuk)
    });
    _tfliteService.setMode(_isOnlineMode);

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

  void _cycleFlashMode() async {
    if (_controller == null) return;
    setState(() {
      _currentFlashMode = FlashMode
          .values[(_currentFlashMode.index + 1) % FlashMode.values.length];
    });
    await _controller!.setFlashMode(_currentFlashMode);
  }

  IconData _getFlashIcon() {
    switch (_currentFlashMode) {
      case FlashMode.off:
        return Icons.flash_off;
      case FlashMode.auto:
        return Icons.flash_auto;
      case FlashMode.always:
        return Icons.flash_on;
      case FlashMode.torch:
        return Icons.highlight;
    }
  }

  bool _canPredict() => _isOnlineMode || _isModelReady;

  @override
  Widget build(BuildContext context) {
    if (_controller == null || !_controller!.value.isInitialized) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          if (_imageFile == null)
            Positioned.fill(child: CameraPreview(_controller!))
          else
            Positioned.fill(child: Image.file(_imageFile!, fit: BoxFit.cover)),
          Positioned(
            top: 40,
            left: 20,
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F5DC),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child:
                        const Icon(Icons.arrow_back, color: Color(0xFF8B0000)),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: _cycleFlashMode,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.black45,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(_getFlashIcon(), color: Colors.white, size: 26),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 40,
            right: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  children: [
                    Text(
                      _isOnlineMode ? 'Online' : 'Offline',
                      style: const TextStyle(fontSize: 12, color: Colors.white),
                    ),
                    const SizedBox(width: 2),
                    Switch(
                      value: _isOnlineMode,
                      onChanged: (value) => _toggleMode(),
                      activeColor: Colors.white,
                      inactiveThumbColor: Colors.grey,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _StatusRow(
                        label: "Internet",
                        isActive: _isOnline,
                      ),
                      const SizedBox(height: 0.1),
                      _StatusRow(
                        label: "Model",
                        isActive: _isModelReady,
                      ),
                      const SizedBox(height: 0.1),
                      Row(
                        children: [
                          const Text(
                            "Mode: ",
                            style: TextStyle(color: Colors.white, fontSize: 10),
                          ),
                          Text(
                            _isOnlineMode ? "Online" : "Offline",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: _imageFile == null
                ? Center(
                    child: GestureDetector(
                      onTap: _takePicture,
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white30,
                          border: Border.all(color: Colors.white, width: 4),
                        ),
                      ),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ElevatedButton(
                        onPressed: () => setState(() => _imageFile = null),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF8AA75A),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 30, vertical: 15),
                        ),
                        child: const Text(
                          'Ambil Lagi',
                          style: TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                      ElevatedButton(
                        onPressed: (_isLoading || !_canPredict())
                            ? null
                            : _handlePredict,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF8B0000),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 30, vertical: 15),
                        ),
                        child: _isLoading
                            ? const CircularProgressIndicator(
                                color: Colors.white)
                            : Text(
                                _isOnlineMode
                                    ? 'Prediksi Online'
                                    : 'Prediksi Offline',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ],
                  ),
          ),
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
          if (_isLoading)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 16),
                    Text(
                      'Memproses prediksi...',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// Tambahkan widget helper di bawah kelas _CameraPageState:
class _StatusRow extends StatelessWidget {
  final String label;
  final bool isActive;
  const _StatusRow({required this.label, required this.isActive, super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          "$label: ",
          style: const TextStyle(color: Colors.white, fontSize: 10),
        ),
        Text(
          isActive ? "✅" : "❌",
          style: const TextStyle(fontSize: 10),
        ),
      ],
    );
  }
}
