import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'navigation_screen.dart'; // Importa tu pantalla principal

// Importa components con rutas planas
import '../constants.dart';
import '../demo_data.dart';
import '../components/big_card_image_slide.dart';
import '../components/section_title.dart';
import '../components/medium_card_list.dart';
import '../components/promotion_banner.dart';

class InicioPage extends StatefulWidget {
  const InicioPage({super.key});

  @override
  _InicioPageState createState() => _InicioPageState();
}

class _InicioPageState extends State<InicioPage> {
  String? _userRole;
  User? _user;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    _user = FirebaseAuth.instance.currentUser;
    if (_user != null) {
      DocumentSnapshot doc = await FirebaseFirestore.instance.collection('users').doc(_user!.uid).get();
      if (doc.exists) {
        setState(() {
          _userRole = doc['role'];
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text(
              "Bienvenido a Buses UAI".toUpperCase(),
              style: Theme.of(context).textTheme.bodySmall!.copyWith(color: primaryColor),
            ),
            if (_user != null) Text(_user!.email ?? 'Usuario', style: const TextStyle(color: Colors.black)),
          ],
        ),
        actions: [
          if (_user != null)
            TextButton(
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
                Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const HomeScreen()));
              },
              child: const Text("Logout"),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: defaultPadding),
              if (_user == null) ...[
                // Para no logueados: Stack con imagen de fondo + contenido superpuesto
                SizedBox(
                  height: 300, // Ajusta la altura según tu imagen
                  child: Stack(
                    fit: StackFit.expand, // Hace que la imagen cubra el área
                    children: [
                      // Imagen de fondo (gradiente)
                      Image.asset(
                        'assets/images/background.jpg', // Reemplaza con tu path (ej: background.jpg)
                        fit: BoxFit.cover, // Cubre todo el espacio
                      ),
                      // Contenido superpuesto (texto + botones, centrado)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: defaultPadding),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                '¡Elige tu rol para comenzar!',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white, // Blanco para contrastar con gradiente
                                  shadows: [Shadow(blurRadius: 4, color: Colors.black54)], // Sombra para legibilidad
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 20),
                              ElevatedButton(
                                onPressed: () => _navigateToAuth(context, 'alumno'),
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                                child: const Text('Soy Alumno'),
                              ),
                              const SizedBox(height: 10),
                              ElevatedButton(
                                onPressed: () => _navigateToAuth(context, 'conductor'),
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                                child: const Text('Soy Conductor'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Resto del contenido bonito debajo del fondo (slider, etc.)
                const SizedBox(height: defaultPadding * 2),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: defaultPadding),
                  child: SectionTitle(
                    title: "Rutas Destacadas",
                    press: () {},
                  ),
                ),
                const SizedBox(height: defaultPadding),
                const MediumCardList(),
                const SizedBox(height: 20),
                const PromotionBanner(),
                const SizedBox(height: 20),
              ] else ...[
                // Para logueados: Mantiene el contenido original
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: defaultPadding),
                  child: BigCardImageSlide(images: demoBigImages),
                ),
                const SizedBox(height: defaultPadding * 2),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: defaultPadding),
                  child: SectionTitle(
                    title: "Rutas Destacadas",
                    press: () {},
                  ),
                ),
                const SizedBox(height: defaultPadding),
                const MediumCardList(),
                const SizedBox(height: 20),
                const PromotionBanner(),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: defaultPadding),
                  child: SectionTitle(
                    title: "Mejores Picks para $_userRole",
                    press: () {},
                  ),
                ),
                const SizedBox(height: 16),
                const MediumCardList(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _navigateToAuth(BuildContext context, String role) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => AuthScreen(role: role)),
    );
  }
}

// AuthScreen sin cambios (mantén como antes)
class AuthScreen extends StatefulWidget {
  final String role;
  const AuthScreen({super.key, required this.role});

  @override
  _AuthScreenState createState() => _AuthScreenState();
}


class _AuthScreenState extends State<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLogin = true;

  Future<void> _authUser() async {
    try {
      UserCredential userCredential;
      if (_isLogin) {
        userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _emailController.text,
          password: _passwordController.text,
        );
      } else {
        userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailController.text,
          password: _passwordController.text,
        );
        await FirebaseFirestore.instance.collection('users').doc(userCredential.user!.uid).set({
          'role': widget.role,
          'email': _emailController.text,
        });
      }
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const HomeScreen()));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${_isLogin ? 'Login' : 'Registro'} como ${widget.role}')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(controller: _emailController, decoration: const InputDecoration(labelText: 'Email')),
            TextField(controller: _passwordController, obscureText: true, decoration: const InputDecoration(labelText: 'Contraseña')),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: _authUser, child: Text(_isLogin ? 'Iniciar Sesión' : 'Registrarse')),
            TextButton(
              onPressed: () => setState(() => _isLogin = !_isLogin),
              child: Text(_isLogin ? '¿No tienes cuenta? Regístrate' : '¿Ya tienes cuenta? Inicia sesión'),
            ),
          ],
        ),
      ),
    );
  }
}