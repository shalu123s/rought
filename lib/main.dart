// lib/main.dart

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/theme.dart';
import 'core/constants.dart';
import 'screens/dashboard_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ==================== 1. Initialize Firebase (Firestore) ====================
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyDYSZS1UD2ILK0LK1LHL2ilBDMx4qNsXhg",
      authDomain: "roughtopt.firebaseapp.com",
      projectId: "roughtopt",
      storageBucket: "roughtopt.firebasestorage.app",
      messagingSenderId: "259929227844",
      appId: "1:259929227844:web:cb09a8a7f2b1aec783b211",
    ),
  );

  // ==================== 2. Initialize Supabase (FREE Storage) ====================
  await Supabase.initialize(
    url: Constants.supabaseUrl,        // ← Your Supabase project URL
    anonKey: Constants.supabaseAnonKey, // ← Your anon public key
  );

  runApp(const OrdersRoughtApp());
}

class OrdersRoughtApp extends StatelessWidget {
  const OrdersRoughtApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Al Mashani Delivery • Salalah',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,

      // Optional: Arabic RTL support (uncomment when ready)
      // locale: const Locale('ar', 'OM'),
      // supportedLocales: const [Locale('ar', 'OM'), Locale('en', 'US')],
      // localizationsDelegates: const [
      //   GlobalMaterialLocalizations.delegate,
      //   GlobalWidgetsLocalizations.delegate,
      //   GlobalCupertinoLocalizations.delegate,
      // ],
      // localeResolutionCallback: (locale, supportedLocales) {
      //   return supportedLocales.first;
      // },

      home: const DashboardScreen(),
    );
  }
}