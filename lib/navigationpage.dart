import 'dart:async';
import 'dart:ui' as ui;
import 'package:adhimedsdeliveryboy/orderapimodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:url_launcher/url_launcher.dart';

final String GOOGLE_MAPS_API_KEY = dotenv.env['GOOGLE_PLACES_API']!;

class MapNavigationPage extends StatefulWidget {
  final Datum data;
  final LatLng destination;

  const MapNavigationPage(
      {super.key, required this.data, required this.destination});

  @override
  State<MapNavigationPage> createState() => _MapNavigationPageState();
}

class _MapNavigationPageState extends State<MapNavigationPage> {
  final Completer<GoogleMapController> _controller = Completer();
  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};
  final PolylinePoints _polylinePoints = PolylinePoints();

  late Datum details;
  late LatLng _correctDestination;

  LatLng? _currentLocation;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    details = widget.data;

    // --- FIX: Parse the combined "lat_lang" string ---
    double lat = 0.0;
    double lng = 0.0;

    // Safely get the combined lat/lng string.
    final String latLangStr = details.shippingAddress?.latLang ?? "";

    // Check if the string contains a comma and split it.
    if (latLangStr.contains(',')) {
      final parts = latLangStr.split(',');
      if (parts.length == 2) {
        // Use trim() to remove any whitespace and tryParse for safety.
        lat = double.tryParse(parts[0].trim()) ?? 0.0;
        lng = double.tryParse(parts[1].trim()) ?? 0.0;
      }
    }

    _correctDestination = LatLng(lat, lng);
    // --- END OF FIX ---

    _determinePositionAndSetupMap();
  }

  Future<BitmapDescriptor> _bitmapDescriptorFromIcon(
      IconData icon, Color color) async {
    final ui.PictureRecorder pictureRecorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(pictureRecorder);
    final Paint paint = Paint()
      ..color = const ui.Color.fromARGB(255, 105, 150, 240);
    final double size = 120.0;

    canvas.drawCircle(Offset(size / 2, size / 2), size / 2, paint);

    TextPainter textPainter = TextPainter(textDirection: TextDirection.ltr);
    textPainter.text = TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(
        fontSize: size * 0.6,
        fontFamily: icon.fontFamily,
        color: Colors.white,
      ),
    );
    textPainter.layout();
    textPainter.paint(
        canvas,
        Offset(
            (size - textPainter.width) / 2, (size - textPainter.height) / 2));

    final img = await pictureRecorder
        .endRecording()
        .toImage(size.toInt(), size.toInt());
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.fromBytes(data!.buffer.asUint8List());
  }

  Future<void> _determinePositionAndSetupMap() async {
    bool serviceEnabled;
    LocationPermission permission;
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Location services are disabled. Please enable them.')));
      setState(() => _isLoading = false);
      return;
    }
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permissions are denied.')));
        setState(() => _isLoading = false);
        return;
      }
    }
    if (permission == LocationPermission.deniedForever) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Location permissions are permanently denied.')));
      setState(() => _isLoading = false);
      return;
    }
    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );

      if (!mounted) return;
      _currentLocation = LatLng(position.latitude, position.longitude);
      await _addMarkers();
      await _getPolyline();
      setState(() {
        _isLoading = false;
      });
    } on TimeoutException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Location request timed out. Please try again.')));
      setState(() => _isLoading = false);
    } catch (e) {
      print("Error getting location: $e");
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _addMarkers() async {
    if (_currentLocation == null) return;

    final BitmapDescriptor myLocationIcon = await _bitmapDescriptorFromIcon(
        Icons.navigation, Theme.of(context).colorScheme.primary);
    final BitmapDescriptor customerIcon = await _bitmapDescriptorFromIcon(
        Icons.location_on, Colors.green.shade600);

    setState(() {
      _markers.add(Marker(
        markerId: const MarkerId('currentLocation'),
        position: _currentLocation!,
        infoWindow: const InfoWindow(title: 'My Location'),
        icon: myLocationIcon,
      ));
      _markers.add(Marker(
        markerId: const MarkerId('destination'),
        position: _correctDestination, // Use the correct destination
        infoWindow: const InfoWindow(title: 'Customer Location'),
        icon: customerIcon,
      ));
    });
  }

  Future<void> _getPolyline() async {
    if (_currentLocation == null) return;

    PolylineResult result = await _polylinePoints.getRouteBetweenCoordinates(
      googleApiKey: GOOGLE_MAPS_API_KEY,
      request: PolylineRequest(
        origin: PointLatLng(
            _currentLocation!.latitude, _currentLocation!.longitude),
        destination: PointLatLng(_correctDestination.latitude,
            _correctDestination.longitude), // Use the correct destination
        mode: TravelMode.driving,
      ),
    );

    if (result.points.isNotEmpty) {
      List<LatLng> polylineCoordinates = result.points
          .map((point) => LatLng(point.latitude, point.longitude))
          .toList();

      setState(() {
        _polylines.add(Polyline(
          polylineId: const PolylineId('route'),
          color: const ui.Color.fromARGB(255, 1, 27, 98),
          points: polylineCoordinates,
          width: 6,
        ));
      });
      _fitRoute();
    } else {
      print("Could not get polyline: ${result.errorMessage}");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                'Could not draw route: ${result.errorMessage ?? "Unknown error"}')));
      }
    }
  }

  Future<void> _fitRoute() async {
    if (_currentLocation == null || _polylines.isEmpty) return;
    final GoogleMapController controller = await _controller.future;
    controller.animateCamera(CameraUpdate.newLatLngBounds(
      _createLatLngBounds(_currentLocation!,
          _correctDestination), // Use the correct destination
      100.0,
    ));
  }

  LatLngBounds _createLatLngBounds(LatLng p1, LatLng p2) {
    return LatLngBounds(
      southwest: LatLng(
        p1.latitude < p2.latitude ? p1.latitude : p2.latitude,
        p1.longitude < p2.longitude ? p1.longitude : p2.longitude,
      ),
      northeast: LatLng(
        p1.latitude > p2.latitude ? p1.latitude : p2.latitude,
        p1.longitude > p2.longitude ? p1.longitude : p2.longitude,
      ),
    );
  }

  Future<void> _launchGoogleMaps() async {
    final String googleMapsUrl =
        'https://www.google.com/maps/dir/?api=1&destination=${_correctDestination.latitude},${_correctDestination.longitude}&travelmode=driving'; // Use the correct destination
    final Uri uri = Uri.parse(googleMapsUrl);
    if (!await launchUrl(uri)) {
      throw Exception('Could not launch $uri');
    }
  }

  @override
  Widget build(BuildContext context) {
    // The entire build method remains unchanged as no UI modifications are needed.
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text('Navigate to delivery point'),
        bottom: PreferredSize(
            preferredSize: Size.fromHeight(70),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ListTile(
                leading:
                    const Icon(Icons.local_shipping, color: Colors.greenAccent),
                title: const Text(
                  "Delivery Type",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                trailing: Chip(
                  label: Text(
                    "${details.paymentType}",
                    style: const TextStyle(color: Colors.white),
                  ),
                  backgroundColor: Colors.blueAccent,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.grey.shade300, width: 1),
                ),
                tileColor: Colors.grey.shade50,
              ),
            )),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: _isLoading || _currentLocation == null
          ? null
          : FloatingActionButton.extended(
              backgroundColor: const ui.Color.fromARGB(255, 105, 143, 240),
              onPressed: _launchGoogleMaps,
              label: const Text(
                'Start Turn-by-Turn Navigation',
                style: TextStyle(color: ui.Color.fromARGB(255, 255, 255, 255)),
              ),
              icon: const Icon(Icons.navigation_rounded),
            ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
              child: ExpansionTile(
                collapsedShape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.grey.shade300),
                ),
                title: const Text(
                  'Customer Details',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.grey.shade300),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Table(
                      border: TableBorder.all(
                          borderRadius: BorderRadius.circular(12),
                          color: Colors.grey.shade300,
                          width: 1),
                      columnWidths: const {
                        0: FlexColumnWidth(2),
                        1: FlexColumnWidth(3),
                      },
                      children: [
                        TableRow(
                          decoration:
                              BoxDecoration(color: Colors.grey.shade100),
                          children: [
                            const Padding(
                              padding: EdgeInsets.all(8.0),
                              child: Text('Name',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold)),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Text("${details.shippingAddress!.name}"),
                            ),
                          ],
                        ),
                        TableRow(
                          children: [
                            const Padding(
                              padding: EdgeInsets.all(8.0),
                              child: Text('Address',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold)),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Text(
                                  '${details.shippingAddress?.address},\n${details.shippingAddress?.citynew},\n${details.shippingAddress?.state},\n${details.shippingAddress?.country}, ${details.shippingAddress?.postalCode}'),
                            ),
                          ],
                        ),
                        TableRow(
                          children: [
                            const Padding(
                              padding: EdgeInsets.all(8.0),
                              child: Text('Phone No.',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold)),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Text('${details.shippingAddress!.phone}'),
                            ),
                          ],
                        ),
                        TableRow(
                          children: [
                            const Padding(
                              padding: EdgeInsets.all(8.0),
                              child: Text('Email',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold)),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Text('${details.shippingAddress!.email}'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: SizedBox(
                height: MediaQuery.of(context).size.width / .8,
                child: Card(
                  shape: RoundedRectangleBorder(
                      side: const BorderSide(
                          width: 3, color: Colors.orangeAccent),
                      borderRadius: BorderRadius.circular(20)),
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _currentLocation == null
                          ? const Center(
                              child: Text(
                                'Could not get location.\nPlease check permissions and try again.',
                                textAlign: TextAlign.center,
                              ),
                            )
                          : Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(24),
                                  child: GoogleMap(
                                    zoomControlsEnabled: false,
                                    zoomGesturesEnabled: true,
                                    trafficEnabled: true,
                                    mapType: MapType.normal,
                                    initialCameraPosition: CameraPosition(
                                      target: _currentLocation!,
                                      zoom: 14,
                                    ),
                                    onMapCreated:
                                        (GoogleMapController controller) {
                                      if (!_controller.isCompleted) {
                                        _controller.complete(controller);
                                      }
                                    },
                                    markers: _markers,
                                    polylines: _polylines,
                                    myLocationButtonEnabled: false,
                                    myLocationEnabled: true,
                                  ),
                                ),
                                Positioned(
                                  top: 16,
                                  right: 16,
                                  child: Column(
                                    children: [
                                      FloatingActionButton(
                                        heroTag: "zoom_in",
                                        mini: true,
                                        backgroundColor: Colors.white,
                                        child: const Icon(Icons.add,
                                            color: Colors.grey),
                                        onPressed: () async {
                                          final controller =
                                              await _controller.future;
                                          controller.animateCamera(
                                              CameraUpdate.zoomIn());
                                        },
                                      ),
                                      const SizedBox(height: 8),
                                      FloatingActionButton(
                                        heroTag: "zoom_out",
                                        mini: true,
                                        backgroundColor: Colors.white,
                                        child: const Icon(Icons.remove,
                                            color: Colors.grey),
                                        onPressed: () async {
                                          final controller =
                                              await _controller.future;
                                          controller.animateCamera(
                                              CameraUpdate.zoomOut());
                                        },
                                      ),
                                      const SizedBox(height: 20),
                                      FloatingActionButton(
                                        heroTag: "my_location",
                                        mini: true,
                                        backgroundColor: Colors.green,
                                        child: const Icon(Icons.my_location,
                                            color: Colors.white),
                                        onPressed: () async {
                                          final controller =
                                              await _controller.future;
                                          controller.animateCamera(
                                            CameraUpdate.newLatLng(
                                                _currentLocation!),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
