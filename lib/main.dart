import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:gallery_saver_plus/gallery_saver.dart';
import 'package:flutter/rendering.dart';
List<CameraDescription> cameras = [];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  cameras = await availableCameras();
  runApp(const MyApp());
}

/* ================= APP ================= */

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Camera Pro',
      theme: ThemeData.dark(),
      home: const CameraScreen(),
    );
  }
}

/* ================= CAMERA SCREEN ================= */

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? controller;
  bool isReady = false;
  int cameraIndex = 0;

  final GlobalKey _previewKey = GlobalKey();

  Color? selectedFilter;
  final Map<String, Color?> filters = {
    "Original": null,
    "Sepia": Colors.brown,
    "Blue": Colors.blue,
    "Red": Colors.red,
    "B&W": Colors.grey,
  };

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    controller = CameraController(
      cameras[cameraIndex],
      ResolutionPreset.high,
      enableAudio: false,
    );
    await controller!.initialize();
    setState(() => isReady = true);
  }

  Future<void> _switchCamera() async {
    cameraIndex = cameraIndex == 0 ? 1 : 0;
    isReady = false;
    setState(() {});
    await controller?.dispose();
    await _initCamera();
  }

  Future<void> _capture() async {
    try {
      final boundary =
          _previewKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      final pngBytes = byteData!.buffer.asUint8List();

      final file =
          await File('${Directory.systemTemp.path}/camera.png').create();
      await file.writeAsBytes(pngBytes);

      await GallerySaver.saveImage(file.path);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("📸 บันทึกรูปเรียบร้อย")),
      );
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  /* ================= UI ================= */

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text("Camera Pro"),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Column(
        children: [
          /// CAMERA PREVIEW
          Expanded(
            child: isReady
                ? Stack(
                    children: [
                      RepaintBoundary(
                        key: _previewKey,
                        child: selectedFilter == null
                            ? CameraPreview(controller!)
                            : ColorFiltered(
                                colorFilter: ColorFilter.mode(
                                  selectedFilter!,
                                  BlendMode.color,
                                ),
                                child: CameraPreview(controller!),
                              ),
                      ),
                      Positioned(
                        top: 60,
                        right: 20,
                        child: _glassButton(
                          icon: Icons.cameraswitch,
                          onTap: _switchCamera,
                        ),
                      ),
                    ],
                  )
                : const Center(child: CircularProgressIndicator()),
          ),

          /// FILTER BAR
          Container(
            height: 90,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: const BoxDecoration(
              color: Colors.black,
            ),
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: filters.entries.map((e) {
                final active = selectedFilter == e.value;
                return GestureDetector(
                  onTap: () => setState(() => selectedFilter = e.value),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(
                      color: active ? Colors.white : Colors.grey[850],
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Center(
                      child: Text(
                        e.key,
                        style: TextStyle(
                          color: active ? Colors.black : Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          /// CONTROL BAR
          Container(
            height: 110,
            decoration: BoxDecoration(
              color: Colors.black,
              boxShadow: [
                BoxShadow(
                  color: Colors.white.withOpacity(0.05),
                  blurRadius: 10,
                )
              ],
            ),
            child: Center(
              child: GestureDetector(
                onTap: _capture,
                child: Container(
                  width: 75,
                  height: 75,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 5),
                  ),
                  child: Container(
                    margin: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /* ================= GLASS BUTTON ================= */

  Widget _glassButton({required IconData icon, VoidCallback? onTap}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: InkWell(
          onTap: onTap,
          child: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.4),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Colors.white24),
            ),
            child: Icon(icon, color: Colors.white),
          ),
        ),
      ),
    );
  }
}
