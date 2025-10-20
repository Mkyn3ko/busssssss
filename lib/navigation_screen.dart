// navigation_screen.dart (actualizado para labels dinámicas en BottomNavigationBar)
import 'package:flutter/material.dart';
import 'inicio_page.dart';
import 'mapa_page.dart';
import 'buses_page.dart';
import 'conductor_bus_page.dart'; // Si tienes esta página para conductores

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  HomeScreenState createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  String? _userRole;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    // _getUserRole() se maneja ahora en el StreamBuilder para mejor reactividad
  }

  Future<String?> _fetchUserRole(User user) async {
    DocumentSnapshot doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
    if (doc.exists) {
      return doc['role'] as String?;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final User? user = snapshot.data;

        if (user == null) {
          // Usuario no logueado: Muestra la pantalla de inicio directamente sin navbar
          return const InicioPage();
        } else {
          // Usuario logueado: Carga el rol asincrónicamente
          return FutureBuilder<String?>(
            future: _fetchUserRole(user),
            builder: (context, roleSnapshot) {
              if (roleSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              _userRole = roleSnapshot.data ?? 'alumno'; // Default a 'alumno' si no hay rol

              final List<Widget> _pages = [
                const InicioPage(),
                const MapaPage(),
                _userRole == 'conductor' ? const ConductorBusPage() : const BusesPage(),
              ];

              // Labels dinámicas para el BottomNavigationBar basado en el rol
              final String busesLabel = _userRole == 'conductor' ? 'Paradas' : 'Buses';

              return Scaffold(
                appBar: AppBar(
                  title: const Text('Buses UAI'),
                  backgroundColor: Colors.blue[700],
                  elevation: 4,
                  centerTitle: true,
                ),
                body: _pages[_currentIndex],
                bottomNavigationBar: BottomNavigationBar(
                  type: BottomNavigationBarType.fixed,
                  currentIndex: _currentIndex,
                  onTap: (index) {
                    setState(() {
                      _currentIndex = index;
                    });
                  },
                  backgroundColor: Colors.white,
                  selectedItemColor: Colors.blue[700],
                  unselectedItemColor: Colors.grey,
                  selectedFontSize: 14,
                  unselectedFontSize: 12,
                  iconSize: 28,
                  elevation: 8,
                  items: [
                    const BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Inicio'),
                    const BottomNavigationBarItem(icon: Icon(Icons.map), label: 'Mapa'),
                    BottomNavigationBarItem(icon: const Icon(Icons.directions_bus), label: busesLabel),
                  ],
                ),
              );
            },
          );
        }
      },
    );
  }
}