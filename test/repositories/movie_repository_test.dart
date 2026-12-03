import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/models/movie.dart';
import 'package:southsea_cinema/repositories/movie_repository.dart';

import '../helpers/movie_fixtures.dart';

void main() {
  group('MovieRepository', () {
    test('loads movies from the Firestore movies collection', () async {
      final FakeFirebaseFirestore firestore = await seededMovieFirestore();
      final MovieRepository repository =
          MovieRepository(firestore: firestore);

      final List<Movie> movies = await repository.loadMoviesFromFirestore();

      expect(movies, hasLength(2));
      expect(movies[0].id, 'dracula');
      expect(movies[0].title, 'Dracula (1931)');
      expect(movies[0].ageRating, 'PG');
      expect(movies[0].ticketPrice, 7.50);
      expect(movies[0].posterPath, 'assets/images/dracula.jpg');
      expect(movies[1].id, 'halloween');
      expect(movies[1].title, 'Halloween (1978)');
      expect(movies[1].ageRating, '18');
      expect(movies[1].ticketPrice, 7.50);
      expect(movies[1].posterPath, 'assets/images/halloween.jpg');
    });

    test('uses the Firestore document ID as the movie ID', () async {
      final FakeFirebaseFirestore firestore = FakeFirebaseFirestore();
      final Movie movie = sampleMovies().first;
      await firestore.collection('movies').doc('firestore-id').set({
        ...movie.toJson(),
        'id': 'stale-id',
      });
      final MovieRepository repository =
          MovieRepository(firestore: firestore);

      final List<Movie> movies = await repository.loadMoviesFromFirestore();

      expect(movies.single.id, 'firestore-id');
      expect(movies.single.title, movie.title);
    });

    test('getMovieById returns the requested movie when found', () async {
      final FakeFirebaseFirestore firestore = await seededMovieFirestore();
      final MovieRepository repository =
          MovieRepository(firestore: firestore);

      final Movie? movie = await repository.getMovieById('halloween');

      expect(movie, isNotNull);
      expect(movie!.id, 'halloween');
      expect(movie.title, 'Halloween (1978)');
      expect(movie.ageRating, '18');
    });

    test('getMovieById returns null when the document is missing', () async {
      final FakeFirebaseFirestore firestore = FakeFirebaseFirestore();
      final MovieRepository repository =
          MovieRepository(firestore: firestore);

      final Movie? movie = await repository.getMovieById('missing');

      expect(movie, isNull);
    });
  });
}
