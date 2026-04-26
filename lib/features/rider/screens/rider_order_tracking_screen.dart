import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../models/order_model.dart';
import '../../../services/tracking_service.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../services/restaurant_service.dart';
import '../../../models/restaurant_model.dart';

class RiderOrderTrackingScreen extends ConsumerStatefulWidget {
  final String orderId;

  const RiderOrderTrackingScreen({super.key, required this.orderId});

  @override
  ConsumerState<RiderOrderTrackingScreen> createState() => _RiderOrderTrackingScreenState();
}

class _RiderOrderTrackingScreenState extends ConsumerState<RiderOrderTrackingScreen> {
  final Completer<GoogleMapController> _mapController = Completer();
  StreamSubscription<Position>? _positionSubscription;
  bool _isTracking = false;
  Restaurant? _restaurant;

  @override
  void initState() {
    super.initState();
    _checkLocationPermission();
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    super.dispose();
  }

  Future<void> _checkLocationPermission() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }
    
    if (permission == LocationPermission.deniedForever) return;
  }

  void _startTracking() {
    if (_isTracking) return;
    
    _isTracking = true;
    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    ).listen((Position position) {
      ref.read(trackingServiceProvider).updateRiderLocation(widget.orderId, position);
      _updateCamera(position);
    });
  }

  void _stopTracking() {
    _positionSubscription?.cancel();
    _isTracking = false;
  }

  Future<void> _updateCamera(Position position) async {
    final GoogleMapController controller = await _mapController.future;
    controller.animateCamera(CameraUpdate.newLatLng(
      LatLng(position.latitude, position.longitude),
    ));
  }

  Future<void> _openNavigation(double lat, double lng) async {
    final url = 'google.navigation:q=$lat,$lng';
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      // Fallback for web or iOS
      final appleUrl = 'https://maps.apple.com/?q=$lat,$lng';
      final googleWebUrl = 'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
      if (await canLaunchUrl(Uri.parse(googleWebUrl))) {
        await launchUrl(Uri.parse(googleWebUrl));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderAsync = ref.watch(orderStreamProvider(widget.orderId));

    return Scaffold(
      appBar: AppBar(
        title: Text('Track Delivery', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
      ),
      body: orderAsync.when(
        data: (order) {
          if (order == null) return const Center(child: Text('Order not found'));
          
          // Fetch restaurant if not already fetched
          if (_restaurant == null || _restaurant!.id != order.restaurantId) {
            ref.read(restaurantServiceProvider).getRestaurant(order.restaurantId).then((res) {
              if (mounted) setState(() => _restaurant = res);
            });
          }
          
          // Auto-start tracking if "On the way"
          if (order.status == OrderStatus.outForDelivery && !_isTracking) {
            _startTracking();
          } else if (order.status == OrderStatus.delivered && _isTracking) {
            _stopTracking();
          }

          return Stack(
            children: [
              GoogleMap(
                initialCameraPosition: CameraPosition(
                  target: LatLng(order.deliveryLocation.latitude, order.deliveryLocation.longitude),
                  zoom: 14,
                ),
                onMapCreated: (controller) => _mapController.complete(controller),
                myLocationEnabled: true,
                markers: {
                  Marker(
                    markerId: const MarkerId('destination'),
                    position: LatLng(order.deliveryLocation.latitude, order.deliveryLocation.longitude),
                    infoWindow: const InfoWindow(title: 'Customer Location'),
                    icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
                  ),
                  if (_restaurant != null)
                    Marker(
                      markerId: const MarkerId('restaurant'),
                      position: LatLng(_restaurant!.location.latitude, _restaurant!.location.longitude),
                      infoWindow: InfoWindow(title: 'Restaurant: ${_restaurant!.name}'),
                      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
                    ),
                },
              ),
              _buildControlPanel(order),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Center(child: Text('Error: $e')),
      ),
    );
  }

  Widget _buildControlPanel(OrderModel order) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Order #${order.id.substring(0, 8)}', 
                      style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18)),
                    Text('Status: ${order.status.name.toUpperCase()}', 
                      style: TextStyle(color: _getNextStatusColor(order.status), fontWeight: FontWeight.bold)),
                  ],
                ),
                if (_restaurant != null)
                  ElevatedButton.icon(
                    onPressed: () => _openNavigation(_restaurant!.location.latitude, _restaurant!.location.longitude),
                    icon: const Icon(Icons.restaurant, size: 16),
                    label: const Text('Go to Rest.'),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent, foregroundColor: Colors.white),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.location_on, color: Colors.red, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(order.deliveryLocation.address ?? 'No address', style: const TextStyle(fontSize: 14))),
                IconButton(
                  icon: const Icon(Icons.directions, color: Colors.green),
                  onPressed: () => _openNavigation(order.deliveryLocation.latitude, order.deliveryLocation.longitude),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () => _updateStatus(order),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _getNextStatusColor(order.status),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(_getNextStatusAction(order.status), 
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getNextStatusAction(OrderStatus status) {
    switch (status) {
      case OrderStatus.accepted: return 'Arrived at Restaurant';
      case OrderStatus.preparing: return 'Pick Up Order';
      case OrderStatus.readyForPickup: return 'Start Delivery';
      case OrderStatus.outForDelivery: return 'Deliver Order';
      case OrderStatus.delivered: return 'Order Completed';
      default: return 'Update Status';
    }
  }

  Color _getNextStatusColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.outForDelivery: return Colors.green;
      case OrderStatus.delivered: return Colors.grey;
      case OrderStatus.accepted: return Colors.blueAccent;
      default: return Colors.orange;
    }
  }

  Future<void> _updateStatus(OrderModel order) async {
    OrderStatus nextStatus;
    switch (order.status) {
      case OrderStatus.accepted: nextStatus = OrderStatus.preparing; break;
      case OrderStatus.preparing: nextStatus = OrderStatus.readyForPickup; break;
      case OrderStatus.readyForPickup: 
        nextStatus = OrderStatus.outForDelivery;
        _startTracking();
        break;
      case OrderStatus.outForDelivery: 
        nextStatus = OrderStatus.delivered;
        _stopTracking();
        break;
      default: return;
    }

    await ref.read(trackingServiceProvider).updateOrderStatus(order.id, nextStatus);
  }
}
