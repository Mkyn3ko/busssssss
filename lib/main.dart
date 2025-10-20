import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'navigation_screen.dart'; // Importa el archivo con HomeScreen

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(); // Inicializa Firebase para Realtime Database
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Buses UAI',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const HomeScreen(), // Lanza la pantalla con navbar
    );
  }
}