import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../models/order_model.dart';
import '../../../services/tracking_service.dart';
import '../../../services/restaurant_service.dart';
import '../../../models/restaurant_model.dart';
import '../../../services/location_service.dart';

class RiderOrderTrackingScreen extends ConsumerStatefulWidget {
  final String orderId;

  const RiderOrderTrackingScreen({super.key, required this.orderId});

  @override
  ConsumerState<RiderOrderTrackingScreen> createState() =>
      _RiderOrderTrackingScreenState();
}

class _RiderOrderTrackingScreenState
    extends ConsumerState<RiderOrderTrackingScreen> {
  final MapController _mapController = MapController();
  // No longer needed here as TrackingService handles it

  Restaurant? _restaurant;
  OrderModel? _currentOrder;

  List<LatLng> _polylineCoordinates = [];
  bool _isTracking = false;
  LatLng? _currentRiderLocation;

  @override
  void initState() {
    super.initState();
    _initScreen();
  }

  Future<void> _initScreen() async {
    // 1. Request permissions
    await ref.read(locationServiceProvider).requestPermissions();

    // 2. Fetch order data
    final orderDoc = await FirebaseFirestore.instance
        .collection('orders')
        .doc(widget.orderId)
        .get();

    if (orderDoc.exists && mounted) {
      final order = OrderModel.fromMap(orderDoc.data()!, orderDoc.id);
      setState(() => _currentOrder = order);

      // 3. Fetch restaurant data
      final restaurant = await ref
          .read(restaurantServiceProvider)
          .getRestaurant(order.restaurantId);
      if (mounted) {
        setState(() {
          _restaurant = restaurant;
          _updatePolyline();
        });

        // Auto-start tracking if already on the way
        if (order.status == OrderStatus.outForDelivery) {
          _startLiveTracking();
        }
      }
    }
  }

  @override
  void dispose() {
    _stopLiveTracking();
    super.dispose();
  }

  void _startLiveTracking() {
    if (_isTracking || _currentOrder == null) return;
    setState(() => _isTracking = true);

    ref.read(trackingServiceProvider).startRiderLocationTracking(
          widget.orderId,
          _currentOrder!.riderId ?? 'unknown_rider',
        );

    // Listen to the live location stream for local map updates
    ref.listenManual(riderLocationStreamProvider(widget.orderId), (previous, next) {
      next.whenData((data) {
        if (data != null && mounted) {
          final latLng = LatLng(data['latitude'], data['longitude']);
          setState(() {
            _currentRiderLocation = latLng;
            _updatePolyline();
          });
          _moveCamera(latLng);
        }
      });
    });
  }

  void _stopLiveTracking() {
    ref.read(trackingServiceProvider).stopRiderLocationTracking();
    if (mounted) setState(() => _isTracking = false);
  }

  void _moveCamera(LatLng location) {
    _mapController.move(location, 15);
  }

  void _updatePolyline() {
    if (_restaurant == null || _currentOrder == null) return;

    setState(() {
      _polylineCoordinates = [
        LatLng(_restaurant!.location.latitude, _restaurant!.location.longitude),
        ?_currentRiderLocation,
        LatLng(
          _currentOrder!.deliveryLocation.latitude,
          _currentOrder!.deliveryLocation.longitude,
        ),
      ];
    });
  }

  Future<void> _updateOrderStatus(OrderStatus nextStatus) async {
    if (_currentOrder == null) return;

    await ref
        .read(trackingServiceProvider)
        .updateOrderStatus(widget.orderId, nextStatus);

    setState(() {
      _currentOrder = _currentOrder!.copyWith(status: nextStatus);
    });

    if (nextStatus == OrderStatus.outForDelivery) {
      _startLiveTracking();
    } else if (nextStatus == OrderStatus.delivered) {
      _stopLiveTracking();
      // Clean up live location
      await FirebaseFirestore.instance
          .collection('live_locations')
          .doc(widget.orderId)
          .delete();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_currentOrder == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Delivery Tracking',
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: LatLng(
                _currentOrder!.deliveryLocation.latitude,
                _currentOrder!.deliveryLocation.longitude,
              ),
              initialZoom: 14,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.food_express',
              ),
              if (_polylineCoordinates.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _polylineCoordinates,
                      color: Colors.orange,
                      strokeWidth: 4,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  // Restaurant Marker
                  if (_restaurant != null)
                    Marker(
                      point: LatLng(
                        _restaurant!.location.latitude,
                        _restaurant!.location.longitude,
                      ),
                      width: 40,
                      height: 40,
                      child: const Icon(
                        Icons.restaurant,
                        color: Colors.blue,
                        size: 30,
                      ),
                    ),
                  // Customer Marker
                  Marker(
                    point: LatLng(
                      _currentOrder!.deliveryLocation.latitude,
                      _currentOrder!.deliveryLocation.longitude,
                    ),
                    width: 40,
                    height: 40,
                    child: const Icon(
                      Icons.location_on,
                      color: Colors.red,
                      size: 40,
                    ),
                  ),
                  // Rider Marker
                  if (_currentRiderLocation != null)
                    Marker(
                      point: _currentRiderLocation!,
                      width: 50,
                      height: 50,
                      child: const Icon(
                        Icons.directions_bike,
                        color: Colors.green,
                        size: 40,
                      ),
                    ),
                ],
              ),
            ],
          ),
          _buildInfoCard(),
        ],
      ),
    );
  }

  Widget _buildInfoCard() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 20)],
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
                    Text(
                      'Order ID',
                      style: GoogleFonts.outfit(
                        color: Colors.grey,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      '#${widget.orderId.length >= 8 ? widget.orderId.substring(0, 8).toUpperCase() : widget.orderId.toUpperCase()}',
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _getStatusColor(
                      _currentOrder!.status,
                    ).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _currentOrder!.status.name.toUpperCase(),
                    style: TextStyle(
                      color: _getStatusColor(_currentOrder!.status),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _buildLocationRow(
              Icons.restaurant,
              'Restaurant',
              _restaurant?.location.address ?? 'Loading...',
            ),
            const Padding(
              padding: EdgeInsets.only(left: 11),
              child: SizedBox(
                height: 10,
                child: VerticalDivider(thickness: 1, color: Colors.grey),
              ),
            ),
            _buildLocationRow(
              Icons.location_on,
              'Destination',
              _currentOrder!.deliveryLocation.address ?? 'Customer Location',
            ),
            const SizedBox(height: 24),
            _buildActionButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationRow(IconData icon, String title, String subtitle) {
    return Row(
      children: [
        Icon(icon, color: Colors.orange, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              Text(
                subtitle,
                style: GoogleFonts.outfit(
                  color: Colors.grey[600],
                  fontSize: 13,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton() {
    String text = '';
    OrderStatus? nextStatus;
    Color color = Colors.orange;

    switch (_currentOrder!.status) {
      case OrderStatus.accepted:
        text = 'Arrived at Restaurant';
        nextStatus = OrderStatus.preparing;
        break;
      case OrderStatus.preparing:
        text = 'Pick Up Order';
        nextStatus = OrderStatus.readyForPickup;
        break;
      case OrderStatus.readyForPickup:
        text = 'Start Delivery';
        nextStatus = OrderStatus.outForDelivery;
        color = Colors.blue;
        break;
      case OrderStatus.outForDelivery:
        text = 'Complete Delivery';
        nextStatus = OrderStatus.delivered;
        color = Colors.green;
        break;
      case OrderStatus.delivered:
        text = 'Order Completed';
        break;
      default:
        text = 'Update Status';
    }

    if (nextStatus == null) return const SizedBox.shrink();

    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: () => _updateOrderStatus(nextStatus!),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
        child: Text(
          text,
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
    );
  }

  Color _getStatusColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.outForDelivery:
        return Colors.blue;
      case OrderStatus.delivered:
        return Colors.green;
      default:
        return Colors.orange;
    }
  }
}
