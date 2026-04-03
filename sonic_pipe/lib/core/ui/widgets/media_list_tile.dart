import 'package:flutter/material.dart';
import 'optimized_cover_image.dart';

class MediaListTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? imageUrl;
  final Widget? trailing; // Permite inyectar íconos personalizados a la derecha
  final VoidCallback? onTap;
  final bool isOffline;

  const MediaListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.imageUrl,
    this.trailing,
    this.onTap,
    this.isOffline = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Mantenemos el Raster Cache aislando este componente
    return RepaintBoundary(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8), // Por si le quieres dar un efecto visual al tocar
        child: Padding(
          // Quitamos el padding horizontal duro para que sea flexible según donde lo uses,
          // pero mantenemos el vertical para separar las filas.
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              // 1. EL CONTENEDOR DE LA IMAGEN (Cuadrado estricto)
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(5),
                ),
                clipBehavior: Clip.hardEdge, // Seguimos siendo amigos de la GPU
                child: OptimizedCoverImage(
                  imageUrl: imageUrl,
                  cacheSize: 150, // ¡Importante! Aquí pasamos 150 en vez de 300 porque es pequeño
                ),
              ),
              const SizedBox(width: 16),

              // 2. TEXTOS
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: theme.colorScheme.onSurface,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2), // Un respiro visual mínimo
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ]
                  ],
                ),
              ),
              if (isOffline)
                const Icon(Icons.download_done, color: Colors.green, size: 16),
              const SizedBox(width: 8),
              // 3. WIDGET DE LA DERECHA (Flexible)
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ] else ...[
                // Ícono por defecto si no le pasas nada
                const SizedBox(width: 8),
                Icon(Icons.more_vert, color: theme.colorScheme.onSurfaceVariant, size: 20),
              ]
            ],
          ),
        ),
      ),
    );
  }
}