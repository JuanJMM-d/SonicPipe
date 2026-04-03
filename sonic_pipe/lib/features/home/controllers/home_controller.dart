import 'package:flutter/material.dart';

// Importamos la arquitectura definitiva que porteamos
import '../../../data/datasources/remote/subsonic_client.dart';
import '../../../data/datasources/remote/navidrome_api.dart';
import '../../../data/datasources/remote/navidrome_native_client.dart';
import '../../../data/models/music.dart';

class HomeController extends ChangeNotifier {
  // Estado de la UI
  bool isLoading = true;
  String? errorMessage;

  // Listas de datos fuertemente tipadas
  List<Song> allSongs = [];
  List<Song> playlistSongs = [];
  List<Song> madeForYou = [];
  List<Song> newlyAdded = [];
  List<Song> mostPlayed = [];
  List<Song> exploreLibrary = [];
  List<Song> recentlyPlayed = [];
  List<Song> recentlyReleased = [];
  List<Song> discover = [];

  // La instancia de nuestra API porteada
  late final NavidromeApi _api;

  HomeController() {
    _initializeApi();
  }

  void _initializeApi() {
    const baseUrl = 'https://nd.navijell.duckdns.org';
    const user = 'juan';
    const pass = '1928';

    final subClient = SubsonicClient(
      baseUrl: baseUrl,
      username: user,
      password: pass,
    );

    final nativeClient = NavidromeNativeClient(
      baseUrl: baseUrl,
      username: user,
      password: pass,
    );

    // Ahora NavidromeApi recibe ambos clientes y el error desaparece
    _api = NavidromeApi(subClient, nativeClient);

    fetchData();
  }

  Future<void> fetchData() async {
    try {
      isLoading = true;
      errorMessage = null;
      notifyListeners();

      // Ejecutamos peticiones paralelas para llenar cada sección con datos reales
      // según la lógica de Feishin y el protocolo Subsonic
      final results = await Future.wait([
        _api.getRandomSongs(size: 20),           // Para DISCOVER
        _api.getRecentlyAddedAlbums(size: 15),   // Para NEWLY ADDED
        _api.getStarredSongs(size: 10),          // Para FAVORITES (Sección inferior)
        _api.getPlaylists(),                     // Para PLAYLISTS (Grid superior)
        // Agregamos peticiones para las secciones faltantes
        _api.getAlbumListBy('frequent', 15),     // Para MOST PLAYED
        _api.getAlbumListBy('recent', 15),       // Para RECENTLY PLAYED
      ]);

      // 1. Discover (Mezcla aleatoria)
      discover = results[0] as List<Song>;

      // 2. Newly Added (Álbumes recientes convertidos a items de lista)
      final recentAlbums = results[1] as List<Album>;
      newlyAdded = _mapAlbumsToSongs(recentAlbums);

      // 3. Favorites (Canciones con estrella)
      allSongs = results[2] as List<Song>;

      // 4. Playlists (Grid superior)
      final rawPlaylists = results[3] as List<Map<String, dynamic>>;
      playlistSongs = rawPlaylists.take(5).map((p) => Song(
        id: p['id'],
        title: p['name'],
        duration: 0,
        streamUrl: '',
        coverUrl: _api.buildCoverUrl(p['coverArt']), // Ya no dará error
      )).toList();

      // 5. Most Played y Recently Played
      mostPlayed = _mapAlbumsToSongs(results[4] as List<Album>);
      recentlyPlayed = _mapAlbumsToSongs(results[5] as List<Album>);

    } catch (e) {
      errorMessage = "Error al sincronizar biblioteca: $e";
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // Helper para convertir álbumes en objetos Song para tu UI actual
  List<Song> _mapAlbumsToSongs(List<Album> albums) {
    return albums.map((a) => Song(
      id: a.id,
      title: a.name,
      artist: a.artist,
      duration: 0,
      streamUrl: '',
      coverUrl: a.coverUrl,
    )).toList();
  }
}