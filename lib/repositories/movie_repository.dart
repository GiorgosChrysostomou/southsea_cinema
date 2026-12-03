import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:southsea_cinema/models/movie.dart';

class MovieRepository {
  final FirebaseFirestore _firestore;

  MovieRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<List<Movie>> loadMoviesFromFirestore() async {
    final QuerySnapshot<Map<String, dynamic>> snapshot =
        await _firestore.collection('movies').get();

    return snapshot.docs
        .map((QueryDocumentSnapshot<Map<String, dynamic>> document) {
      return Movie.fromJson({...document.data(), 'id': document.id});
    }).toList();
  }

  Future<Movie?> getMovieById(String id) async {
    final DocumentSnapshot<Map<String, dynamic>> document =
        await _firestore.collection('movies').doc(id).get();

    if (!document.exists) {
      return null;
    }

    return Movie.fromJson({...document.data()!, 'id': document.id});
  }
}
