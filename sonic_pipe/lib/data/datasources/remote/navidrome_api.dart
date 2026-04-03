import 'subsonic_client.dart';
import 'navidrome_native_client.dart';
import '../../models/music.dart';

class NavidromeApi {
  final SubsonicClient _subsonicClient;
  final NavidromeNativeClient _nativeClient;

  NavidromeApi(this._subsonicClient, this._nativeClient);

  /// Obtiene canciones aleatorias usando el protocolo Subsonic
  Future<List<Song>> getRandomSongs({int size = 150}) async {
    final response = await _subsonicClient.get('getRandomSongs', {
      'size': size.toString(),
    });

    final randomSongs = response['randomSongs'];
    if (randomSongs == null || randomSongs['song'] == null) return [];

    final List<dynamic> songsJson = randomSongs['song'];

    // Usamos el factory de Song para mapear los datos
    return songsJson.map((json) => Song.fromJson(json, _subsonicClient)).toList();
  }

  /// Obtiene los álbumes más recientes (NEWLY ADDED RELEASES)
  Future<List<Album>> getRecentlyAddedAlbums({int size = 20}) async {
    final response = await _subsonicClient.get('getAlbumList2', {
      'type': 'newest',
      'size': size.toString(),
    });
    final albums = response['albumList2']?['album'];
    if (albums == null) return [];

    if (albums is List) {
      return albums.map((json) => Album.fromJson(json, _subsonicClient)).toList();
    } else {
      return [Album.fromJson(albums, _subsonicClient)];
    }
  }

  /// Obtiene las canciones favoritas (FAVORITES)
  Future<List<Song>> getStarredSongs({int size = 20}) async {
    final response = await _subsonicClient.get('getStarred', {});
    final songs = response['starred']?['song'];
    if (songs == null) return [];

    if (songs is List) {
      return songs.map((json) => Song.fromJson(json, _subsonicClient)).toList();
    } else {
      return [Song.fromJson(songs, _subsonicClient)];
    }
  }

  /// Obtiene las Playlists del usuario (AHORA TIPADO CON EL MODELO PLAYLIST)
  Future<List<Playlist>> getPlaylists() async {
    final response = await _subsonicClient.get('getPlaylists', {});
    final playlists = response['playlists']?['playlist'];
    if (playlists == null) return [];

    // Protección contra respuestas de 1 solo elemento de la API de Subsonic
    if (playlists is List) {
      return playlists.map((json) => Playlist.fromJson(json, _subsonicClient)).toList();
    } else {
      return [Playlist.fromJson(playlists, _subsonicClient)];
    }
  }

  /// Expone la capacidad de generar URLs de carátulas para IDs genéricos
  /// (como los de las Playlists)
  String buildCoverUrl(String? coverArtId) {
    if (coverArtId == null) return '';
    return _subsonicClient.buildUrl('getCoverArt', {'id': coverArtId});
  }

  /// Obtiene listas de álbumes por tipo (newest, frequent, recent, random, etc)
  Future<List<Album>> getAlbumListBy(String type, int size) async {
    final response = await _subsonicClient.get('getAlbumList2', {
      'type': type,
      'size': size.toString(),
    });

    final albums = response['albumList2']?['album'];
    if (albums == null) return [];

    if (albums is List) {
      return albums.map((json) => Album.fromJson(json, _subsonicClient)).toList();
    } else {
      // A veces la API devuelve un solo objeto si solo hay un resultado
      return [Album.fromJson(albums, _subsonicClient)];
    }
  }
}