import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:southsea_cinema/constants.dart';
import 'package:southsea_cinema/firebase_options.dart';
import 'package:southsea_cinema/views/home_view.dart';
import 'package:southsea_cinema/views/basket_view.dart';
import 'package:southsea_cinema/views/auth_view.dart';
import 'package:southsea_cinema/views/settings_view.dart';
import 'package:southsea_cinema/repositories/auth_repository.dart';
import 'package:southsea_cinema/repositories/basket_repository.dart';
import 'package:southsea_cinema/repositories/bookings_repository.dart';
import 'package:southsea_cinema/repositories/movie_repository.dart';
import 'package:southsea_cinema/repositories/settings_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const SouthseaCinemaApp());
}

class SouthseaCinemaApp extends StatefulWidget {
  final AuthRepository? authRepository;
  final BookingsRepository? bookingsRepository;
  final MovieRepository? movieRepository;
  final SettingsRepository? settingsRepository;

  const SouthseaCinemaApp({
    super.key,
    this.authRepository,
    this.bookingsRepository,
    this.movieRepository,
    this.settingsRepository,
  });

  @override
  State<SouthseaCinemaApp> createState() => _SouthseaCinemaAppState();
}

class _SouthseaCinemaAppState extends State<SouthseaCinemaApp> {
  late final AuthRepository _authRepository;
  late final BookingsRepository _bookingsRepository;
  late final SettingsRepository _settingsRepository;
  final GlobalKey<ScaffoldMessengerState> _scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<User?>? _authSubscription;
  User? _currentUser;
  bool _isDarkMode = true;
  int _settingsLoadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _authRepository = widget.authRepository ?? AuthRepository();
    _bookingsRepository = widget.bookingsRepository ?? BookingsRepository();
    _settingsRepository = widget.settingsRepository ?? SettingsRepository();
    _currentUser = _authRepository.currentUser;
    _authSubscription = _authRepository.authStateChanges.listen(
      _handleAuthStateChanged,
      onError: _handleAuthStateError,
    );
    if (_currentUser != null) {
      _handleAuthStateChanged(_currentUser);
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  void _handleAuthStateChanged(User? user) {
    final int generation = ++_settingsLoadGeneration;
    final bool loggingOut = _currentUser != null && user == null;
    _currentUser = user;

    if (loggingOut) {
      basketRepository.clearBasket();
    }

    if (user == null) {
      _applyDarkMode(true);
      return;
    }

    setState(() {
      _isDarkMode = true;
    });
    unawaited(_loadUserSettings(user, generation));
  }

  Future<void> _loadUserSettings(User user, int generation) async {
    try {
      final settings = await _settingsRepository.loadSettings(user.uid);
      if (!mounted || generation != _settingsLoadGeneration) return;

      _applyDarkMode(settings.darkMode);
    } catch (error) {
      if (!mounted || generation != _settingsLoadGeneration) return;

      _applyDarkMode(true);
      _showSettingsError('Could not load account settings: $error');
    }
  }

  void _handleAuthStateError(Object error, StackTrace stackTrace) {
    _settingsLoadGeneration++;
    _applyDarkMode(true);
    _showSettingsError('Could not read account state: $error');
  }

  void _applyDarkMode(bool isDarkMode) {
    _settingsLoadGeneration++;
    if (!mounted) return;

    setState(() {
      _isDarkMode = isDarkMode;
    });
  }

  void _showSettingsError(String message) {
    _scaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      scaffoldMessengerKey: _scaffoldMessengerKey,
      title: appTitle,
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light().copyWith(
        scaffoldBackgroundColor: cinemaLightBackground,
        colorScheme: ColorScheme.fromSeed(
          seedColor: cinemaBrand,
          brightness: Brightness.light,
          primary: cinemaBrand,
          surface: cinemaLightSurface,
          onSurface: cinemaLightFont,
          onSurfaceVariant: cinemaLightFontMuted,
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: cinemaLightSurface,
          iconTheme: IconThemeData(color: cinemaBrand),
          titleTextStyle: cinemaHeaderStyle.copyWith(color: cinemaLightFont),
          elevation: 0,
        ),
      ),
      darkTheme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: cinemaBackground,
        colorScheme: ColorScheme.fromSeed(
          seedColor: cinemaBrand,
          brightness: Brightness.dark,
          primary: cinemaBrand,
          surface: cinemaSurface,
          onSurface: cinemaFontWhite,
          onSurfaceVariant: cinemaFontMuted,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: cinemaSurface,
          iconTheme: IconThemeData(color: cinemaBrand),
          titleTextStyle: cinemaHeaderStyle,
          elevation: 0,
        ),
      ),
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      initialRoute: '/',
      routes: {
        '/': (context) => HomeView(
              repository: widget.movieRepository,
              authRepository: _authRepository,
            ),
        '/basket': (context) => BasketView(
              bookingsRepository: _bookingsRepository,
              authRepository: _authRepository,
            ),
        '/auth': (context) => AuthView(authRepository: _authRepository),
        '/settings': (context) => SettingsView(
              onDarkModeChanged: _applyDarkMode,
              authRepository: _authRepository,
              settingsRepository: _settingsRepository,
            ),
      },
    );
  }
}
