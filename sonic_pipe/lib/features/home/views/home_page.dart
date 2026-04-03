import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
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
                    childAspectRatio: 0.82, // Aumentado ligeramente para evitar overflow
                  ),
                  delegate: SliverChildBuilderDelegate(
                        (context, index) => MediaCard(
                      imageUrl: _controller.allSongs[index].coverUrl,
                      title: _controller.allSongs[index].title,
                      subtitle: _controller.allSongs[index].artist,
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
            height: 164, // Aumentado de 160 a 164 para dar margen al texto
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) => SizedBox(
                width: 120,
                child: MediaCard(
                  imageUrl: items[index].coverUrl,
                  title: items[index].title,
                  subtitle: items[index].artist,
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
    const int rows = 4;
    const int columns = 4;
    const int itemsPerPage = rows * columns;
    final int totalItems = _controller.allSongs.length;
    final int pageCount = (totalItems / itemsPerPage).ceil();

    return SliverToBoxAdapter(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double horizontalPadding = 24.0;
          final double totalGaps = 8.0 * (columns - 1);
          final double tileWidth = (constraints.maxWidth - horizontalPadding - totalGaps) / columns;

          // Ajustado de 0.75 a 0.72 para dar más espacio vertical al texto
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
                    return GridView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: 4,
                        crossAxisSpacing: 8,
                        childAspectRatio: tileRatio,
                      ),
                      itemCount: min(itemsPerPage, totalItems - (pageIndex * itemsPerPage)),
                      itemBuilder: (context, index) {
                        final songIndex = (pageIndex * itemsPerPage) + index;
                        return _FavoriteMiniCard(song: _controller.allSongs[songIndex]);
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
                    title: playlists[0].name,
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
                          title: playlists[1].name,
                          isOverlay: true,
                          isOffline: isOfflineMode,
                          aspectRatio: 1,
                        ),
                      if (playlists.length > 2) ...[
                        const SizedBox(height: spacing),
                        MediaCard(
                          imageUrl: playlists[2].coverUrl,
                          title: playlists[2].name,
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
                          title: playlists[3].name,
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
                            title: playlists[4].name,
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
                            title: playlists[5].name,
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
                            title: playlists[6].name,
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

class _FavoriteMiniCard extends StatelessWidget {
  final Song song;
  const _FavoriteMiniCard({required this.song});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AspectRatio(
          aspectRatio: 1,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              color: Theme.of(context).colorScheme.surfaceVariant,
            ),
            clipBehavior: Clip.antiAlias,
            child: OptimizedCoverImage(imageUrl: song.coverUrl, cacheSize: 120),
          ),
        ),
        const SizedBox(height: 3),
        Flexible(
          child: Text(
            song.title,
            maxLines: 1,
            textAlign: TextAlign.center,
            // Ajuste de altura de línea para evitar overflow de pixeles en la base
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              overflow: TextOverflow.ellipsis,
              height: 1.2,
            ),
          ),
        ),
      ],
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