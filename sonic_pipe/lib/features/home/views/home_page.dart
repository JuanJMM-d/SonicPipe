import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../../data/models/music.dart';
import 'dart:math';
// Importamos el controlador y los widgets reutilizables
import '../controllers/home_controller.dart';
import '../../../core/ui/widgets/media_card.dart';
import '../../../core/ui/widgets/media_list_tile.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final HomeController _controller;
  bool _showDiagnostics = false;

  @override
  void initState() {
    super.initState();
    // Instanciamos el controlador, el cual automáticamente comenzará a descargar y procesar
    _controller = HomeController();
  }

  @override
  void dispose() {
    // Es vital liberar el controlador cuando la vista se destruye para evitar fugas de memoria
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: Stack(
        children: [
          SafeArea(
            // ListenableBuilder reconstruye esta porción del árbol cuando el controlador llama a notifyListeners()
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, child) {
                // Manejo de estados de carga y error dictados por el controlador
                if (_controller.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (_controller.errorMessage != null) {
                  return Center(child: Text(_controller.errorMessage!));
                }

                if (_controller.allSongs.isEmpty) {
                  return const Center(child: Text("No se encontraron canciones."));
                }

                return CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  cacheExtent: 300,
                  slivers: [
                    const SliverPadding(
                      padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                      sliver: SliverToBoxAdapter(child: _CustomSearchBar()),
                    ),

                    _buildSectionHeader("PLAYLISTS"),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverToBoxAdapter(
                        // Consumimos las listas ya particionadas directamente del controlador
                        child: _PlaylistsGrid(songs: _controller.playlistSongs),
                      ),
                    ),

                    _buildHorizontalSection("MADE FOR YOU", _controller.madeForYou),
                    _buildHorizontalSection("NEWLY ADDED RELEASES", _controller.newlyAdded),
                    _buildHorizontalSection("MOST PLAYED", _controller.mostPlayed),
                    _buildHorizontalSection("EXPLORE FROM YOUR LIBRARY", _controller.exploreLibrary),
                    _buildHorizontalSection("RECENTLY PLAYED", _controller.recentlyPlayed),
                    _buildHorizontalSection("RECENTLY RELEASED", _controller.recentlyReleased),
                    _buildHorizontalSection("DISCOVER", _controller.discover),

                    _buildSectionHeader("FAVORITES"),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                              (context, index) {
                            final song = _controller.allSongs[index % _controller.allSongs.length];

                            return MediaListTile(
                              title: song.title,
                              subtitle: song.artist ?? "Unknown Artist",
                              imageUrl: song.coverUrl,
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text("SEC", style: TextStyle(color: theme.colorScheme.outline, fontSize: 10)),
                                  const SizedBox(width: 8),
                                  Icon(Icons.chevron_right, color: theme.colorScheme.onSurfaceVariant, size: 20),
                                ],
                              ),
                              onTap: () {
                                // Lógica de reproducción
                              },
                            );
                          },
                          childCount: _controller.allSongs.length > 10 ? 10 : _controller.allSongs.length,
                          addAutomaticKeepAlives: false,
                          addRepaintBoundaries: false,
                        ),
                      ),
                    ),

                    const SliverToBoxAdapter(child: SizedBox(height: 100)),
                  ],
                );
              },
            ),
          ),

          // DIAGNÓSTICOS
          if (_showDiagnostics) ...[
            PerformanceOverlay.allEnabled(),
            const Positioned(top: 100, left: 10, child: _FpsCounter()),
          ],
          Positioned(
            top: 10, right: 10,
            child: FloatingActionButton.small(
              backgroundColor: colorScheme.primaryContainer,
              onPressed: () => setState(() => _showDiagnostics = !_showDiagnostics),
              child: Icon(Icons.speed, color: colorScheme.onPrimaryContainer, size: 18),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
      sliver: SliverToBoxAdapter(
        child: Text(
          title,
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
      ),
    );
  }

  // ... (imports y resto de la clase HomePage igual)

  Widget _buildHorizontalSection(String title, List<Song> items) {
    if (items.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());

    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
            child: Text(
              title,
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
          ),
          SizedBox(
            // Aumentamos la altura para dar espacio al título y artista
            height: 200,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: items.length,
              addAutomaticKeepAlives: false,
              addRepaintBoundaries: false,
              separatorBuilder: (context, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final item = items[index];
                return SizedBox(
                  width: 140,
                  child: MediaCard(
                    imageUrl: item.coverUrl,
                    // Mostramos el título de la canción/álbum
                    title: item.title,
                    // Mostramos el artista debajo
                    subtitle: item.artist ?? "Unknown Artist",
                    onTap: () {
                      // Acción al tocar
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------------------------
// WIDGETS LOCALES QUE SOLO PERTENECEN AL HOMEPAGE
// ----------------------------------------------------------------------

// Dentro de lib/features/home/views/home_page.dart

class _PlaylistsGrid extends StatelessWidget {
  final List<Song> songs;
  const _PlaylistsGrid({required this.songs});

  @override
  Widget build(BuildContext context) {
    if (songs.isEmpty) return const SizedBox();
    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        final h = max(0.0, (totalWidth - 12) / 2);

        Widget buildCard(int index) {
          final targetIndex = songs.length > index ? index : 0;
          final playlist = songs[targetIndex];
          return MediaCard(
            imageUrl: playlist.coverUrl,
            title: playlist.title,
            subtitle: null,   // <--- Quitamos el "artista" para Playlists
            isOverlay: true,  // <--- Activamos el texto sobre la imagen
          );
        }

        return SizedBox(
          height: h, // <--- Volvemos a la altura original sin padding extra
          child: Row(
            children: [
              Expanded(child: buildCard(0)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(child: buildCard(1)),
                          const SizedBox(width: 12),
                          Expanded(child: buildCard(2)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(child: buildCard(3)),
                          const SizedBox(width: 12),
                          Expanded(child: buildCard(4)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CustomSearchBar extends StatelessWidget {
  const _CustomSearchBar();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: colorScheme.surfaceVariant,
        borderRadius: BorderRadius.circular(5),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Icon(Icons.search, color: colorScheme.onSurfaceVariant, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Search Song, Album...',
              style: TextStyle(color: colorScheme.onSurfaceVariant.withOpacity(0.6), fontSize: 15),
            ),
          ),
          CircleAvatar(
            radius: 16,
            backgroundColor: colorScheme.primary,
            child: Text(
              'A',
              style: TextStyle(color: colorScheme.onPrimary, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _FpsCounter extends StatefulWidget {
  const _FpsCounter();

  @override
  State<_FpsCounter> createState() => _FpsCounterState();
}

class _FpsCounterState extends State<_FpsCounter> {
  int _fps = 0;
  int _frameCount = 0;
  DateTime _lastCheck = DateTime.now();

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addPostFrameCallback(_tick);
  }

  void _tick(Duration timestamp) {
    if (!mounted) return;
    _frameCount++;
    final now = DateTime.now();
    final elapsed = now.difference(_lastCheck);
    if (elapsed.inMilliseconds >= 500) {
      setState(() {
        _fps = (_frameCount * 1000 ~/ elapsed.inMilliseconds);
        _frameCount = 0;
        _lastCheck = now;
      });
    }
    SchedulerBinding.instance.addPostFrameCallback(_tick);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
          color: Colors.green.withOpacity(0.8),
          borderRadius: BorderRadius.circular(5)
      ),
      child: Text('$_fps FPS', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
    );
  }
}