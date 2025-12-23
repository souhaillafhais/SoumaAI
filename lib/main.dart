import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'services/theme_service.dart';
import 'screens/SignInScreen.dart';
import 'screens/SignUpScreen.dart';
import 'screens/ForgotPasswordScreen.dart';
import 'screens/ProfileScreen.dart';
import 'screens/CNNScannerPage.dart';
import 'screens/CNNKerasPage.dart';
import 'screens/DashboardScreen.dart';
import 'screens/StockPredictionScreen.dart';
import 'mymenu2.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Pour voir clairement les erreurs au démarrage
  ErrorWidget.builder = (FlutterErrorDetails details) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              details.toString(),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ),
      ),
    );
  };

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeService()),
      ],
      child: AuthProvider(
      authService: AuthService(),
      child: const MyApp(),
      ),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeService>(
      builder: (context, themeService, _) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
          title: 'Souma AI',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.deepPurple,
        brightness: Brightness.light,
            appBarTheme: const AppBarTheme(
              centerTitle: true,
              elevation: 0,
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorSchemeSeed: Colors.deepPurple,
            brightness: Brightness.dark,
            appBarTheme: const AppBarTheme(
              centerTitle: true,
              elevation: 0,
            ),
      ),
          themeMode: themeService.themeMode,
      initialRoute: '/signin',
      routes: {
        '/signin': (_) => const SignInScreen(),
        '/signup': (_) => const SignUpScreen(),
            '/forgot-password': (_) => const ForgotPasswordScreen(),
            '/profile': (_) => const ProfileScreen(),
            '/cnn-scanner': (_) => const CNNScannerPage(),
            '/cnn-keras': (_) => const CNNKerasPage(),
            '/stock-prediction': (_) => const StockPredictionScreen(),
            '/dashboard': (_) => const DashboardScreen(),
            '/home': (_) => const DashboardScreen(),
          },
        );
      },
    );
  }
}

class HomeScreenPlaceholder extends StatelessWidget {
  const HomeScreenPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return const DashboardScreen();
  }
}
