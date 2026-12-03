import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:southsea_cinema/constants.dart';
import 'package:southsea_cinema/firebase_options.dart';
import 'package:southsea_cinema/views/home_view.dart';
import 'package:southsea_cinema/views/basket_view.dart';
import 'package:southsea_cinema/views/auth_view.dart';
import 'package:southsea_cinema/views/settings_view.dart';
import 'package:southsea_cinema/repositories/auth_repository.dart';
import 'package:southsea_cinema/repositories/movie_repository.dart';

const String darkModePreferenceKey = 'dark_mode_enabled';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const SouthseaCinemaApp());
}

class SouthseaCinemaApp extends StatefulWidget {
  final AuthRepository? authRepository;
  final MovieRepository? movieRepository;

  const SouthseaCinemaApp({
    super.key,
    this.authRepository,
    this.movieRepository,
  });

  @override
  State<SouthseaCinemaApp> createState() => _SouthseaCinemaAppState();
}

class _SouthseaCinemaAppState extends State<SouthseaCinemaApp> {
  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();
  bool _isDarkMode = true;
  bool _userChangedTheme = false;

  @override
  void initState() {
    super.initState();
    _loadDarkMode();
  }

  Future<void> _loadDarkMode() async {
    final bool? savedDarkMode = await _prefs.getBool(darkModePreferenceKey);

    if (!mounted || _userChangedTheme) return;

    setState(() {
      _isDarkMode = savedDarkMode ?? true;
    });
  }

  Future<void> _setDarkMode(bool isDarkMode) async {
    _userChangedTheme = true;
    await _prefs.setBool(darkModePreferenceKey, isDarkMode);

    if (!mounted) return;

    setState(() {
      _isDarkMode = isDarkMode;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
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
              authRepository: widget.authRepository,
            ),
        '/basket': (context) =>
            BasketView(authRepository: widget.authRepository),
        '/auth': (context) => AuthView(authRepository: widget.authRepository),
        '/settings': (context) => SettingsView(
              isDarkMode: _isDarkMode,
              onDarkModeChanged: _setDarkMode,
              authRepository: widget.authRepository,
            ),
      },
    );
  }
}
