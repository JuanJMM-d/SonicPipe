import 'package:flutter/material.dart';
import 'optimized_cover_image.dart';

class MediaCard extends StatelessWidget {
  final String? imageUrl;
  final String? title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool isOverlay;
  final bool isOffline; // <--- Nuevo
  final double aspectRatio; // <--- Nuevo

  const MediaCard({
    super.key,
    required this.imageUrl,
    this.title,
    this.subtitle,
    this.onTap,
    this.isOverlay = false,
    this.isOffline = false,
    this.aspectRatio = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: aspectRatio,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: theme.colorScheme.surfaceVariant,
              ),
              clipBehavior: Clip.hardEdge,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  OptimizedCoverImage(imageUrl: imageUrl, cacheSize: 300),
                  // Icono de descarga arriba a la derecha
                  if (isOffline)
                    const Positioned(
                      top: 8, right: 8,
                      child: Icon(Icons.download_done_rounded, color: Colors.greenAccent, size: 18),
                    ),
                  if (isOverlay)
                    Positioned(
                      bottom: 0, left: 0, right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Colors.black],
                          ),
                        ),
                        child: Text(title ?? "", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (!isOverlay && title != null) ...[
            const SizedBox(height: 8),
            Text(title!, maxLines: 1, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            if (subtitle != null) Text(subtitle!, maxLines: 1, style: TextStyle(fontSize: 11, color: theme.colorScheme.onSurfaceVariant)),
          ]
        ],
      ),
    );
  }
}