import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';
import '../widgets/empty_state.dart';
import '../widgets/foto_card.dart';
import 'detail_foto_screen.dart';
import '../services/kamera_preview_screen.dart';

enum UrutanGaleri { terbaru, terlama, judulAZ, judulZA }

/// Layar utama: galeri foto dokumentasi lapangan.
class GaleriScreen extends StatefulWidget {
  const GaleriScreen({super.key});

  @override
  State<GaleriScreen> createState() => _GaleriScreenState();
}

class _GaleriScreenState extends State<GaleriScreen> {
  final Set<String> _terpilihIds = {};
  final TextEditingController _cariController = TextEditingController();
  String _kataKunci = '';
  UrutanGaleri _urutan = UrutanGaleri.terbaru;

  bool get _modeSeleksi => _terpilihIds.isNotEmpty;

  @override
  void dispose() {
    _cariController.dispose();
    super.dispose();
  }

  /// Filter dan urutkan pada salinan daftar, bukan daftar asli provider.
  List<FotoDokumentasi> _filterDanUrutkan(List<FotoDokumentasi> daftarAsli) {
    final query = _kataKunci.trim().toLowerCase();

    final hasil = List<FotoDokumentasi>.of(daftarAsli).where((foto) {
      if (query.isEmpty) return true;
      return foto.judul.toLowerCase().contains(query);
    }).toList();

    hasil.sort((a, b) {
      switch (_urutan) {
        case UrutanGaleri.terbaru:
          return b.waktuAmbil.compareTo(a.waktuAmbil);
        case UrutanGaleri.terlama:
          return a.waktuAmbil.compareTo(b.waktuAmbil);
        case UrutanGaleri.judulAZ:
          return a.judul.toLowerCase().compareTo(b.judul.toLowerCase());
        case UrutanGaleri.judulZA:
          return b.judul.toLowerCase().compareTo(a.judul.toLowerCase());
      }
    });

    return hasil;
  }

  String _labelUrutan(UrutanGaleri urutan) {
    switch (urutan) {
      case UrutanGaleri.terbaru:
        return 'Terbaru';
      case UrutanGaleri.terlama:
        return 'Terlama';
      case UrutanGaleri.judulAZ:
        return 'Judul A–Z';
      case UrutanGaleri.judulZA:
        return 'Judul Z–A';
    }
  }

  void _toggleSeleksi(String id) {
    setState(() {
      if (_terpilihIds.contains(id)) {
        _terpilihIds.remove(id);
      } else {
        _terpilihIds.add(id);
      }
    });
  }

  void _batalSeleksi() {
    setState(() {
      _terpilihIds.clear();
    });
  }

  Future<void> _tampilkanDialogUbahJudul(
    BuildContext context,
    FotoDokumentasi foto,
  ) async {
    final controller = TextEditingController(text: foto.judul);
    final formKey = GlobalKey<FormState>();

    final String? judulBaru = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ubah Judul Foto'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Judul foto',
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Judul tidak boleh kosong';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(dialogContext).pop(controller.text.trim());
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (judulBaru != null && context.mounted) {
      context.read<DokumentasiProvider>().ubahJudul(foto.id, judulBaru);
      setState(() {
        _terpilihIds.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Judul diubah menjadi "$judulBaru"')),
      );
    }

    Future.delayed(const Duration(milliseconds: 300), controller.dispose);
  }

  Future<void> _konfirmasiHapusBanyak(BuildContext context) async {
    final jumlah = _terpilihIds.length;
    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Foto Terpilih'),
        content: Text('Hapus $jumlah foto yang dipilih dari galeri?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if ((yakin ?? false) && context.mounted) {
      final idsYangDihapus = Set<String>.from(_terpilihIds);
      await context.read<DokumentasiProvider>().hapusBanyak(idsYangDihapus);
      setState(() {
        _terpilihIds.clear();
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$jumlah foto dihapus')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sedangMemuat = context.watch<DokumentasiProvider>().sedangMemuat;

    return Scaffold(
      appBar: _modeSeleksi
          ? AppBar(
              leading: IconButton(
                icon: const Icon(Icons.close),
                tooltip: 'Batal seleksi',
                onPressed: _batalSeleksi,
              ),
              title: Text('${_terpilihIds.length} dipilih'),
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
              actions: [
                if (_terpilihIds.length == 1)
                  IconButton(
                    icon: const Icon(Icons.edit),
                    tooltip: 'Ubah judul',
                    onPressed: () {
                      final idTerpilih = _terpilihIds.first;
                      final provider = context.read<DokumentasiProvider>();
                      final foto = provider.daftarFoto.firstWhere(
                        (item) => item.id == idTerpilih,
                      );
                      _tampilkanDialogUbahJudul(context, foto);
                    },
                  ),
                IconButton(
                  icon: const Icon(Icons.delete),
                  tooltip: 'Hapus foto terpilih',
                  onPressed: () => _konfirmasiHapusBanyak(context),
                ),
              ],
            )
          : AppBar(
              title: const Text('Dokumentasi Lapangan'),
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
              actions: [
                PopupMenuButton<UrutanGaleri>(
                  icon: const Icon(Icons.sort),
                  tooltip: 'Urutkan foto',
                  onSelected: (pilihan) {
                    setState(() {
                      _urutan = pilihan;
                    });
                  },
                  itemBuilder: (context) => UrutanGaleri.values.map((opsi) {
                    final aktif = opsi == _urutan;
                    return PopupMenuItem<UrutanGaleri>(
                      value: opsi,
                      child: Row(
                        children: [
                          Icon(
                            aktif ? Icons.check : Icons.sort,
                            size: 18,
                            color: aktif ? Colors.deepPurple : Colors.grey,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _labelUrutan(opsi),
                            style: TextStyle(
                              fontWeight:
                                  aktif ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
      body: Consumer<DokumentasiProvider>(
        builder: (context, provider, child) {
          if (provider.kosong) return const EmptyState();

          final daftarTampil = _filterDanUrutkan(provider.daftarFoto);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: TextField(
                  controller: _cariController,
                  onChanged: (value) {
                    setState(() {
                      _kataKunci = value;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Cari judul foto...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _kataKunci.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _cariController.clear();
                              setState(() {
                                _kataKunci = '';
                              });
                            },
                          )
                        : null,
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: daftarTampil.isEmpty
                    ? Center(
                        child: Text(
                          'Tidak ada foto dengan judul "$_kataKunci"',
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.85,
                        ),
                        itemCount: daftarTampil.length,
                        itemBuilder: (context, indeks) {
                          final foto = daftarTampil[indeks];
                          return _itemGaleri(context, provider, foto);
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: _modeSeleksi
          ? null
          : FloatingActionButton(
              onPressed: sedangMemuat
                  ? null
                  : () => _tampilkanPilihanSumber(context),
              tooltip: 'Tambah foto',
              child: sedangMemuat
                  ? const CircularProgressIndicator()
                  : const Icon(Icons.add_a_photo),
            ),
    );
  }

  Widget _itemGaleri(
    BuildContext context,
    DokumentasiProvider provider,
    FotoDokumentasi foto,
  ) {
    final terpilih = _terpilihIds.contains(foto.id);

    return Dismissible(
      key: ValueKey(foto.id),
      direction: _modeSeleksi
          ? DismissDirection.none
          : DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) => _konfirmasiHapus(context, foto),
      onDismissed: (_) {
        provider.hapusFoto(foto.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Foto "${foto.judul}" dihapus')),
        );
      },
      child: FotoCard(
        foto: foto,
        terpilih: terpilih,
        onTap: () {
          if (_modeSeleksi) {
            _toggleSeleksi(foto.id);
          } else {
            _bukaDetail(context, foto);
          }
        },
        onLongPress: () => _toggleSeleksi(foto.id),
      ),
    );
  }

  void _bukaDetail(BuildContext context, FotoDokumentasi foto) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailFotoScreen(foto: foto, pathFoto: foto.pathFoto),
      ),
    );
  }

  Future<bool> _konfirmasiHapus(
    BuildContext context,
    FotoDokumentasi foto,
  ) async {
    final hasil = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Foto'),
        content: Text('Hapus foto "${foto.judul}" dari galeri?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return hasil ?? false;
  }

  void _tampilkanPilihanSumber(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Ambil dari Kamera'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tambahFoto(context, dariKamera: true);
              },
            ),
            ListTile(
              leading: const Icon(Icons.videocam),
              title: const Text('Kamera Langsung (Live Preview)'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const KameraPreviewScreen(),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tambahFoto(context, dariKamera: false);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _tambahFoto(
    BuildContext context, {
    required bool dariKamera,
  }) async {
    final status = dariKamera
        ? await mintaIzinKamera()
        : StatusIzin.diizinkan;

    if (!context.mounted) return;

    if (status == StatusIzin.ditolak) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Izin ditolak. Aktifkan izin untuk melanjutkan.'),
        ),
      );
      return;
    }

    if (status == StatusIzin.ditolakPermanen) {
      await _tampilkanDialogPengaturan(context);
      return;
    }

    final provider = context.read<DokumentasiProvider>();
    if (dariKamera) {
      await provider.tambahDariKamera();
    } else {
      await provider.tambahDariGaleri();
    }
  }

  Future<void> _tampilkanDialogPengaturan(BuildContext context) async {
    final buka = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Izin Diperlukan'),
        content: const Text(
          'Izin kamera/galeri ditolak permanen. '
          'Aktifkan izin melalui Pengaturan aplikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Nanti'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );

    if (buka ?? false) await bukaPengaturanAplikasi();
  }
}