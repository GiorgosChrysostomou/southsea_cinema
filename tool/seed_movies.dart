import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:southsea_cinema/firebase_options.dart';
import 'package:southsea_cinema/models/movie.dart';

final List<Movie> movies = [
  Movie(
    id: 'dracula',
    title: 'Dracula (1931)',
    synopsis:
        'Count Dracula leaves Transylvania for London, where he preys on the young and the beautiful.',
    ageRating: 'PG',
    runtime: '75 min',
    screeningTime: 'Thursday 22 Oct 2026, 18:00',
    ticketPrice: 7.50,
    posterPath: 'assets/images/dracula.jpg',
  ),
  Movie(
    id: 'halloween',
    title: 'Halloween (1978)',
    synopsis:
        'Fifteen years after a Halloween murder, Michael Myers escapes and returns to his hometown to kill again.',
    ageRating: '18',
    runtime: '91 min',
    screeningTime: 'Saturday 31 Oct 2026, 21:00',
    ticketPrice: 7.50,
    posterPath: 'assets/images/halloween.jpg',
  ),
];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SeedStatusApp(message: 'Uploading movies to Firestore...'));

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    final FirebaseFirestore firestore = FirebaseFirestore.instance;
    final WriteBatch batch = firestore.batch();

    for (final Movie movie in movies) {
      final Map<String, dynamic> data = movie.toJson()..remove('id');
      batch.set(firestore.collection('movies').doc(movie.id), data);
    }

    await batch.commit();
    runApp(const SeedStatusApp(message: 'Successfully uploaded 2 movies.'));
  } catch (error, stackTrace) {
    final String message = 'Failed to upload movies: $error';
    debugPrint(message);
    runApp(SeedStatusApp(message: message));
    Error.throwWithStackTrace(error, stackTrace);
  }
}

class SeedStatusApp extends StatelessWidget {
  final String message;

  const SeedStatusApp({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SelectableText(message, textAlign: TextAlign.center),
          ),
        ),
      ),
    );
  }
}
