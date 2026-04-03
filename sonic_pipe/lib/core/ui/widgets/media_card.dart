import 'package:flutter/material.dart';
import 'optimized_cover_image.dart';

class MediaCard extends StatelessWidget {
  final String? imageUrl;
  final String? title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool isOverlay; // <--- Nuevo: Controla si el texto va sobre la imagen

  const MediaCard({
    super.key,
    required this.imageUrl,
    this.title,
    this.subtitle,
    this.onTap,
    this.isOverlay = false, // Por defecto es falso (texto abajo)
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Widget que contiene los textos
    Widget buildTextContent({bool lightText = false}) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Text(
              title!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: lightText ? Colors.white : colorScheme.onSurface,
              ),
            ),
          if (subtitle != null)
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                fontSize: 11,
                color: lightText ? Colors.white70 : colorScheme.onSurfaceVariant.withOpacity(0.8),
              ),
            ),
        ],
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: RepaintBoundary(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Container(
                decoration: BoxDecoration(
                  color: colorScheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(5),
                ),
                clipBehavior: Clip.hardEdge,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    OptimizedCoverImage(imageUrl: imageUrl, cacheSize: 300),
                    if (isOverlay && (title != null || subtitle != null))
                      Positioned(
                        bottom: 0, left: 0, right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Colors.transparent, Colors.black87],
                            ),
                          ),
                          child: buildTextContent(lightText: true),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            // Si NO es overlay, dibujamos el texto abajo normalmente
            if (!isOverlay && (title != null || subtitle != null)) ...[
              const SizedBox(height: 8),
              buildTextContent(),
            ],
          ],
        ),
      ),
    );
  }
}