import '../datasources/remote/subsonic_client.dart';

// -----------------------------------------------------------------------------
// MODELO: SONG (Canción)
// Extraído de la interfaz Song de Feishin, optimizado para Navidrome
// -----------------------------------------------------------------------------
class Song {
  final String id;
  final String title; // Feishin lo llama 'name', Navidrome devuelve 'title'
  final String? artist;
  final String? album;
  final String? albumId;
  final int duration; // en segundos
  final int? trackNumber;
  final int? discNumber;
  final int? releaseYear;
  final String? genre;
  final int? playCount;
  final bool userFavorite;
  final String? coverArtId;

  // URLs generadas dinámicamente, al estilo Feishin
  final String streamUrl;
  final String? coverUrl;

  Song({
    required this.id,
    required this.title,
    this.artist,
    this.album,
    this.albumId,
    required this.duration,
    this.trackNumber,
    this.discNumber,
    this.releaseYear,
    this.genre,
    this.playCount,
    this.userFavorite = false,
    this.coverArtId,
    required this.streamUrl,
    this.coverUrl,
  });

  factory Song.fromJson(Map<String, dynamic> json, SubsonicClient client) {
    final coverArt = json['coverArt'] as String?;

    return Song(
      id: json['id']?.toString() ?? '',
      // Navidrome envía 'title', pero por si acaso revisamos 'name'
      title: json['title'] ?? json['name'] ?? 'Unknown Track',
      artist: json['artist'],
      album: json['album'],
      albumId: json['albumId'],
      duration: json['duration'] is int ? json['duration'] : int.tryParse(json['duration']?.toString() ?? '0') ?? 0,
      trackNumber: json['track'],
      discNumber: json['discNumber'],
      releaseYear: json['year'],
      genre: json['genre'],
      playCount: json['playCount'],
      userFavorite: json['starred'] != null, // En Subsonic, si tiene 'starred', es favorito
      coverArtId: coverArt,

      // La magia de Feishin: las URLs se construyen solas
      streamUrl: client.buildUrl('stream', {'id': json['id']?.toString() ?? ''}),
      coverUrl: coverArt != null ? client.buildUrl('getCoverArt', {'id': coverArt}) : null,
    );
  }
}

// -----------------------------------------------------------------------------
// MODELO: ALBUM (Álbum)
// Extraído de la interfaz Album de Feishin
// -----------------------------------------------------------------------------
class Album {
  final String id;
  final String name;
  final String? artist;
  final int? songCount;
  final int? duration;
  final int? releaseYear;
  final String? genre;
  final int? playCount;
  final bool userFavorite;
  final String? coverArtId;
  final String? coverUrl;

  Album({
    required this.id,
    required this.name,
    this.artist,
    this.songCount,
    this.duration,
    this.releaseYear,
    this.genre,
    this.playCount,
    this.userFavorite = false,
    this.coverArtId,
    this.coverUrl,
  });

  factory Album.fromJson(Map<String, dynamic> json, SubsonicClient client) {
    final coverArt = json['coverArt'] as String?;

    return Album(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? json['title'] ?? 'Unknown Album',
      artist: json['artist'],
      songCount: json['songCount'],
      duration: json['duration'],
      releaseYear: json['year'],
      genre: json['genre'],
      playCount: json['playCount'],
      userFavorite: json['starred'] != null,
      coverArtId: coverArt,
      coverUrl: coverArt != null ? client.buildUrl('getCoverArt', {'id': coverArt}) : null,
    );
  }
}

// -----------------------------------------------------------------------------
// MODELO: ARTIST (Artista Relacionado)
// Extraído de RelatedArtist / AlbumArtist en Feishin
// -----------------------------------------------------------------------------
class Artist {
  final String id;
  final String name;
  final int? albumCount;
  final bool userFavorite;
  final String? coverArtId;
  final String? coverUrl;

  Artist({
    required this.id,
    required this.name,
    this.albumCount,
    this.userFavorite = false,
    this.coverArtId,
    this.coverUrl,
  });

  factory Artist.fromJson(Map<String, dynamic> json, SubsonicClient client) {
    // Navidrome puede devolver coverArt en artistas o depender de un endpoint específico
    final coverArt = json['coverArt'] as String?;

    return Artist(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? 'Unknown Artist',
      albumCount: json['albumCount'],
      userFavorite: json['starred'] != null,
      coverArtId: coverArt,
      coverUrl: coverArt != null ? client.buildUrl('getCoverArt', {'id': coverArt}) : null,
    );
  }
}