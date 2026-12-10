import 'package:flutter/material.dart';
import '../../../data/datasources/remote/subsonic_client.dart';
import '../../../data/datasources/remote/navidrome_api.dart';
import '../../../data/datasources/remote/navidrome_native_client.dart';
import '../../../data/models/music.dart';

class HomeController extends ChangeNotifier {
  bool isLoading = true;
  String? errorMessage;

  List<Song> allSongs = [];
  List<Playlist> userPlaylists = [];
  List<Song> newlyAdded = [];
  List<Song> mostPlayed = [];
  List<Song> recentlyPlayed = [];
  List<Song> discover = [];

  // Listas adicionales para completar "Los Generales" según el XSD
  List<Song> madeForYou = [];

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

    _api = NavidromeApi(subClient, nativeClient);
    fetchData();
  }

  Future<void> fetchData() async {
    try {
      isLoading = true;
      errorMessage = null;
      notifyListeners();

      final results = await Future.wait([
        _api.getRandomSongs(size: 20),
        _api.getRecentlyAddedAlbums(size: 15),
        // AUMENTADO: De 10 a 50 para que la agrupación por álbumes sea efectiva
        _api.getStarredSongs(size: 50),
        _api.getPlaylists(),
        _api.getAlbumListBy('frequent', 15),
        _api.getAlbumListBy('recent', 15),
      ]);

      discover = results[0] as List<Song>;

      final recentAlbums = results[1] as List<Album>;
      newlyAdded = _mapAlbumsToSongs(recentAlbums);

      // Canciones favoritas (Starred)
      allSongs = results[2] as List<Song>;

      // Playlists: Tomamos 7 para el Bento Grid diseñado
      final allPlaylists = results[3] as List<Playlist>;
      userPlaylists = allPlaylists.take(7).toList();

      mostPlayed = _mapAlbumsToSongs(results[4] as List<Album>);
      recentlyPlayed = _mapAlbumsToSongs(results[5] as List<Album>);

    } catch (e) {
      errorMessage = "Error al sincronizar biblioteca: $e";
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // Mapeo optimizado: Aseguramos que los metadatos ID3 básicos estén presentes
  List<Song> _mapAlbumsToSongs(List<Album> albums) {
    return albums.map((a) => Song(
      id: a.id,
      title: a.name,
      artist: a.artist,
      album: a.name, // Importante para la consistencia
      duration: 0,
      streamUrl: '',
      coverUrl: a.coverUrl,
    )).toList();
  }
}