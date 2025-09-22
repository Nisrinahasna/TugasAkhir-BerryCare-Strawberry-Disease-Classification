import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/tflite_service.dart';
import '../services/connectivity_service.dart';
import 'result_page.dart';

class GalleryPage extends StatefulWidget {
  const GalleryPage({super.key});

  @override
  State<GalleryPage> createState() => _GalleryPageState();
}

class _GalleryPageState extends State<GalleryPage> {
  File? _imageFile;
  bool _isLoading = false;
  late TFLiteService _tfliteService;
  late ConnectivityService _connectivityService;
  bool _isModelReady = false;
  bool _isOnlineMode = true;
  bool _isOnline = true;

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  @override
  void dispose() {
    _tfliteService.dispose();
    super.dispose();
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
      _showErrorDialog('Gagal memuat layanan prediksi: $e');
    }
  }

  void _toggleMode() {
    setState(() => _isOnlineMode = !_isOnlineMode);
    _tfliteService.setMode(_isOnlineMode);
  }

  Future<void> _pickImageFromGallery() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );
      if (image != null) {
        setState(() => _imageFile = File(image.path));
      }
    } catch (e) {
      _showErrorDialog('Gagal mengambil gambar dari galeri: $e');
    }
  }

  // --- FUNGSI INI TELAH DIPERBAIKI ---
  Future<void> _handlePredict() async {
    if (_imageFile == null) {
      _showErrorDialog('Silakan pilih gambar terlebih dahulu');
      return;
    }
    if (!_isOnlineMode && !_isModelReady) {
      _showErrorDialog(
          'Mode offline dipilih tapi model tidak tersedia. Aktifkan mode online.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final imageBytes = await _imageFile!.readAsBytes();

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
      Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ResultPage(
              apiResult: result,
              imageUri: _imageFile!.path,
            ),
          ));
    } catch (e) {
      _showErrorDialog('Error prediksi: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
  // --- AKHIR PERBAIKAN ---

  // --- FUNGSI INI TELAH DIPERBAIKI (actions: []) ---
  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          // Menggunakan kurung siku []
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
  // --- AKHIR PERBAIKAN ---

  Widget _buildStatusCard(
      String title, String status, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                '$title: $status',
                style: TextStyle(
                    color: color, fontWeight: FontWeight.bold, fontSize: 11),
                textAlign: TextAlign.center,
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
      backgroundColor: const Color(0xFFFFF5E4),
      appBar: AppBar(
        title: const Text('Pilih Gambar'),
        backgroundColor: const Color(0xFF8AA75A),
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: Row(
              children: [
                Text(_isOnlineMode ? 'Online' : 'Offline',
                    style: const TextStyle(fontSize: 12, color: Colors.white)),
                const SizedBox(width: 4),
                Switch(
                  value: _isOnlineMode,
                  onChanged: (value) => _toggleMode(),
                  activeColor: Colors.white,
                  inactiveThumbColor: Colors.grey,
                ),
              ],
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                _buildStatusCard(
                    'Internet',
                    _isOnline ? 'Terhubung' : 'Terputus',
                    _isOnline ? Colors.green : Colors.red,
                    _isOnline ? Icons.wifi : Icons.wifi_off),
                const SizedBox(width: 8),
                _buildStatusCard(
                    'Mode',
                    _isOnlineMode ? 'Online' : 'Offline',
                    _isOnlineMode ? Colors.blue : Colors.orange,
                    _isOnlineMode ? Icons.cloud : Icons.phone_android),
              ],
            ),
            const SizedBox(height: 20),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: _imageFile == null
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.image_outlined,
                              size: 80, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          Text('Belum ada gambar yang dipilih',
                              style: TextStyle(
                                  fontSize: 16, color: Colors.grey[600])),
                        ],
                      )
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: Image.file(_imageFile!,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity),
                      ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _pickImageFromGallery,
                    icon: const Icon(Icons.photo_library),
                    label: Text(
                        _imageFile == null ? 'Pilih Gambar' : 'Ganti Gambar'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF8AA75A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                if (_imageFile != null) ...[
                  const SizedBox(width: 15),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: (_isLoading || !_canPredict())
                          ? null
                          : _handlePredict,
                      icon: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : Icon(_isOnlineMode
                              ? Icons.cloud_upload
                              : Icons.analytics),
                      label: Text(_isLoading ? 'Memproses...' : 'Prediksi'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF8B0000),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  bool _canPredict() {
    if (_isOnlineMode) {
      return true;
    } else {
      return _isModelReady;
    }
  }
}
