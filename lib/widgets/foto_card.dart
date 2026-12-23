import 'dart:io';
import 'package:flutter/material.dart';
import '../models/foto_dokumentasi.dart';

class FotoCard extends StatelessWidget {
  const FotoCard({
    super.key,
    required this.foto,
    required this.onTap,
    required this.onLongPress,
    this.terpilih = false,
  });

  final FotoDokumentasi foto;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final bool terpilih;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(12),
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: terpilih
              ? const BorderSide(color: Colors.deepPurple, width: 3)
              : BorderSide.none,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Image.file(
                    File(foto.pathFoto),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return const Center(child: Icon(Icons.broken_image));
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    foto.judul,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            if (terpilih) ...[
              Container(
                color: Colors.deepPurple.withValues(alpha: 0.25),
              ),
              const Positioned(
                top: 8,
                right: 8,
                child: CircleAvatar(
                  radius: 14,
                  backgroundColor: Colors.deepPurple,
                  child: Icon(Icons.check, color: Colors.white, size: 18),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}