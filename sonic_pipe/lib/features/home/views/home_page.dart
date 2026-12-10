import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'dart:ui'; // Necesario para el BackdropFilter (Blur)
import '../../../data/models/music.dart';
import 'dart:math';
import '../controllers/home_controller.dart';
import '../../../core/ui/widgets/media_card.dart';
import '../../../core/ui/widgets/media_list_tile.dart';
import '../../../core/ui/widgets/optimized_cover_image.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final HomeController _controller;
  bool _showDiagnostics = false;
  bool _isMockOffline = false;

  final PageController _favPageController = PageController();
  int _currentFavPage = 0;

  @override
  void initState() {
    super.initState();
    _controller = HomeController();
  }

  @override
  void dispose() {
    _controller.dispose();
    _favPageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: OrientationBuilder(
        builder: (context, orientation) {
          return ListenableBuilder(
            listenable: _controller,
            builder: (context, child) {
              if (_controller.isLoading) return const Center(child: CircularProgressIndicator());

              return orientation == Orientation.portrait
                  ? _buildVerticalLayout()
                  : _buildHorizontalLayout();
            },
          );
        },
      ),
      floatingActionButton: _buildCompactFab(),
    );
  }

  Widget _buildVerticalLayout() {
    return Stack(
      children: [
        CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(12, 40, 12, 0),
              sliver: SliverToBoxAdapter(child: _CustomSearchBar()),
            ),

            if (!_isMockOffline)
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(12, 12, 12, 0),
                sliver: SliverToBoxAdapter(child: _GenresRow()),
              ),

            _buildCompactHeader(_isMockOffline ? "BIBLIOTECA OFFLINE" : "ACCESO RÁPIDO"),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              sliver: SliverToBoxAdapter(
                child: _PlaylistsBentoGrid(
                  playlists: _controller.userPlaylists,
                  isOfflineMode: _isMockOffline,
                ),
              ),
            ),

            _buildHorizontalSection("RECIENTE", _controller.recentlyPlayed),
            _buildHorizontalSection("RECIÉN AÑADIDO", _controller.newlyAdded),

            if (!_isMockOffline) ...[
              _buildHorizontalSection("PARA TI", _controller.madeForYou),
              _buildHorizontalSection("DESCUBRIR", _controller.discover),
            ],

            _buildHorizontalSection("MÁS ESCUCHADO", _controller.mostPlayed),

            _buildCompactHeader("FAVORITOS"),
            _buildFavoritesList(),

            const SliverToBoxAdapter(child: SizedBox(height: 80)),
          ],
        ),
        if (_showDiagnostics) _buildDiagnosticOverlay(),
      ],
    );
  }

  Widget _buildHorizontalLayout() {
    return Row(
      children: [
        NavigationRail(
          minWidth: 56,
          destinations: const [
            NavigationRailDestination(icon: Icon(Icons.home_filled), label: Text('Home')),
            NavigationRailDestination(icon: Icon(Icons.cloud_off), label: Text('Offline')),
          ],
          selectedIndex: _isMockOffline ? 1 : 0,
          onDestinationSelected: (i) => setState(() => _isMockOffline = i == 1),
        ),
        Expanded(
          child: CustomScrollView(
            slivers: [
              _buildCompactHeader("MI MÚSICA"),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 5,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 0.82,
                  ),
                  delegate: SliverChildBuilderDelegate(
                        (context, index) => MediaCard(
                      imageUrl: _controller.allSongs[index].coverUrl,
                      title: _controller.allSongs[index].title ?? 'Desconocido',
                      subtitle: _controller.allSongs[index].artist ?? 'Desconocido',
                      isOffline: _isMockOffline,
                    ),
                    childCount: min(15, _controller.allSongs.length),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCompactHeader(String title) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 4),
      sliver: SliverToBoxAdapter(
        child: Text(
          title,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5, color: Colors.grey),
        ),
      ),
    );
  }

  Widget _buildHorizontalSection(String title, List<Song> items) {
    if (items.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());
    return SliverMainAxisGroup(
      slivers: [
        _buildCompactHeader(title),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 164,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) => SizedBox(
                width: 120,
                child: MediaCard(
                  imageUrl: items[index].coverUrl,
                  title: items[index].title ?? 'Desconocido',
                  subtitle: items[index].artist ?? 'Desconocido',
                  isOffline: _isMockOffline,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFavoritesList() {
    final Map<String, List<Song>> groupedFavs = {};
    for (var song in _controller.allSongs) {
      final String albumKey = song.album ?? 'Desconocido';
      if (!groupedFavs.containsKey(albumKey)) {
        groupedFavs[albumKey] = [];
      }
      groupedFavs[albumKey]!.add(song);
    }
    final List<List<Song>> folders = groupedFavs.values.toList();

    const int rows = 4;
    const int columns = 4;
    const int itemsPerPage = rows * columns;
    final int pageCount = (folders.length / itemsPerPage).ceil();

    return SliverToBoxAdapter(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double horizontalPadding = 24.0;
          final double totalGaps = 8.0 * (columns - 1);
          final double tileWidth = (constraints.maxWidth - horizontalPadding - totalGaps) / columns;
          final double tileRatio = 0.72;
          final double tileHeight = tileWidth / tileRatio;
          final double totalHeight = (tileHeight * rows) + (4 * (rows - 1)) + 24;

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: totalHeight - 20,
                child: PageView.builder(
                  controller: _favPageController,
                  onPageChanged: (index) => setState(() => _currentFavPage = index),
                  itemCount: pageCount,
                  itemBuilder: (context, pageIndex) {
                    final int start = pageIndex * itemsPerPage;
                    final int end = min(start + itemsPerPage, folders.length);
                    final List<List<Song>> pageItems = folders.sublist(start, end);

                    return GridView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: 4,
                        crossAxisSpacing: 8,
                        childAspectRatio: tileRatio,
                      ),
                      itemCount: pageItems.length,
                      itemBuilder: (context, index) {
                        return _FavoriteFolderCard(albumSongs: pageItems[index]);
                      },
                    );
                  },
                ),
              ),
              if (pageCount > 1)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(pageCount, (index) {
                      bool isActive = _currentFavPage == index;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        height: 4,
                        width: isActive ? 12 : 4,
                        decoration: BoxDecoration(
                          color: isActive
                              ? Theme.of(context).colorScheme.primary
                              : Colors.grey.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      );
                    }),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCompactFab() {
    return FloatingActionButton.small(
      heroTag: 'mode_toggle',
      backgroundColor: _isMockOffline ? Colors.green : null,
      onPressed: () => setState(() => _isMockOffline = !_isMockOffline),
      child: Icon(_isMockOffline ? Icons.cloud_off : Icons.cloud_done),
    );
  }

  Widget _buildDiagnosticOverlay() {
    return IgnorePointer(
      child: Stack(
        children: [
          PerformanceOverlay.allEnabled(),
          const Positioned(top: 80, left: 10, child: _FpsCounter()),
        ],
      ),
    );
  }
}

// --- WIDGETS PRIVADOS ---

class _GenresRow extends StatelessWidget {
  const _GenresRow();
  @override
  Widget build(BuildContext context) {
    final List<String> genres = ['Melodic Metal', 'Rock', 'OST', 'Lo-fi', 'Electronic'];
    return SizedBox(
      height: 32,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: genres.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Theme.of(context).colorScheme.primary.withOpacity(0.2)),
            ),
            child: Text(
              genres[index],
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.primary),
            ),
          );
        },
      ),
    );
  }
}

class _PlaylistsBentoGrid extends StatelessWidget {
  final List<Playlist> playlists;
  final bool isOfflineMode;

  const _PlaylistsBentoGrid({required this.playlists, this.isOfflineMode = false});

  @override
  Widget build(BuildContext context) {
    if (playlists.isEmpty) return const SizedBox();

    return LayoutBuilder(
      builder: (context, constraints) {
        const double spacing = 8.0;
        return Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: MediaCard(
                    imageUrl: playlists[0].coverUrl,
                    title: playlists[0].name ?? 'Playlist',
                    isOverlay: true,
                    isOffline: isOfflineMode,
                    aspectRatio: 1,
                  ),
                ),
                const SizedBox(width: spacing),
                Expanded(
                  flex: 1,
                  child: Column(
                    children: [
                      if (playlists.length > 1)
                        MediaCard(
                          imageUrl: playlists[1].coverUrl,
                          title: playlists[1].name ?? 'Playlist',
                          isOverlay: true,
                          isOffline: isOfflineMode,
                          aspectRatio: 1,
                        ),
                      if (playlists.length > 2) ...[
                        const SizedBox(height: spacing),
                        MediaCard(
                          imageUrl: playlists[2].coverUrl,
                          title: playlists[2].name ?? 'Playlist',
                          isOverlay: true,
                          isOffline: isOfflineMode,
                          aspectRatio: 1,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (playlists.length > 3) ...[
              const SizedBox(height: spacing),
              Row(
                children: [
                  Expanded(
                      child: MediaCard(
                          imageUrl: playlists[3].coverUrl,
                          title: playlists[3].name ?? 'Playlist',
                          isOverlay: true,
                          isOffline: isOfflineMode,
                          aspectRatio: 1
                      )
                  ),
                  if (playlists.length > 4) ...[
                    SizedBox(width: spacing),
                    Expanded(
                        child: MediaCard(
                            imageUrl: playlists[4].coverUrl,
                            title: playlists[4].name ?? 'Playlist',
                            isOverlay: true,
                            isOffline: isOfflineMode,
                            aspectRatio: 1
                        )
                    ),
                  ],
                  if (playlists.length > 5) ...[
                    SizedBox(width: spacing),
                    Expanded(
                        child: MediaCard(
                            imageUrl: playlists[5].coverUrl,
                            title: playlists[5].name ?? 'Playlist',
                            isOverlay: true,
                            isOffline: isOfflineMode,
                            aspectRatio: 1
                        )
                    ),
                  ],
                  if (playlists.length > 6) ...[
                    SizedBox(width: spacing),
                    Expanded(
                        child: MediaCard(
                            imageUrl: playlists[6].coverUrl,
                            title: playlists[6].name ?? 'Playlist',
                            isOverlay: true,
                            isOffline: isOfflineMode,
                            aspectRatio: 1
                        )
                    ),
                  ],
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _FavoriteFolderCard extends StatelessWidget {
  final List<Song> albumSongs;
  const _FavoriteFolderCard({required this.albumSongs});

  @override
  Widget build(BuildContext context) {
    final bool isFolder = albumSongs.length > 1;

    return InkWell(
      onTap: () {
        if (isFolder) {
          // CAMBIO: Usamos un panel inferior estilizado en lugar de Dialog
          _showModernFolder(context);
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    color: Theme.of(context).colorScheme.surfaceVariant,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: OptimizedCoverImage(imageUrl: albumSongs[0].coverUrl, cacheSize: 120),
                ),
                if (isFolder)
                  Positioned(
                    right: 4, top: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${albumSongs.length}',
                        style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 3),
          Flexible(
            child: Text(
              isFolder ? (albumSongs[0].album ?? 'Álbum Desconocido') : (albumSongs[0].title ?? 'Pista Desconocida'),
              maxLines: 1,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                overflow: TextOverflow.ellipsis,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showModernFolder(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => _ModernFolderPanel(songs: albumSongs),
    );
  }
}

class _ModernFolderPanel extends StatelessWidget {
  final List<Song> songs;
  const _ModernFolderPanel({required this.songs});

  @override
  Widget build(BuildContext context) {
    final double screenHeight = MediaQuery.of(context).size.height;

    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
      child: Container(
        height: screenHeight * 0.6, // Ocupa el 60% de la pantalla
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface.withOpacity(0.85),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            // Indicador de arrastre (Handle)
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Cabecera: Portada grande y títulos
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 10, offset: const Offset(0, 4)),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: OptimizedCoverImage(imageUrl: songs[0].coverUrl, cacheSize: 160),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          songs[0].album ?? 'Álbum Desconocido',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          songs[0].artist ?? 'Artista Desconocido',
                          style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${songs.length} CANCIONES FAVORITAS',
                          style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: Theme.of(context).colorScheme.primary, letterSpacing: 1),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const Divider(height: 1, indent: 20, endIndent: 20),

            // Lista de canciones
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                itemCount: songs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 4),
                itemBuilder: (context, index) {
                  return ListTile(
                    dense: true,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    leading: Text(
                      '${index + 1}'.padLeft(2, '0'),
                      style: const TextStyle(fontFamily: 'monospace', color: Colors.grey, fontSize: 12),
                    ),
                    title: Text(
                      songs[index].title ?? 'Sin título',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    trailing: const Icon(Icons.play_arrow_rounded, size: 20),
                    onTap: () {
                      Navigator.pop(context);
                      // Lógica de reproducción
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomSearchBar extends StatelessWidget {
  const _CustomSearchBar();
  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(splashColor: Colors.transparent, highlightColor: Colors.transparent),
      child: InkWell(
        onTap: () => showSearch(context: context, delegate: _MusicSearchDelegate()),
        child: Container(
          height: 40,
          decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.5), borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              const Icon(Icons.search, size: 18, color: Colors.grey),
              const SizedBox(width: 8),
              const Expanded(child: Text('Buscar música...', style: TextStyle(color: Colors.grey, fontSize: 12))),
              CircleAvatar(radius: 10, backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.2), child: const Text('J', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold))),
            ],
          ),
        ),
      ),
    );
  }
}

class _MusicSearchDelegate extends SearchDelegate<String> {
  final List<String> _recentSearches = ['Avatar - Hail the Apocalypse', 'Melodic Metal Mix', 'Jellyfin Stream List'];
  @override
  String get searchFieldLabel => 'Canciones, álbumes...';
  @override
  ThemeData appBarTheme(BuildContext context) => Theme.of(context).copyWith(inputDecorationTheme: const InputDecorationTheme(hintStyle: TextStyle(fontSize: 14, color: Colors.grey), border: InputBorder.none));
  @override
  List<Widget>? buildActions(BuildContext context) => [if (query.isNotEmpty) IconButton(icon: const Icon(Icons.clear, size: 20), onPressed: () => query = '')];
  @override
  Widget? buildLeading(BuildContext context) => IconButton(icon: const Icon(Icons.arrow_back_ios_new, size: 20), onPressed: () => close(context, ''));
  @override
  Widget buildResults(BuildContext context) => Center(child: Text('Resultados para: "$query"'));
  @override
  Widget buildSuggestions(BuildContext context) {
    final suggestions = query.isEmpty ? _recentSearches : _recentSearches.where((s) => s.toLowerCase().contains(query.toLowerCase())).toList();
    return ListView.builder(
      itemCount: suggestions.length,
      itemBuilder: (context, index) => ListTile(dense: true, leading: Icon(query.isEmpty ? Icons.history : Icons.search, size: 18, color: Colors.grey), title: Text(suggestions[index], style: const TextStyle(fontSize: 13)), onTap: () { query = suggestions[index]; showResults(context); }),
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
  void initState() { super.initState(); SchedulerBinding.instance.addPostFrameCallback(_tick); }
  void _tick(Duration timestamp) {
    if (!mounted) return;
    _frameCount++;
    final now = DateTime.now();
    final elapsed = now.difference(_lastCheck);
    if (elapsed.inMilliseconds >= 500) { setState(() { _fps = (_frameCount * 1000 ~/ elapsed.inMilliseconds); _frameCount = 0; _lastCheck = now; }); }
    SchedulerBinding.instance.addPostFrameCallback(_tick);
  }
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(4)), child: Text('$_fps FPS', style: const TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.bold)));
}