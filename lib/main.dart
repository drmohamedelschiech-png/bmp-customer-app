
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/app_shell.dart';
import 'services/push_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Set when the phone opens the app through the bmp://card link on the back
  // of the membership card.
  final initialLink =
      WidgetsBinding.instance.platformDispatcher.defaultRouteName;

  await Supabase.initialize(
    url: 'https://pcciigoxnwvdwxeruoln.supabase.co',
    publishableKey:
        'sb_publishable_C3CkIlaOzKc0l0bMrCQQow_9RZp63ku',
  );

  // Registered before the app starts so a push that arrives while the app is
  // closed still shows a notification.
  FirebaseMessaging.onBackgroundMessage(bmpBackgroundHandler);

  runApp(BmpCustomerApp(initialLink: initialLink));
}

class BmpCustomerApp extends StatelessWidget {
  const BmpCustomerApp({super.key, this.initialLink = '/'});

  final String initialLink;

  static const navy = Color(0xFF10213D);
  static const gold = Color(0xFFC6A15B);
  static const beige = Color(0xFFF5F0E6);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BMP Pharmacies',
      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: beige,

        colorScheme: ColorScheme.fromSeed(
          seedColor: navy,
          primary: navy,
          secondary: gold,
          surface: Colors.white,
        ),

        appBarTheme: const AppBarTheme(
          backgroundColor: beige,
          foregroundColor: navy,
          elevation: 0,
          centerTitle: false,
        ),

        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(
              color: Color(0xFFEAE3D7),
            ),
          ),
        ),

        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,

          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(
              color: Color(0xFFE7E0D4),
            ),
          ),

          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(
              color: Color(0xFFE7E0D4),
            ),
          ),
        ),
      ),

      home: Directionality(
        textDirection: TextDirection.rtl,
        child: AppShell(
          initialLink: initialLink.contains('card') ? initialLink : null,
        ),
      ),

      // A card link that is not the home route lands here instead of failing.
      onGenerateRoute: (settings) {
        final name = settings.name ?? '/';
        final opensCard = name.contains('card');
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => Directionality(
            textDirection: TextDirection.rtl,
            child: AppShell(initialLink: opensCard ? name : null),
          ),
        );
      },
    );
  }
}
