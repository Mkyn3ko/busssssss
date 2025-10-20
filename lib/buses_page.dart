import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'dart:convert';
import 'package:firebase_database/firebase_database.dart';

const String apiKey = 'AIzaSyDxRPPjoABm3sKTB4CkDjqIspbo7bqieX8'; // Reemplaza con tu clave

class BusesPage extends StatefulWidget {
  const BusesPage({super.key});

  @override
  BusesPageState createState() => BusesPageState();
}

class BusesPageState extends State<BusesPage> {
  GoogleMapController? _mapController;
  LatLng _currentPosition = const LatLng(-33.4489, -70.6693);
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  final List<LatLng> _paradas = [];
  final List<LatLng> _routePoints = [];
  bool _definingRoute = false;
  Set<Polyline> _routePolylines = {};

  Map<String, dynamic> _busPositions = {}; // Ahora almacena mapas con lat, lng, timestamp
  double _estimatedTime = 0; // ETA del bus más cercano

  late PolylinePoints polylinePoints;

  @override
  void initState() {
    super.initState();
    polylinePoints = PolylinePoints(); // Corregido: Sin apiKey aquí
    _loadMarkers();
    _getUserLocation();
    _listenToAllBuses(); // Escucha múltiples buses en tiempo real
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

  Future<void> _saveMarkers() async {
    final prefs = await SharedPreferences.getInstance();
    final List<Map<String, dynamic>> markersList = _markers.map((marker) {
      return {
        'lat': marker.position.latitude,
        'lng': marker.position.longitude,
        'type': marker.icon == BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue) ? 'parada' : 'bus',
      };
    }).toList();
    prefs.setString('markers', jsonEncode(markersList));
  }

  void _addMarker(LatLng position) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Agregar marker'),
        content: const Text('¿Es una parada o un bus?'),
        actions: [
          TextButton(
            onPressed: () {
              _addSpecificMarker(position, isParada: true);
              Navigator.pop(context);
            },
            child: const Text('Parada'),
          ),
          TextButton(
            onPressed: () {
              _addSpecificMarker(position, isParada: false);
              Navigator.pop(context);
            },
            child: const Text('Bus'),
          ),
        ],
      ),
    );
  }

  void _addSpecificMarker(LatLng position, {required bool isParada}) {
    setState(() {
      _markers.add(Marker(
        markerId: MarkerId(position.toString()),
        position: position,
        icon: isParada ? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue) : BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        infoWindow: InfoWindow(title: isParada ? 'Parada' : 'Bus'),
      ));
      if (isParada) _paradas.add(position);
    });
    _saveMarkers();
    _updateRoute();
  }

  // Función para toggle modo definir ruta
  void _toggleDefineRoute() {
    setState(() {
      _definingRoute = !_definingRoute;
      if (!_definingRoute) {
        _drawRoutePolylines(); // Dibuja la ruta al salir del modo
      } else {
        _routePoints.clear(); // Limpia para nueva ruta
      }
    });
  }

  // Al tocar en modo ruta, agrega parada a la ruta
  void _addToRoute(LatLng position) {
    if (_definingRoute && _paradas.contains(position)) {
      setState(() {
        _routePoints.add(position);
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Parada agregada a la ruta')));
    } else if (_definingRoute) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Solo paradas existentes')));
    } else {
      _addMarker(position); // Modo normal
    }
  }

  // Dibuja polylines entre puntos de la ruta
  Future<void> _drawRoutePolylines() async {
    if (_routePoints.length < 2) return;

    Set<Polyline> tempPolylines = {};
    for (int i = 0; i < _routePoints.length - 1; i++) {
      PolylineRequest request = PolylineRequest(
        origin: PointLatLng(_routePoints[i].latitude, _routePoints[i].longitude),
        destination: PointLatLng(_routePoints[i + 1].latitude, _routePoints[i + 1].longitude),
        mode: TravelMode.driving,
      );
      final PolylineResult result = await polylinePoints.getRouteBetweenCoordinates(
        googleApiKey: apiKey, // Corregido: Pasa apiKey aquí
        request: request,
      );

      if (result.points.isNotEmpty) {
        tempPolylines.add(Polyline(
          polylineId: PolylineId('route_$i'),
          color: Colors.green,
          width: 5,
          points: result.points.map((p) => LatLng(p.latitude, p.longitude)).toList(),
        ));
      }
    }

    if (!mounted) return;
    setState(() {
      _routePolylines = tempPolylines;
    });
  }

  Future<void> _getUserLocation() async {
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

    Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
    if (!mounted) return;
    setState(() {
      _currentPosition = LatLng(position.latitude, position.longitude);
    });

    if (_mapController != null) {
      _mapController!.animateCamera(CameraUpdate.newLatLngZoom(_currentPosition, 15.0));
    }
    _updateRoute();
  }

  Future<void> _updateRoute() async {
    if (_paradas.isEmpty) return;

    LatLng closestParada = _paradas.reduce((a, b) {
      double distA = Geolocator.distanceBetween(_currentPosition.latitude, _currentPosition.longitude, a.latitude, a.longitude);
      double distB = Geolocator.distanceBetween(_currentPosition.latitude, _currentPosition.longitude, b.latitude, b.longitude);
      return distA < distB ? a : b;
    });

    PolylineRequest request = PolylineRequest(
      origin: PointLatLng(_currentPosition.latitude, _currentPosition.longitude),
      destination: PointLatLng(closestParada.latitude, closestParada.longitude),
      mode: TravelMode.driving,
    );
    final PolylineResult result = await polylinePoints.getRouteBetweenCoordinates(
      googleApiKey: apiKey, // Corregido: Pasa apiKey aquí
      request: request,
    );

    if (result.points.isNotEmpty) {
      if (!mounted) return;
      setState(() {
        _polylines = {
          Polyline(
            polylineId: const PolylineId('route'),
            color: Colors.blue,
            width: 5,
            points: result.points.map((p) => LatLng(p.latitude, p.longitude)).toList(),
          ),
        };
      });
    }
  }

  void _listenToAllBuses() {
    FirebaseDatabase.instance.ref('buses').onValue.listen((DatabaseEvent event) {
      final data = event.snapshot.value as Map<dynamic, dynamic>?;
      if (data != null) {
        Map<String, dynamic> newPositions = {};
        data.forEach((key, value) {
          double lat = value['lat'] ?? -33.4489;
          double lng = value['lng'] ?? -70.6693;
          int timestamp = value['timestamp'] ?? 0;
          newPositions[key] = {'lat': lat, 'lng': lng, 'timestamp': timestamp};
        });
        if (!mounted) return;
        setState(() {
          _busPositions = newPositions;
          _markers.removeWhere((m) => m.markerId.value.startsWith('bus_'));
          _busPositions.forEach((id, pos) {
            _markers.add(Marker(
              markerId: MarkerId('bus_$id'),
              position: LatLng(pos['lat'], pos['lng']),
              icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
              infoWindow: InfoWindow(title: 'Bus $id - Última actualización: ${DateTime.fromMillisecondsSinceEpoch(pos['timestamp'])}'),
            ));
          });
        });
        _calculateEstimatedTime(); // Actualiza ETA en cada cambio
      }
    });
  }

  Future<void> _calculateEstimatedTime() async {
    if (_paradas.isEmpty || _busPositions.isEmpty) return;

    // Encuentra parada más cercana al usuario
    LatLng closestParada = _paradas.reduce((a, b) {
      double distA = Geolocator.distanceBetween(_currentPosition.latitude, _currentPosition.longitude, a.latitude, a.longitude);
      double distB = Geolocator.distanceBetween(_currentPosition.latitude, _currentPosition.longitude, b.latitude, b.longitude);
      return distA < distB ? a : b;
    });

    // Encuentra bus más cercano a esa parada
    String closestBusId = '';
    double minDist = double.infinity;
    LatLng closestBusPos = _currentPosition;
    _busPositions.forEach((id, pos) {
      double dist = Geolocator.distanceBetween(pos['lat'], pos['lng'], closestParada.latitude, closestParada.longitude);
      if (dist < minDist) {
        minDist = dist;
        closestBusId = id;
        closestBusPos = LatLng(pos['lat'], pos['lng']);
      }
    });

    if (closestBusId.isEmpty) return;

    // Calcula ETA usando PolylinePoints (Directions API) para duración real
    PolylineRequest request = PolylineRequest(
      origin: PointLatLng(closestBusPos.latitude, closestBusPos.longitude),
      destination: PointLatLng(closestParada.latitude, closestParada.longitude),
      mode: TravelMode.driving,
    );
    final PolylineResult result = await polylinePoints.getRouteBetweenCoordinates(
      googleApiKey: apiKey, // Corregido: Pasa apiKey aquí
      request: request,
    );

    if (result.status == 'OK' && result.totalDurationValue != null) {
      setState(() {
        _estimatedTime = result.totalDurationValue! / 60; // Segundos a minutos
      });
    } else {
      // Manejo de error (opcional: muestra mensaje)
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error calculando ETA: ${result.errorMessage ?? 'Desconocido'}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue[700], // Color bonito (azul oscuro)
        elevation: 4, // Sombra para profundidad
        title: Row(
          children: [
            const Icon(Icons.access_time, color: Colors.white, size: 24), // Icono de reloj para ETA (más bonito)
            const SizedBox(width: 8), // Espacio
            Expanded(
              child: Text(
                'Buses y Paradas - ETA: ${_estimatedTime.toStringAsFixed(1)} min',
                style: const TextStyle(
                  fontWeight: FontWeight.bold, // Negrita para mejor legibilidad
                  fontSize: 18, // Tamaño ajustado
                ),
              ),
            ),
          ],
        ),
      ),
      body: GoogleMap(
        initialCameraPosition: CameraPosition(target: _currentPosition, zoom: 15.0),
        onMapCreated: (GoogleMapController controller) {
          _mapController = controller;
          _getUserLocation();
        },
        markers: _markers,
        polylines: {..._polylines, ..._routePolylines}, // Combina polylines
        onTap: _addToRoute, // Cambia según modo
        myLocationEnabled: true,
        myLocationButtonEnabled: true,
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            onPressed: _toggleDefineRoute,
            tooltip: 'Definir ruta entre paradas',
            backgroundColor: _definingRoute ? Colors.green : Colors.blue,
            child: Icon(_definingRoute ? Icons.check : Icons.route),
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            onPressed: _getUserLocation,
            tooltip: 'Actualizar ruta',
            child: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat, // Botones a la izquierda
    );
  }
}