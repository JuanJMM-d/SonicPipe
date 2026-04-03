import '../datasources/remote/subsonic_client.dart';

// -----------------------------------------------------------------------------
// MODELO: SONG (Canción / Child en el XSD)
// -----------------------------------------------------------------------------
class Song {
  final String id;
  final String title;
  final String? artist;
  final String? album;
  final String? albumId;
  final int duration;
  final int? trackNumber;
  final int? discNumber;
  final int? releaseYear;
  final String? genre;
  final int? playCount;
  final bool userFavorite;
  final String? coverArtId;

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
      userFavorite: json['starred'] != null,
      coverArtId: coverArt,
      streamUrl: client.buildUrl('stream', {'id': json['id']?.toString() ?? ''}),
      coverUrl: coverArt != null ? client.buildUrl('getCoverArt', {'id': coverArt}) : null,
    );
  }
}

// -----------------------------------------------------------------------------
// MODELO: ALBUM (Álbum)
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

// -----------------------------------------------------------------------------
// MODELO: PLAYLIST (Lista de Reproducción)
// Basado en <xs:complexType name="Playlist">
// -----------------------------------------------------------------------------
class Playlist {
  final String id;
  final String name;
  final String? comment;
  final String? owner;
  final bool isPublic;
  final int songCount;
  final int duration;
  final String? coverArtId;
  final String? coverUrl;

  Playlist({
    required this.id,
    required this.name,
    this.comment,
    this.owner,
    this.isPublic = false,
    required this.songCount,
    required this.duration,
    this.coverArtId,
    this.coverUrl,
  });

  factory Playlist.fromJson(Map<String, dynamic> json, SubsonicClient client) {
    final coverArt = json['coverArt'] as String?;

    return Playlist(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? 'Unknown Playlist',
      comment: json['comment'],
      owner: json['owner'],
      isPublic: json['public'] == true,
      songCount: json['songCount'] ?? 0,
      duration: json['duration'] ?? 0,
      coverArtId: coverArt,
      coverUrl: coverArt != null ? client.buildUrl('getCoverArt', {'id': coverArt}) : null,
    );
  }
}

// -----------------------------------------------------------------------------
// MODELO: GENRE (Género)
// Basado en <xs:complexType name="Genre">
// -----------------------------------------------------------------------------
class Genre {
  final String name; // En Subsonic, el nombre suele usarse como ID
  final int songCount;
  final int albumCount;

  Genre({
    required this.name,
    required this.songCount,
    required this.albumCount,
  });

  factory Genre.fromJson(Map<String, dynamic> json) {
    return Genre(
      name: json['value'] ?? json['name'] ?? 'Unknown Genre', // Subsonic usa 'value' para el texto mixto
      songCount: json['songCount'] ?? 0,
      albumCount: json['albumCount'] ?? 0,
    );
  }
}

// -----------------------------------------------------------------------------
// MODELO: INTERNET RADIO STATION (Radio por Internet)
// Basado en <xs:complexType name="InternetRadioStation">
// -----------------------------------------------------------------------------
class InternetRadioStation {
  final String id;
  final String name;
  final String streamUrl;
  final String? homePageUrl;

  InternetRadioStation({
    required this.id,
    required this.name,
    required this.streamUrl,
    this.homePageUrl,
  });

  factory InternetRadioStation.fromJson(Map<String, dynamic> json) {
    return InternetRadioStation(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? 'Unknown Station',
      streamUrl: json['streamUrl'] ?? '',
      homePageUrl: json['homePageUrl'],
    );
  }
}