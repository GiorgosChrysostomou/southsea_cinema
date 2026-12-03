import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:southsea_cinema/models/movie.dart';
import 'package:southsea_cinema/repositories/movie_repository.dart';

import 'movie_fixtures.dart';

class FakeMovieRepository extends MovieRepository {
  final Completer<List<Movie>>? completer;

  FakeMovieRepository({this.completer})
      : super(firestore: FakeFirebaseFirestore());

  @override
  Future<List<Movie>> loadMoviesFromFirestore() {
    if (completer != null) {
      return completer!.future;
    }
    return Future.value(sampleMovies());
  }
}

class FailingMovieRepository extends MovieRepository {
  FailingMovieRepository() : super(firestore: FakeFirebaseFirestore());

  @override
  Future<List<Movie>> loadMoviesFromFirestore() {
    return Future.error(Exception('could not load films from Firestore'));
  }
}
