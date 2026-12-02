import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:southsea_cinema/models/theme_preference.dart';
import 'package:southsea_cinema/widgets/nav_drawer.dart';
import 'package:southsea_cinema/widgets/primary_button.dart';

class SettingsView extends StatefulWidget {
  final ValueChanged<ThemeMode>? onThemeModeChanged;

  const SettingsView({
    super.key,
    this.onThemeModeChanged,
  });

  @override
  State<SettingsView> createState() {
    return _SettingsViewState();
  }
}

class _SettingsViewState extends State<SettingsView> {
  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  late TextEditingController _addressController;
  late TextEditingController _emailController;
  late TextEditingController _patronNumberController;
  bool _emailPreferences = false;
  bool _isDarkMode = true;
  bool _hasSelectedTheme = false;
  bool _isProcessingSettings = false;

  String _confirmationMessage = '';

  Future<bool> _loadPreferences({bool forceThemeReload = false}) async {
    String? savedAddress;
    String? savedEmail;
    String? savedPatronNumber;
    bool? savedEmailNews;
    String? savedTheme;

    try {
      savedAddress = await _prefs.getString('customerAddress');
      savedEmail = await _prefs.getString('customerEmail');
      savedPatronNumber = await _prefs.getString('patronNumber');
      savedEmailNews = await _prefs.getBool('emailNews');
      savedTheme = await _prefs.getString(ThemePreference.key);
    } catch (error) {
      debugPrint('Unable to load saved settings: $error');
      return false;
    }

    if (!mounted) return false;

    setState(() {
      _addressController.text = savedAddress ?? '';
      _emailController.text = savedEmail ?? '';
      _patronNumberController.text = savedPatronNumber ?? '';
      _emailPreferences = savedEmailNews ?? false;

      if (forceThemeReload || !_hasSelectedTheme) {
        _isDarkMode =
            ThemePreference.fromStorageValue(savedTheme) == ThemeMode.dark;
        _hasSelectedTheme = false;
      }
    });
    return true;
  }

  Future<void> _saveSettings() async {
    if (_isProcessingSettings) return;
    _isProcessingSettings = true;
    try {
      final String address = _addressController.text.trim();
      final String email = _emailController.text.trim();
      final String patronNumber = _patronNumberController.text.trim();
      final ThemeMode selectedTheme =
          _isDarkMode ? ThemeMode.dark : ThemeMode.light;

      try {
        await _prefs.setString('customerAddress', address);
        await _prefs.setString('customerEmail', email);
        await _prefs.setString('patronNumber', patronNumber);
        await _prefs.setBool('emailNews', _emailPreferences);
        await _prefs.setString(
          ThemePreference.key,
          ThemePreference.toStorageValue(selectedTheme),
        );
      } catch (error) {
        if (!mounted) return;

        setState(() {
          _confirmationMessage = '';
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to save settings. Please try again.'),
          ),
        );
        return;
      }

      if (!mounted) return;

      widget.onThemeModeChanged?.call(selectedTheme);

      setState(() {
        _confirmationMessage = 'Settings saved successfully!';
      });
    } finally {
      _isProcessingSettings = false;
    }
  }

  Future<void> _cancelSettings() async {
    if (_isProcessingSettings) return;
    _isProcessingSettings = true;
    try {
      final bool preferencesLoaded =
          await _loadPreferences(forceThemeReload: true);

      if (!mounted) return;

      if (!preferencesLoaded) {
        setState(() {
          _confirmationMessage = '';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to load saved settings. Please try again.'),
          ),
        );
        return;
      }

      setState(() {
        _confirmationMessage = 'Changes canceled.';
      });
    } finally {
      _isProcessingSettings = false;
    }
  }

  @override
  void initState() {
    super.initState();
    _addressController = TextEditingController();
    _emailController = TextEditingController();
    _patronNumberController = TextEditingController();

    _loadPreferences();
  }

  @override
  void dispose() {
    _addressController.dispose();
    _emailController.dispose();
    _patronNumberController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
          title: const Text('Settings'),
        ),
        drawer: const NavDrawer(),
        body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text(
                'Customer Profile',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _addressController,
                decoration: const InputDecoration(
                  labelText: 'Address',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              TextField(
                keyboardType: TextInputType.emailAddress,
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: 'Email Address',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _patronNumberController,
                decoration: const InputDecoration(
                  labelText: 'Patron Number',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Switch(
                    value: _emailPreferences,
                    onChanged: (bool value) {
                      setState(() {
                        _emailPreferences = value;
                      });
                    },
                  ),
                  const Text('Receive news by email'),
                ],
              ),
              Row(
                children: [
                  Switch(
                    key: const Key('dark_mode_switch'),
                    value: _isDarkMode,
                    onChanged: (bool value) {
                      if (_isProcessingSettings) return;

                      setState(() {
                        _hasSelectedTheme = true;
                        _isDarkMode = value;
                      });
                    },
                  ),
                  const Text('Dark mode'),
                ],
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: 'SAVE SETTINGS',
                onPressed: _saveSettings,
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: 'CANCEL',
                onPressed: _cancelSettings,
              ),
              const SizedBox(height: 16),
              Text(
                _confirmationMessage,
                style: const TextStyle(
                  color: Colors.green,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ])));
  }
}
