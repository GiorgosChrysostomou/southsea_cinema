import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:southsea_cinema/models/customer_settings.dart';
import 'package:southsea_cinema/repositories/auth_repository.dart';
import 'package:southsea_cinema/repositories/settings_repository.dart';
import 'package:southsea_cinema/widgets/nav_drawer.dart';
import 'package:southsea_cinema/widgets/primary_button.dart';

class SettingsView extends StatefulWidget {
  final ValueChanged<bool>? onDarkModeChanged;
  final AuthRepository? authRepository;
  final SettingsRepository? settingsRepository;

  const SettingsView({
    super.key,
    this.onDarkModeChanged,
    this.authRepository,
    this.settingsRepository,
  });

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  late final AuthRepository _authRepository;
  late final SettingsRepository _settingsRepository;
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _patronNumberController = TextEditingController();
  StreamSubscription<User?>? _authSubscription;

  User? _user;
  CustomerSettings _savedSettings = const CustomerSettings();
  bool _emailNews = false;
  bool _darkMode = true;
  bool _isLoading = true;
  bool _isEditing = false;
  String? _loadError;
  int _loadGeneration = 0;

  ColorScheme get _colors => Theme.of(context).colorScheme;

  @override
  void initState() {
    super.initState();
    _authRepository = widget.authRepository ?? AuthRepository();
    _settingsRepository = widget.settingsRepository ?? SettingsRepository();
    _authSubscription = _authRepository.authStateChanges.listen(
      _handleAuthStateChanged,
      onError: _handleAuthStateError,
    );
    final User? currentUser = _authRepository.currentUser;
    if (currentUser != null) {
      _handleAuthStateChanged(currentUser);
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _fullNameController.dispose();
    _addressController.dispose();
    _emailController.dispose();
    _patronNumberController.dispose();
    super.dispose();
  }

  void _handleAuthStateChanged(User? user) {
    final int generation = ++_loadGeneration;
    setState(() {
      _user = user;
      _savedSettings = const CustomerSettings();
      _isLoading = user != null;
      _isEditing = false;
      _loadError = null;
      _setFormValues(const CustomerSettings());
    });

    if (user == null) {
      widget.onDarkModeChanged?.call(true);
      return;
    }

    unawaited(_loadSettings(user, generation));
  }

  Future<void> _loadSettings(User user, int generation) async {
    try {
      final CustomerSettings settings =
          await _settingsRepository.loadSettings(user.uid);
      if (!mounted || generation != _loadGeneration) return;

      setState(() {
        _savedSettings = settings;
        _isLoading = false;
        _setFormValues(settings);
      });
      widget.onDarkModeChanged?.call(settings.darkMode);
    } catch (error) {
      if (!mounted || generation != _loadGeneration) return;

      setState(() {
        _isLoading = false;
        _loadError = 'Could not load settings: $error';
      });
      _showMessage(_loadError!);
    }
  }

  void _handleAuthStateError(Object error, StackTrace stackTrace) {
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _loadError = 'Could not read account state: $error';
    });
    _showMessage(_loadError!);
  }

  void _setFormValues(CustomerSettings settings) {
    _fullNameController.text = settings.fullName;
    _addressController.text = settings.address;
    _emailController.text = settings.email;
    _patronNumberController.text = settings.patronNumber;
    _emailNews = settings.emailNews;
    _darkMode = settings.darkMode;
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _startEditing() {
    setState(() {
      _setFormValues(_savedSettings);
      _isEditing = true;
    });
  }

  void _cancelEditing() {
    setState(() {
      _setFormValues(_savedSettings);
      _isEditing = false;
    });
  }

  Future<void> _saveSettings() async {
    final User? user = _user;
    if (user == null) return;

    final CustomerSettings settings = CustomerSettings(
      fullName: _fullNameController.text.trim(),
      address: _addressController.text.trim(),
      email: _emailController.text.trim(),
      patronNumber: _patronNumberController.text.trim(),
      emailNews: _emailNews,
      darkMode: _darkMode,
    );

    try {
      await _settingsRepository.saveSettings(user.uid, settings);
      if (!mounted || _user?.uid != user.uid) return;

      setState(() {
        _savedSettings = settings;
        _isEditing = false;
      });
      widget.onDarkModeChanged?.call(settings.darkMode);
      _showMessage('Settings saved successfully.');
    } catch (error) {
      if (!mounted) return;
      _showMessage('Could not save settings: $error');
    }
  }

  Future<void> _retryLoading() async {
    final User? user = _user;
    if (user == null) return;
    final int generation = ++_loadGeneration;
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    await _loadSettings(user, generation);
  }

  Widget _buildLoginPrompt() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Sign in to view and edit your customer settings.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'LOG IN',
              onPressed: () => Navigator.pushNamed(context, '/auth'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadError() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_loadError!),
          TextButton(
            onPressed: _retryLoading,
            child: const Text('RETRY'),
          ),
        ],
      ),
    );
  }

  Widget _buildProfile() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Customer Profile',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          _buildProfileDetail('Full Name', _savedSettings.fullName),
          _buildProfileDetail('Address', _savedSettings.address),
          _buildProfileDetail('Email Address', _savedSettings.email),
          _buildProfileDetail('Patron Number', _savedSettings.patronNumber),
          _buildProfileDetail(
            'Receive news by email',
            _savedSettings.emailNews ? 'Yes' : 'No',
          ),
          _buildProfileDetail(
            'Dark mode',
            _savedSettings.darkMode ? 'On' : 'Off',
          ),
          const SizedBox(height: 20),
          PrimaryButton(label: 'Edit', onPressed: _startEditing),
        ],
      ),
    );
  }

  Widget _buildProfileDetail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        '$label: $value',
        style: TextStyle(color: _colors.onSurface, fontSize: 16),
      ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    TextInputType? keyboardType,
    int? maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: _colors.surface,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  Widget _buildEditor() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Customer Profile',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          _buildTextField('Full Name', _fullNameController),
          _buildTextField(
            'Address',
            _addressController,
            keyboardType: TextInputType.streetAddress,
            maxLines: 2,
          ),
          _buildTextField(
            'Email Address',
            _emailController,
            keyboardType: TextInputType.emailAddress,
          ),
          _buildTextField('Patron Number', _patronNumberController),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Receive news by email'),
            value: _emailNews,
            onChanged: (bool value) => setState(() => _emailNews = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Dark mode'),
            value: _darkMode,
            onChanged: (bool value) => setState(() => _darkMode = value),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              TextButton(
                onPressed: _cancelEditing,
                child: const Text('CANCEL'),
              ),
              PrimaryButton(
                label: 'SAVE SETTINGS',
                onPressed: _saveSettings,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_user == null) {
      return _buildLoginPrompt();
    }
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadError != null) {
      return _buildLoadError();
    }
    return _isEditing ? _buildEditor() : _buildProfile();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Settings')),
      drawer: NavDrawer(authRepository: _authRepository),
      body: _buildBody(),
    );
  }
}
