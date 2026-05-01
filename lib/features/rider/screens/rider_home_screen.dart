import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:geolocator/geolocator.dart';
import '../../../services/auth_service.dart';
import '../../../services/order_service.dart';
import '../../../services/rider_service.dart';
import '../../../core/app_theme.dart';
import '../../../models/user_model.dart';
import '../../../models/order_model.dart';
import '../../auth/screens/rider_onboarding_screen.dart';
import '../../auth/screens/login_screen.dart';
import 'rider_stats_screen.dart';
import 'rider_order_tracking_screen.dart';

class RiderHomeScreen extends ConsumerStatefulWidget {
  const RiderHomeScreen({super.key});

  @override
  ConsumerState<RiderHomeScreen> createState() => _RiderHomeScreenState();
}

class _RiderHomeScreenState extends ConsumerState<RiderHomeScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  StreamSubscription<Position>? _locationSubscription;
  Timer? _webLocationTimer;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _locationSubscription?.cancel();
    _webLocationTimer?.cancel();
    super.dispose();
  }

  void _startLocationUpdates(String userId) {
    _locationSubscription?.cancel();
    _webLocationTimer?.cancel();
    if (kIsWeb) {
      _webLocationTimer = Timer.periodic(const Duration(seconds: 30), (timer) async {
        try {
          final position = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
          );
          ref.read(riderServiceProvider).updateCurrentLocation(userId, position);
        } catch (e) {
          debugPrint('Web location error: $e');
        }
      });
    } else {
      _locationSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 50, // Update every 50 meters
        ),
      ).listen((Position position) {
        ref.read(riderServiceProvider).updateCurrentLocation(userId, position);
      });
    }
  }

  void _stopLocationUpdates() {
    _locationSubscription?.cancel();
    _locationSubscription = null;
    _webLocationTimer?.cancel();
    _webLocationTimer = null;
  }

  @override
  Widget build(BuildContext context) {
    // Listen for auth state changes to trigger navigation on logout
    ref.listen(authStateProvider, (previous, next) {
      if (next.value == null) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    });

    final userAsync = ref.watch(userStreamProvider);

    return userAsync.when(
      data: (user) {
        if (user == null) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        // Check Onboarding Status
        if (user.onboardingStatus != OnboardingUserStatus.approved) {
          return const RiderOnboardingScreen();
        }

        // Manage location tracking based on online status
        if (user.isOnline && _locationSubscription == null) {
          _startLocationUpdates(user.id);
        } else if (!user.isOnline && _locationSubscription != null) {
          _stopLocationUpdates();
        }
        
        return Scaffold(
          backgroundColor: AppColors.scaffold,
          appBar: AppBar(
            title: Text('Rider Dashboard', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
            backgroundColor: user.isOnline ? Colors.blueAccent : Colors.grey[700],
            foregroundColor: Colors.white,
            elevation: 0,
            actions: [
              Row(
                children: [
                  Text(user.isOnline ? 'ONLINE' : 'OFFLINE', 
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  Switch(
                    value: user.isOnline,
                    activeThumbColor: Colors.greenAccent,
                    onChanged: (val) => ref.read(riderServiceProvider).toggleOnlineStatus(user.id, val),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.bar_chart),
                tooltip: 'Earnings',
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RiderStatsScreen())),
              ),
              IconButton(
                icon: const Icon(Icons.logout),
                onPressed: () => ref.read(authServiceProvider).signOut(),
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: Colors.white,
              tabs: const [
                Tab(text: 'Available'),
                Tab(text: 'My Tasks'),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              _AvailableOrdersTab(),
              _MyTasksTab(riderId: user.id),
            ],
          ),
        );
      },
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, s) => Scaffold(body: Center(child: Text('Error: $e'))),
    );
  }
}

class _AvailableOrdersTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(availableOrdersProvider);

    return ordersAsync.when(
      data: (orders) {
        if (orders.isEmpty) {
          return const Center(child: Text('No orders available right now.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: orders.length,
          itemBuilder: (context, index) => _OrderCard(order: orders[index], isAvailable: true),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, s) => Center(child: Text('Error: $e')),
    );
  }
}

class _MyTasksTab extends ConsumerWidget {
  final String riderId;
  const _MyTasksTab({required this.riderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(riderActiveOrdersProvider(riderId));

    return ordersAsync.when(
      data: (orders) {
        if (orders.isEmpty) {
          return const Center(child: Text('You have no active tasks.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: orders.length,
          itemBuilder: (context, index) => _OrderCard(order: orders[index], isAvailable: false),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, s) => Center(child: Text('Error: $e')),
    );
  }
}

class _OrderCard extends ConsumerWidget {
  final OrderModel order;
  final bool isAvailable;

  const _OrderCard({required this.order, required this.isAvailable});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Order #${order.id.length >= 5 ? order.id.substring(0, 5).toUpperCase() : order.id.toUpperCase()}', 
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blueAccent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(order.status.name.toUpperCase(), 
                    style: const TextStyle(fontSize: 10, color: Colors.blueAccent, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.location_on, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Expanded(child: Text(order.deliveryLocation.address ?? 'No address', 
                  style: const TextStyle(color: Colors.grey))),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Total: \$${order.totalAmount.toStringAsFixed(2)}', 
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.green)),
                if (isAvailable)
                  ElevatedButton(
                    onPressed: () => _acceptOrder(context, ref),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueAccent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Accept Order'),
                  )
                else
                  ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => RiderOrderTrackingScreen(orderId: order.id)),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Track / Update'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _acceptOrder(BuildContext context, WidgetRef ref) async {
    final user = ref.read(currentUserDataProvider).value;
    if (user != null) {
      await ref.read(orderServiceProvider).assignRiderToOrder(order.id, user.id);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Order accepted! Check "My Tasks" tab.')),
      );
    }
  }
}
