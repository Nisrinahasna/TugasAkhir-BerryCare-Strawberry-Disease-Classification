import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:url_launcher/url_launcher.dart';

import 'camera_page.dart';
import 'gallery_page.dart'; // Tambahkan import ini
import 'splash_screen.dart'; // Pastikan path sesuai

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _isMaximized = false; // Tambahkan ini

  final funFact = {
    "category": "STRAWBERRY FACTS",
    "title": "Do you know?",
    "content":
        "Strawberry diseases are caused by a variety of pathogens, including fungi, bacteria, viruses, and nematodes, as well as environmental factors like stress and poor soil conditions. Some common examples include grey mold (Botrytis), black root rot, leaf spot, and various virus diseases.",
    "sourceUrl": "https://www.gov.mb.ca/agriculture/crops/crop-management/fruit-crops/strawberry-diseases.html",
    "moreUrl": null,
  };

  final ImagePicker _picker = ImagePicker();

  void _pickImageFromGallery() async {
    // Langsung navigate ke gallery page
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const GalleryPage()),
    );
  }

  void _openUrl(String? url) async {
    print('Trying to open: $url');
    if (url == null) return;
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      print('Could not launch $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const SplashScreen()),
        );
        return false; // Prevent default back action
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFFFF5E4),
        body: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 90),
          child: Column(
            children: [
              const SizedBox(height: 10),
              _buildHeader(),
              _buildFunFactCard(),
              _buildTipsSection(),
            ],
          ),
        ),
        bottomNavigationBar: _buildBottomNav(),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 25,
            backgroundImage: AssetImage('assets/images/avatar.png'),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              "Hello!",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF6b4f4f),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFunFactCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFB4766B),
        borderRadius: BorderRadius.circular(15),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            funFact["title"] ?? "",
            style: const TextStyle(
              color: Color.fromARGB(255, 250, 249, 249), // Merah
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            (funFact["content"] as String).length > 120
                ? (funFact["content"] as String).substring(0, 120) + "..."
                : (funFact["content"] ?? ""),
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildCardButton("More", () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(
                      funFact["title"] ?? "",
                      style: const TextStyle(
                        color: Color.fromARGB(255, 141, 19, 11),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    content: SingleChildScrollView(
                      child: Text(
                        funFact["content"] ?? "",
                        style: const TextStyle(fontSize: 15),
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text("Tutup"),
                      ),
                    ],
                  ),
                );
              }),
              _buildCardButton("Source", () => _openUrl(funFact["sourceUrl"])),
            ],
          )
        ],
      ),
    );
  }

  // Pastikan _buildCardButton seperti ini:
  Widget _buildCardButton(String label, VoidCallback onPressed) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          foregroundColor: const Color(0xFF6b4f4f),
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        ),
        onPressed: onPressed,
        child: Text(label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildTipsSection() {
    return Padding(
      padding: const EdgeInsets.only(left: 0, right: 16), // Biar gambar nempel kiri, tips tetap rapi
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Strawberry Image
          Transform.translate(
          offset: const Offset(-30, 0), // geser ke kiri 5 pixel
          child: SizedBox(
            width: 170,
            child: Image.asset(
              'assets/images/stroberi2.png',
              height: 380,
              fit: BoxFit.contain,
            ),
          ),   
          ), 
          const SizedBox(width: 8), // Jarak antar gambar dan tips
          // Tips Box dengan lebar sama seperti Fun Fact Card
          SizedBox(
            width: MediaQuery.of(context).size.width - 170 - 8 - 20, // update width sesuai perubahan
            child: Container(
              height: 300,
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: const Color(0xFF90A17D),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Tips",
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16)),
                  const SizedBox(height: 20),
                  _buildTipItem(
                      icon: FontAwesomeIcons.camera,
                      text: "Use camera to scan.",
                      onTap: () {
                        // TODO: Navigate to camera screen
                      }),
                  _buildTipItem(
                      icon: Icons.file_upload,
                      text: "Upload image from your gallery.",
                      onTap: _pickImageFromGallery),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTipItem(
      {required IconData icon,
      required String text,
      required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: Color(0xFF6b4f4f), size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(text,
                  style: const TextStyle(color: Colors.white, fontSize: 14)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    return BottomAppBar(
      shape: const CircularNotchedRectangle(),
      notchMargin: 8,
      child: Container(
        height: 70,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              offset: Offset(0, -2),
              blurRadius: 6,
            )
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            IconButton(
              icon: const Icon(Icons.info_outline, color: Color(0xFF6b4f4f)),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text("Tentang BerryCare"),
                    content: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            "Selamat datang di BerryCare, sahabat Anda dalam merawat tanaman stroberi di Indonesia!\n\n"
                            "Misi\n"
                            "Kami membantu anda dengan teknologi untuk deteksi dini penyakit stroberi, meraih panen berkualitas, dan mendukung pertanian yang lebih sehat.\n\n"
                            "Mengapa BerryCare?\n"
                            "• Cepat & Mudah: Diagnosis awal penyakit langsung dari ponsel Anda.\n"
                            "• Informatif: Akses detail penyakit stroberi dan cara mengatasinya.\n"
                            "• Dukungan Petani: Terus dikembangkan untuk komunitas pertanian stroberi Indonesia.\n"
                            "• Teknologi Terkini: Hasil deteksi akurat berkat kemajuan teknologi.\n\n"
                            "Versi Aplikasi: \nBerryCare v1.0\n\n"
                            "Terima kasih telah menggunakan BerryCare! Semoga membantu perawatan stroberi Anda.",
                            style: TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text("Tutup"),
                      ),
                    ],
                  ),
                );
              },
            ),
            IconButton(
              icon: const Icon(FontAwesomeIcons.cameraRetro,
                  color: Color(0xFF6b4f4f)),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const CameraPage()),
                );
              },
            ),
            IconButton(
              icon:
                  const Icon(Icons.add_box_outlined, color: Color(0xFF6b4f4f)),
              onPressed: _pickImageFromGallery,
            ),
          ],
        ),
      ),
    );
  }
}
