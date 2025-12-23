import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/auth_service.dart';
import 'services/avatar_service.dart';
import 'services/theme_service.dart';
import 'screens/DashboardScreen.dart';
import 'screens/CNNScannerPage.dart';
import 'screens/CNNKerasPage.dart';
import 'screens/StockPredictionScreen.dart';

class MyMenu2 extends StatefulWidget {
  const MyMenu2({super.key});

  @override
  State<MyMenu2> createState() => _MyMenu2State();
}

class _MyMenu2State extends State<MyMenu2> {
  final _avatarService = AvatarService();
  String? _avatarPath;

  @override
  void initState() {
    super.initState();
    _loadAvatar();
  }

  Future<void> _loadAvatar() async {
    final path = await _avatarService.getAvatarPath();
    if (mounted) {
      setState(() {
        _avatarPath = path;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthProvider.of(context);
    final userEmail = auth.currentUserEmail ?? 'Utilisateur';
    final displayName = userEmail.split('@').first; // Prendre la partie avant @

    return Drawer(
      child: Column(
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Theme.of(context).colorScheme.primary,
                  Theme.of(context).colorScheme.secondary,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: InkWell(
              onTap: () async {
                Navigator.pop(context);
                await Navigator.pushNamed(context, '/profile');
                // Recharger l'avatar après retour du profil
                _loadAvatar();
              },
              child: Row(
        children: [
                  ClipOval(
                    child: _avatarPath != null && File(_avatarPath!).existsSync()
                        ? Image.file(
                            File(_avatarPath!),
                            key: ValueKey(_avatarPath),
                            width: 70,
                            height: 70,
                            fit: BoxFit.cover,
                            cacheWidth: 140,
                            cacheHeight: 140,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                width: 70,
                                height: 70,
                                color: Colors.white.withOpacity(0.2),
                                child: const Icon(
                                  Icons.person,
                                  size: 40,
                                  color: Colors.white,
                                ),
                              );
                            },
                          )
                        : Image.asset(
                            'assets/images/Avatar1.jpg',
                            width: 70,
                            height: 70,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                width: 70,
                                height: 70,
                                color: Colors.white.withOpacity(0.2),
                                child: const Icon(
                                  Icons.person,
                                  size: 40,
                                  color: Colors.white,
                                ),
                              );
                            },
                          ),
                  ),
                  const SizedBox(width: 16.0),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
            children: [ 
                        Text(
                          displayName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
            ),
                        const SizedBox(height: 4),
                        Text(
                          userEmail,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: 14,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.dashboard),
            title: const Text('Dashboard'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacementNamed(context, '/dashboard');
            },
          ),
          const Divider(),
          ExpansionTile(
            childrenPadding: const EdgeInsets.symmetric(horizontal: 20.0),
            leading: const Icon(Icons.psychology),
            trailing: const Icon(Icons.arrow_downward),
            title: const Text('Intelligence Artificielle'),
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Classification CNN'),
                subtitle: const Text('CNN-model.keras'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, '/cnn-keras');
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Classification ANN'),
                subtitle: const Text('ann.tflite'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, '/cnn-scanner');
                },
              ),
              ListTile(
                leading: const Icon(Icons.trending_up),
                title: const Text('Prédiction de Stocks'),
                subtitle: const Text('LSTM Model'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, '/stock-prediction');
                },
              ),
            ],
          ),
          const Divider(),
          Consumer<ThemeService>(
            builder: (context, themeService, _) {
              return SwitchListTile(
                secondary: Icon(
                  themeService.themeMode == ThemeMode.dark
                      ? Icons.dark_mode
                      : Icons.light_mode,
                ),
                title: const Text('Mode sombre'),
                value: themeService.themeMode == ThemeMode.dark,
                onChanged: (value) {
                  themeService.setThemeMode(
                    value ? ThemeMode.dark : ThemeMode.light,
                  );
                },
              );
            },
          ),
          const Divider(),
          const Spacer(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Se déconnecter'),
            onTap: () async {
              final auth = AuthProvider.of(context);
              await auth.signOut();
              if (context.mounted) {
                Navigator.of(context).pushNamedAndRemoveUntil(
                  '/signin',
                  (_) => false,
                );
              }
            },
          ),
        ],
      ),
    );
  }
}