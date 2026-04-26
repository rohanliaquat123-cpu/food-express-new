import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/api_config.dart';
import '../../../models/order_model.dart';
import '../../../models/restaurant_model.dart';
import '../../../services/tracking_service.dart';
import '../../../services/restaurant_service.dart';

class OrderTrackingScreen extends ConsumerStatefulWidget {
  final String orderId;

  const OrderTrackingScreen({super.key, required this.orderId});

  @override
  ConsumerState<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends ConsumerState<OrderTrackingScreen> {
  final Completer<GoogleMapController> _controller = Completer();
  late final TrackingService _trackingService;
  late final RestaurantService _restaurantService;
  
  Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};
  List<LatLng> polylineCoordinates = [];
  final PolylinePoints polylinePoints = PolylinePoints(apiKey: ApiConfig.googleMapsApiKey);
  
  OrderModel? _currentOrder;
  Restaurant? _restaurant;
  bool _isLoading = true;

  static const CameraPosition _kInitialPosition = CameraPosition(
    target: LatLng(0, 0),
    zoom: 14.4746,
  );

  @override
  void initState() {
    super.initState();
    _trackingService = ref.read(trackingServiceProvider);
    _restaurantService = ref.read(restaurantServiceProvider);
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    // We'll get the order details first to get restaurantId and customer location
    final orderStream = ref.read(trackingServiceProvider).streamOrder(widget.orderId);
    
    orderStream.listen((order) async {
      if (order != null) {
        if (_restaurant == null || _restaurant!.id != order.restaurantId) {
          final restaurant = await _restaurantService.getRestaurant(order.restaurantId);
          if (mounted) {
            setState(() {
              _restaurant = restaurant;
            });
          }
        }

        setState(() {
          _currentOrder = order;
          _isLoading = false;
        });

        _updateMarkersAndPolyline();
      }
    });
  }

  void _updateMarkersAndPolyline() async {
    if (_currentOrder == null || _restaurant == null) return;

    Set<Marker> newMarkers = {};
    
    // 1. Restaurant Marker
    newMarkers.add(
      Marker(
        markerId: const MarkerId('restaurant'),
        position: LatLng(_restaurant!.location.latitude, _restaurant!.location.longitude),
        infoWindow: InfoWindow(title: _restaurant!.name),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
      ),
    );

    // 2. Customer Marker
    newMarkers.add(
      Marker(
        markerId: const MarkerId('customer'),
        position: LatLng(_currentOrder!.deliveryLocation.latitude, _currentOrder!.deliveryLocation.longitude),
        infoWindow: const InfoWindow(title: 'My Location'),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
      ),
    );

    // 3. Rider Marker (if exists)
    if (_currentOrder!.riderLatitude != null && _currentOrder!.riderLongitude != null) {
      newMarkers.add(
        Marker(
          markerId: const MarkerId('rider'),
          position: LatLng(_currentOrder!.riderLatitude!, _currentOrder!.riderLongitude!),
          infoWindow: const InfoWindow(title: 'Rider'),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        ),
      );
      
      // Update Polyline
      _getPolyline();
    }

    setState(() {
      _markers = newMarkers;
    });

    // Animate camera to show all markers
    _fitMarkers();
  }

  void _getPolyline() async {
    if (_currentOrder?.riderLatitude == null || _currentOrder?.riderLongitude == null) return;
    
    PolylineResult result = await polylinePoints.getRouteBetweenCoordinates(
      request: PolylineRequest(
        origin: PointLatLng(_currentOrder!.riderLatitude!, _currentOrder!.riderLongitude!),
        destination: PointLatLng(_currentOrder!.deliveryLocation.latitude, _currentOrder!.deliveryLocation.longitude),
        mode: TravelMode.driving,
      ),
    );

    if (result.points.isNotEmpty) {
      polylineCoordinates = result.points
          .map((point) => LatLng(point.latitude, point.longitude))
          .toList();
      
      setState(() {
        _polylines.add(
          Polyline(
            polylineId: const PolylineId('route'),
            points: polylineCoordinates,
            color: Colors.orange,
            width: 5,
            jointType: JointType.round,
            startCap: Cap.roundCap,
            endCap: Cap.roundCap,
          ),
        );
      });
    }
  }

  Future<void> _fitMarkers() async {
    if (_markers.isEmpty) return;
    
    final GoogleMapController controller = await _controller.future;
    
    double minLat = _markers.first.position.latitude;
    double maxLat = _markers.first.position.latitude;
    double minLng = _markers.first.position.longitude;
    double maxLng = _markers.first.position.longitude;

    for (var marker in _markers) {
      if (marker.position.latitude < minLat) minLat = marker.position.latitude;
      if (marker.position.latitude > maxLat) maxLat = marker.position.latitude;
      if (marker.position.longitude < minLng) minLng = marker.position.longitude;
      if (marker.position.longitude > maxLng) maxLng = marker.position.longitude;
    }

    controller.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        70.0, // Padding
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.9),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black),
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                GoogleMap(
                  mapType: MapType.normal,
                  initialCameraPosition: _kInitialPosition,
                  markers: _markers,
                  polylines: _polylines,
                  onMapCreated: (GoogleMapController controller) {
                    _controller.complete(controller);
                  },
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  mapToolbarEnabled: false,
                ),
                _buildStatusSheet(),
              ],
            ),
    );
  }

  Widget _buildStatusSheet() {
    if (_currentOrder == null) return const SizedBox.shrink();

    return DraggableScrollableSheet(
      initialChildSize: 0.35,
      minChildSize: 0.15,
      maxChildSize: 0.6,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                spreadRadius: 5,
              ),
            ],
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getStatusTitle(_currentOrder!.status),
                        style: GoogleFonts.outfit(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _currentOrder!.estimatedDeliveryTime != null
                            ? 'Estimated arrival: ${_formatTime(_currentOrder!.estimatedDeliveryTime!)}'
                            : 'Preparing your meal...',
                        style: GoogleFonts.outfit(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.delivery_dining, color: Colors.orange, size: 32),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _buildProgressIndicator(),
              const SizedBox(height: 32),
              const Divider(),
              const SizedBox(height: 16),
              _buildRiderInfo(),
              const SizedBox(height: 24),
              _buildOrderSummary(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProgressIndicator() {
    final status = _currentOrder!.status;
    int activeStep = 0;
    if (status == OrderStatus.accepted) activeStep = 1;
    if (status == OrderStatus.preparing) activeStep = 2;
    if (status == OrderStatus.readyForPickup) activeStep = 3;
    if (status == OrderStatus.outForDelivery) activeStep = 4;
    if (status == OrderStatus.delivered) activeStep = 5;

    return Row(
      children: List.generate(5, (index) {
        bool isActive = index < activeStep;
        bool isCurrent = index == activeStep - 1;
        
        return Expanded(
          child: Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: isActive ? Colors.orange : Colors.grey[300],
                  shape: BoxShape.circle,
                  border: isCurrent ? Border.all(color: Colors.orange.withOpacity(0.3), width: 4) : null,
                ),
              ),
              if (index < 4)
                Expanded(
                  child: Container(
                    height: 2,
                    color: index < activeStep - 1 ? Colors.orange : Colors.grey[300],
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildRiderInfo() {
    return Row(
      children: [
        CircleAvatar(
          radius: 25,
          backgroundColor: Colors.grey[200],
          backgroundImage: const NetworkImage('https://via.placeholder.com/150'),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Rider Name', // This would come from rider profile
                style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              Text(
                'Your delivery partner',
                style: GoogleFonts.outfit(color: Colors.grey[600], fontSize: 13),
              ),
            ],
          ),
        ),
        IconButton(
          icon: const Icon(Icons.call, color: Colors.green),
          onPressed: () {},
        ),
        IconButton(
          icon: const Icon(Icons.message, color: Colors.blue),
          onPressed: () {},
        ),
      ],
    );
  }

  Widget _buildOrderSummary() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Order Summary',
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 12),
        ..._currentOrder!.items.map((item) => Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${item.quantity}x ${item.name}', style: GoogleFonts.outfit(fontSize: 14)),
              Text('\$${(item.price * item.quantity).toStringAsFixed(2)}', style: GoogleFonts.outfit(fontSize: 14)),
            ],
          ),
        )),
      ],
    );
  }

  String _getStatusTitle(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending: return 'Order Placed';
      case OrderStatus.accepted: return 'Confirmed';
      case OrderStatus.preparing: return 'Preparing';
      case OrderStatus.readyForPickup: return 'Ready for Pickup';
      case OrderStatus.outForDelivery: return 'On the way';
      case OrderStatus.delivered: return 'Delivered';
      case OrderStatus.cancelled: return 'Cancelled';
      default: return 'Processing';
    }
  }

  String _formatTime(DateTime time) {
    return '${time.hour}:${time.minute.toString().padLeft(2, '0')}';
  }
}
