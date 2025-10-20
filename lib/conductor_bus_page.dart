// Actualización en conductor_bus_page.dart: Usa Stream<Position> para actualizaciones en tiempo real en lugar de Timer
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'dart:convert';

class ConductorBusPage extends StatefulWidget {
  const ConductorBusPage({super.key});

  @override
  _ConductorBusPageState createState() => _ConductorBusPageState();
}

class _ConductorBusPageState extends State<ConductorBusPage> {
  GoogleMapController? _mapController;
  LatLng _currentPosition = const LatLng(-33.4489, -70.6693);
  Set<Marker> _markers = {};
  final List<LatLng> _paradas = []; // Paradas cargadas (opcional para conductores)

  StreamSubscription<Position>? _positionStream; // Stream para ubicación en tiempo real

  @override
  void initState() {
    super.initState();
    _loadMarkers(); // Carga paradas si existen
    _startLocationUpdates(); // Inicia el stream de ubicación
  }

  Future<void> _loadMarkers() async {
    final prefs = await SharedPreferences.getInstance();
    final String? markersJson = prefs.getString('markers');
    if (markersJson != null) {
      final List<dynamic> markersList = jsonDecode(markersJson);
      if (!mounted) return;
      setState(() {
        _markers = markersList.map((m) {
          final LatLng pos = LatLng(m['lat'], m['lng']);
          final bool isParada = m['type'] == 'parada';
          if (isParada) _paradas.add(pos);
          return Marker(
            markerId: MarkerId(pos.toString()),
            position: pos,
            icon: isParada ? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue) : BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
            infoWindow: InfoWindow(title: isParada ? 'Parada' : 'Bus'),
          );
        }).toSet();
      });
    }
  }

  Future<void> _startLocationUpdates() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Activa el GPS')));
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Permite acceso a ubicación')));
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Permiso denegado permanentemente')));
      return;
    }

    // Configura el stream para actualizaciones en tiempo real
    const LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10, // Actualiza solo si se mueve 10 metros
    );

    _positionStream = Geolocator.getPositionStream(locationSettings: locationSettings).listen(
      (Position position) {
        if (!mounted) return;
        setState(() {
          _currentPosition = LatLng(position.latitude, position.longitude);
          _markers.removeWhere((m) => m.markerId.value == 'my_bus');
          _markers.add(Marker(
            markerId: const MarkerId('my_bus'),
            position: _currentPosition,
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
            infoWindow: const InfoWindow(title: 'Mi Bus'),
          ));
        });

        // Actualiza en Firebase en tiempo real
        _updateBusPositionInFirebase(position);

        if (_mapController != null) {
          _mapController!.animateCamera(CameraUpdate.newLatLngZoom(_currentPosition, 15.0));
        }
      },
      onError: (error) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error en ubicación: $error')));
      },
    );
  }

  Future<void> _updateBusPositionInFirebase(Position position) async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseDatabase.instance.ref('buses/${user.uid}').set({
        'lat': position.latitude,
        'lng': position.longitude,
        'timestamp': ServerValue.timestamp, // Agrega timestamp para mejor tracking
      });
    }
  }

  @override
  void dispose() {
    _positionStream?.cancel(); // Cancela el stream al disposing
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi Posición como Conductor'),
        backgroundColor: Colors.green,
      ),
      body: GoogleMap(
        initialCameraPosition: CameraPosition(target: _currentPosition, zoom: 15.0),
        onMapCreated: (GoogleMapController controller) {
          _mapController = controller;
          // No necesitas llamar _getUserLocation() aquí, ya que el stream lo maneja
        },
        markers: _markers,
        myLocationEnabled: true,
        myLocationButtonEnabled: true,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _startLocationUpdates, // Reinicia el stream si es necesario
        tooltip: 'Actualizar mi posición',
        child: const Icon(Icons.refresh),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat, // A la izquierda
    );
  }
}