import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';

/// Layar pratinjau kamera langsung menggunakan package camera.
class KameraPreviewScreen extends StatefulWidget {
  const KameraPreviewScreen({super.key});

  @override
  State<KameraPreviewScreen> createState() => _KameraPreviewScreenState();
}

class _KameraPreviewScreenState extends State<KameraPreviewScreen> {
  CameraController? _controller;
  bool _sedangMemuat = true;
  bool _sedangMenjepit = false;
  String? _pesanError;

  @override
  void initState() {
    super.initState();
    _inisialisasiKamera();
  }

  Future<void> _inisialisasiKamera() async {
    // 1. Cek / minta izin kamera terlebih dahulu
    final status = await mintaIzinKamera();
    if (!mounted) return;

    if (status == StatusIzin.ditolak) {
      setState(() {
        _sedangMemuat = false;
        _pesanError =
            'Izin kamera ditolak. Aktifkan izin kamera untuk menggunakan pratinjau langsung.';
      });
      return;
    }

    if (status == StatusIzin.ditolakPermanen) {
      setState(() {
        _sedangMemuat = false;
        _pesanError =
            'Izin kamera ditolak permanen. Buka Pengaturan aplikasi untuk mengaktifkannya.';
      });
      return;
    }

    // 2. Ambil daftar kamera dan pilih kamera belakang
    try {
      final daftarKamera = await availableCameras();
      if (daftarKamera.isEmpty) {
        setState(() {
          _sedangMemuat = false;
          _pesanError = 'Tidak ada kamera yang terdeteksi pada perangkat ini.';
        });
        return;
      }

      final kameraBelakang = daftarKamera.firstWhere(
        (kamera) => kamera.lensDirection == CameraLensDirection.back,
        orElse: () => daftarKamera.first,
      );

      final controller = CameraController(
        kameraBelakang,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _sedangMemuat = false;
      });
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() {
        _sedangMemuat = false;
        _pesanError = 'Gagal membuka kamera: ${e.description ?? e.code}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sedangMemuat = false;
        _pesanError = 'Terjadi kesalahan saat menyiapkan kamera: $e';
      });
    }
  }

  Future<void> _ambilFoto() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized || _sedangMenjepit) {
      return;
    }

    setState(() {
      _sedangMenjepit = true;
    });

    try {
      final XFile hasil = await controller.takePicture();
      if (!mounted) return;

      final fotoBaru = FotoDokumentasi.dariPath(hasil.path);
      context.read<DokumentasiProvider>().tambahFoto(fotoBaru);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto berhasil disimpan ke galeri')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil foto: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _sedangMenjepit = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kamera Langsung'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      backgroundColor: Colors.black,
      body: _bangunBody(),
    );
  }

  Widget _bangunBody() {
    if (_sedangMemuat) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    if (_pesanError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.no_photography, color: Colors.white70, size: 64),
              const SizedBox(height: 16),
              Text(
                _pesanError!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  setState(() {
                    _sedangMemuat = true;
                    _pesanError = null;
                  });
                  _inisialisasiKamera();
                },
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final controller = _controller!;
    return Stack(
      fit: StackFit.expand,
      children: [
        Center(child: CameraPreview(controller)),
        Positioned(
          bottom: 32,
          left: 0,
          right: 0,
          child: Center(
            child: FloatingActionButton.large(
              onPressed: _sedangMenjepit ? null : _ambilFoto,
              backgroundColor: Colors.white,
              foregroundColor: Colors.deepPurple,
              child: _sedangMenjepit
                  ? const CircularProgressIndicator()
                  : const Icon(Icons.camera_alt, size: 36),
            ),
          ),
        ),
      ],
    );
  }
}