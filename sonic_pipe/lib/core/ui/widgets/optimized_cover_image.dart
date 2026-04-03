import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

class OptimizedCoverImage extends StatelessWidget {
  final String? imageUrl;
  final int cacheSize;

  const OptimizedCoverImage({
    super.key,
    required this.imageUrl,
    this.cacheSize = 300, // 300 por defecto para tarjetas grandes
  });

  @override
  Widget build(BuildContext context) {
    if (imageUrl == null || imageUrl!.isEmpty) {
      return const Center(child: Icon(Icons.album, color: Colors.grey, size: 40));
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. FONDO AMBIENTAL OPTIMIZADO (GPU Friendly)
        CachedNetworkImage(
          imageUrl: imageUrl!,
          fit: BoxFit.cover,
          memCacheWidth: 20, // Ultra ligero
          errorWidget: (context, url, error) => const SizedBox(),
        ),
        Container(color: Colors.black.withOpacity(0.65)),

        // 2. IMAGEN ORIGINAL (Perfectamente encuadrada)
        CachedNetworkImage(
          imageUrl: imageUrl!,
          fit: BoxFit.contain,
          memCacheWidth: cacheSize,
          errorWidget: (context, url, error) => const Center(
            child: Icon(Icons.broken_image, color: Colors.grey, size: 40),
          ),
        ),
      ],
    );
  }
}