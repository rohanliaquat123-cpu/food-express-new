import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:food_express/core/app_theme.dart';
import 'package:latlong2/latlong.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../../../models/order_model.dart';
import '../../../models/restaurant_model.dart';
import '../../../models/delivery_location_model.dart';
import '../../../models/rider_profile_model.dart';
import '../../../services/tracking_service.dart';
import '../../../services/restaurant_service.dart';
import '../../../services/rider_service.dart';
import 'package:url_launcher/url_launcher.dart';

class OrderTrackingScreen extends ConsumerStatefulWidget {
  final String orderId;

  const OrderTrackingScreen({super.key, required this.orderId});

  @override
  ConsumerState<OrderTrackingScreen> createState() =>
      _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends ConsumerState<OrderTrackingScreen> {
  final MapController _mapController = MapController();

  OrderModel? _currentOrder;
  Restaurant? _restaurant;
  RiderProfile? _riderProfile;
  bool _isLoading = true;

  LatLng? _riderLocation;
  LatLng? _previousRiderLocation;
  double _animationValue = 0.0;
  Timer? _animationTimer;
  List<LatLng> _polylineCoordinates = [];

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _animationTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    // Initial load for non-demo orders
    if (widget.orderId == 'demo_order_id') {
      await _loadMockData();
    } else {
      final order = await FirebaseFirestore.instance
          .collection('orders')
          .doc(widget.orderId)
          .get();
      if (order.exists) {
        final orderModel = OrderModel.fromMap(order.data()!, order.id);
        final restaurant = await ref
            .read(restaurantServiceProvider)
            .getRestaurant(orderModel.restaurantId);

        if (orderModel.riderId != null) {
          _fetchRiderProfile(orderModel.riderId!);
        }

        if (mounted) {
          setState(() {
            _currentOrder = orderModel;
            _restaurant = restaurant;
            _isLoading = false;
          });
          _updatePolyline();
        }
      }
    }
  }

  Future<void> _fetchRiderProfile(String riderId) async {
    final profile = await ref.read(riderServiceProvider).getRiderProfile(riderId);
    if (mounted) {
      setState(() {
        _riderProfile = profile;
      });
    }
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(
      scheme: 'tel',
      path: phoneNumber,
    );
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    }
  }

  Future<void> _sendSMS(String phoneNumber) async {
    final Uri launchUri = Uri(
      scheme: 'sms',
      path: phoneNumber,
    );
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    }
  }

  void _animateRiderMovement(LatLng newLocation) {
    if (_riderLocation == null) {
      setState(() {
        _riderLocation = newLocation;
        _updatePolyline();
      });
      return;
    }

    _previousRiderLocation = _riderLocation;
    _animationValue = 0.0;
    _animationTimer?.cancel();

    // Smoothly interpolate over 2 seconds
    const steps = 20;
    const duration = Duration(milliseconds: 2000);
    const interval = Duration(milliseconds: 100);

    _animationTimer = Timer.periodic(interval, (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        _animationValue += 1.0 / steps;
        if (_animationValue >= 1.0) {
          _animationValue = 1.0;
          timer.cancel();
        }

        final lat = _previousRiderLocation!.latitude +
            (newLocation.latitude - _previousRiderLocation!.latitude) *
                _animationValue;
        final lng = _previousRiderLocation!.longitude +
            (newLocation.longitude - _previousRiderLocation!.longitude) *
                _animationValue;

        _riderLocation = LatLng(lat, lng);
        _updatePolyline();
      });
    });
  }

  Future<void> _loadMockData() async {
    Position? position;
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (serviceEnabled) {
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.whileInUse ||
            permission == LocationPermission.always) {
          position = await Geolocator.getCurrentPosition();
        }
      }
    } catch (e) {
      debugPrint('Error getting location: $e');
    }

    final double lat = position?.latitude ?? 24.8718;
    final double lng = position?.longitude ?? 67.0289;
    final String address = position != null
        ? 'My Current Location'
        : '123 Food Street, Karachi';

    _restaurant = Restaurant(
      id: 'mock_res_1',
      ownerId: 'owner_1',
      name: 'The Burger Joint',
      description: 'The best burgers in town',
      cuisineType: 'Burgers',
      rating: 4.5,
      deliveryTimeMinutes: 25,
      deliveryFee: 150,
      isOpen: true,
      location: DeliveryLocation(
        latitude: lat + 0.005,
        longitude: lng + 0.005,
        address: 'Restaurant near you',
      ),
    );

    _currentOrder = OrderModel(
      id: 'demo_order_id',
      customerId: 'current_user',
      restaurantId: 'mock_res_1',
      items: [
        OrderItem(
          menuItemId: 'i1',
          name: 'Zinger Burger',
          quantity: 2,
          price: 550,
        ),
      ],
      totalAmount: 1100,
      deliveryLocation: DeliveryLocation(
        latitude: lat,
        longitude: lng,
        address: address,
      ),
      status: OrderStatus.outForDelivery,
      createdAt: DateTime.now(),
      paymentMethod: 'COD',
      paymentStatus: 'pending',
    );

    if (mounted) {
      setState(() {
        _isLoading = false;
        _riderLocation = LatLng(lat + 0.004, lng + 0.004);
        _riderProfile = RiderProfile(
          id: 'mock_rider_1',
          name: 'Aslam Rider',
          phoneNumber: '03001234567',
          vehicleType: 'Honda CG 125',
          vehicleNumber: 'KHI-1234',
          rating: 4.8,
        );
      });
      _updatePolyline();
      _startRiderSimulation();
    }
  }

  void _updatePolyline() {
    if (_currentOrder == null ||
        _restaurant == null ||
        _riderLocation == null) {
      return;
    }

    setState(() {
      _polylineCoordinates = [
        LatLng(_restaurant!.location.latitude, _restaurant!.location.longitude),
        _riderLocation!,
        LatLng(
          _currentOrder!.deliveryLocation.latitude,
          _currentOrder!.deliveryLocation.longitude,
        ),
      ];
    });
  }

  // Simulation only used for demo_order_id
  void _startRiderSimulation() {
    _animationTimer?.cancel();
    _animationTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!mounted || _riderLocation == null || _currentOrder == null) return;

      final double custLat = _currentOrder!.deliveryLocation.latitude;
      final double custLng = _currentOrder!.deliveryLocation.longitude;

      final double newLat =
          _riderLocation!.latitude + (custLat - _riderLocation!.latitude) * 0.1;
      final double newLng =
          _riderLocation!.longitude +
          (custLng - _riderLocation!.longitude) * 0.1;

      _animateRiderMovement(LatLng(newLat, newLng));
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && widget.orderId == 'demo_order_id') {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: widget.orderId == 'demo_order_id'
          ? const Stream.empty()
          : FirebaseFirestore.instance
              .collection('orders')
              .doc(widget.orderId)
              .snapshots(),
      builder: (context, snapshot) {
        OrderModel? order;

        if (widget.orderId == 'demo_order_id') {
          order = _currentOrder;
        } else if (snapshot.hasData && snapshot.data != null && snapshot.data!.exists) {
          order = OrderModel.fromMap(snapshot.data!.data()!, snapshot.data!.id);
        }

        if (order == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // Live rider coordinates
        final LatLng? riderLoc = order.riderLatitude != null && order.riderLongitude != null
            ? LatLng(order.riderLatitude!, order.riderLongitude!)
            : _riderLocation;

        // Polyline points
        List<LatLng> polylinePoints = [];
        if (_restaurant != null && riderLoc != null) {
          polylinePoints = [
            LatLng(_restaurant!.location.latitude, _restaurant!.location.longitude),
            riderLoc,
            LatLng(order.deliveryLocation.latitude, order.deliveryLocation.longitude),
          ];
        }

        return Scaffold(
          body: Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: riderLoc ?? const LatLng(24.8607, 67.0011),
                  initialZoom: 15,
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.food_express',
                  ),
                  if (polylinePoints.isNotEmpty)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: polylinePoints,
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
                            color: Colors.orange,
                            size: 30,
                          ),
                        ),
                      // Customer Marker
                      Marker(
                        point: LatLng(
                          order.deliveryLocation.latitude,
                          order.deliveryLocation.longitude,
                        ),
                        width: 40,
                        height: 40,
                        child: const Icon(
                          Icons.person_pin_circle,
                          color: Colors.blue,
                          size: 40,
                        ),
                      ),
                      // Rider Marker
                      if (riderLoc != null)
                        Marker(
                          point: riderLoc,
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

              // Back Button
              Positioned(
                top: 40,
                left: 20,
                child: CircleAvatar(
                  backgroundColor: Colors.white,
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.black),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ),

              // Bottom Info Sheet
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: _buildOrderInfoSheet(order),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOrderInfoSheet(OrderModel order) {
    // Premium theme details
    final String riderName = order.riderName ?? _riderProfile?.name ?? 'Professional Rider';
    final String riderPhone = order.riderPhone ?? _riderProfile?.phoneNumber ?? '+1 555-0199';
    final String riderVehicle = order.riderVehicle ?? _riderProfile?.vehicleType ?? 'Honda CG 125';
    final String? riderPhotoUrl = order.riderPhotoUrl;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 20, spreadRadius: 5),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Order status & arrival time
          Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.delivery_dining,
                  color: Colors.orange,
                  size: 35,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.status == OrderStatus.outForDelivery
                          ? 'Your order is on the way!'
                          : 'Preparing your order',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      order.estimatedArrival != null
                          ? 'Estimated Arrival: ${order.estimatedArrival}'
                          : (order.estimatedDeliveryTime != null
                              ? 'Estimated Arrival: ${DateFormat('hh:mm a').format(order.estimatedDeliveryTime!)}'
                              : 'Estimated Arrival: 15-20 mins'),
                      style: GoogleFonts.poppins(
                        color: Colors.grey[600],
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Payment details
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildInfoColumn(
                'Payment Method',
                order.paymentMethod,
              ),
              _buildInfoColumn(
                'Payment Status',
                order.paymentStatus.toUpperCase(),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 16),

          // Rider Information row
          Row(
            children: [
              CircleAvatar(
                radius: 25,
                backgroundColor: Colors.grey[200],
                backgroundImage: riderPhotoUrl != null && riderPhotoUrl.isNotEmpty
                    ? NetworkImage(riderPhotoUrl)
                    : null,
                child: riderPhotoUrl == null || riderPhotoUrl.isEmpty
                    ? const Icon(Icons.person, color: Colors.grey)
                    : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      riderName,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      riderVehicle,
                      style: GoogleFonts.poppins(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (riderPhone.isNotEmpty)
                Row(
                  children: [
                    _buildActionButton(
                      Icons.phone,
                      Colors.green,
                      () => _makePhoneCall(riderPhone),
                    ),
                    const SizedBox(width: 12),
                    _buildActionButton(
                      Icons.message,
                      Colors.blue,
                      () => _sendSMS(riderPhone),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: color, size: 24),
      ),
    );
  }

  Widget _buildInfoColumn(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            color: Colors.grey[500],
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.poppins(
            color: AppColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
