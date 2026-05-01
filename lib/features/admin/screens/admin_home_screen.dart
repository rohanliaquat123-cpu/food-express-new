import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/app_theme.dart';
import '../../../models/user_model.dart';
import '../../../models/order_model.dart';
import '../../../models/onboarding_application_model.dart';
import '../../../services/auth_service.dart';
import '../../../services/onboarding_service.dart';
import '../../../services/admin_service.dart';
import '../../auth/screens/login_screen.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/empty_state.dart';

class AdminHomeScreen extends ConsumerStatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  ConsumerState<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends ConsumerState<AdminHomeScreen> {
  @override
  Widget build(BuildContext context) {
    // Auth listener for logout
    ref.listen(authStateProvider, (previous, next) {
      if (next.value == null) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    });

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F9FA),
        appBar: AppBar(
          title: Text(
            'Admin Control Center',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.bold,
              fontSize: 22,
            ),
          ),
          backgroundColor: AppColors.crimson,
          foregroundColor: Colors.white,
          elevation: 0,
          actions: [
            IconButton(
              icon: const Icon(Icons.logout_rounded),
              onPressed: () => ref.read(authServiceProvider).signOut(),
              tooltip: 'Sign Out',
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            labelStyle: GoogleFonts.outfit(fontWeight: FontWeight.w600),
            tabs: const [
              Tab(icon: Icon(Icons.dashboard_rounded), text: 'Overview'),
              Tab(icon: Icon(Icons.person_add_rounded), text: 'Applications'),
              Tab(icon: Icon(Icons.people_alt_rounded), text: 'Users'),
              Tab(icon: Icon(Icons.receipt_long_rounded), text: 'Orders'),
              Tab(
                icon: Icon(Icons.admin_panel_settings_rounded),
                text: 'System',
              ),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _OverviewTab(),
            _ApplicationsTab(),
            _UserManagementTab(),
            _OrderMonitoringTab(),
            _SystemTab(),
          ],
        ),
      ),
    );
  }
}

// ─── OVERVIEW TAB (Analytics) ───
class _OverviewTab extends ConsumerWidget {
  const _OverviewTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<Map<String, dynamic>>(
      future: ref.read(adminServiceProvider).getSystemAnalytics(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingState(message: 'Fetching analytics...');
        }
        if (snapshot.hasError) {
          return ErrorState(
            error: snapshot.error.toString(),
            onRetry: () => ref.refresh(adminServiceProvider),
          );
        }
        final data = snapshot.data!;

        return RefreshIndicator(
          onRefresh: () async => ref.refresh(adminServiceProvider),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Real-time Statistics',
                  style: AppTextStyles.headingMedium,
                ),
                const SizedBox(height: 20),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: MediaQuery.of(context).size.width > 600
                      ? 4
                      : 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.3,
                  children: [
                    _buildStatCard(
                      'Revenue',
                      'Rs. ${data['totalRevenue'].toStringAsFixed(0)}',
                      Icons.payments_rounded,
                      Colors.green,
                    ),
                    _buildStatCard(
                      'Total Orders',
                      '${data['totalOrders']}',
                      Icons.shopping_bag_rounded,
                      Colors.orange,
                    ),
                    _buildStatCard(
                      'Total Users',
                      '${data['totalUsers']}',
                      Icons.group_rounded,
                      Colors.blue,
                    ),
                    _buildStatCard(
                      'Active Riders',
                      '${data['totalRiders']}',
                      Icons.delivery_dining_rounded,
                      Colors.purple,
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                _buildAnalyticsChartPlaceholder(),
                const SizedBox(height: 32),
                Text('User Distribution', style: AppTextStyles.headingSmall),
                const SizedBox(height: 16),
                _buildUserDistRow(data),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 12),
          Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyticsChartPlaceholder() {
    return Container(
      width: double.infinity,
      height: 200,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.crimsonDark, AppColors.crimson],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sales Performance',
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(
              7,
              (index) => Container(
                width: 20,
                height: 20.0 + (index * 15),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Last 7 Days',
              style: GoogleFonts.outfit(color: Colors.white70, fontSize: 10),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserDistRow(Map<String, dynamic> data) {
    return Row(
      children: [
        _distIndicator('Customers', data['totalCustomers'], Colors.blue),
        _distIndicator('Restaurants', data['totalRestaurants'], Colors.orange),
        _distIndicator('Riders', data['totalRiders'], Colors.purple),
      ],
    );
  }

  Widget _distIndicator(String label, int count, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            '$count',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
          const SizedBox(height: 4),
          Container(
            height: 4,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── APPLICATIONS TAB (Onboarding) ───
class _ApplicationsTab extends ConsumerWidget {
  const _ApplicationsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final applicationsStream = ref
        .watch(onboardingServiceProvider)
        .getPendingApplications();

    return StreamBuilder<List<OnboardingApplication>>(
      stream: applicationsStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingState(message: 'Loading applications...');
        }
        if (snapshot.hasError) {
          return ErrorState(error: snapshot.error.toString());
        }
        final apps = snapshot.data!;

        if (apps.isEmpty) {
          return const EmptyState(
            title: 'No pending applications',
            message: 'All caught up! Check back later.',
            icon: '📋',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: apps.length,
          itemBuilder: (context, index) =>
              _ApplicationCard(application: apps[index]),
        );
      },
    );
  }
}

// ─── USER MANAGEMENT TAB ───
class _UserManagementTab extends ConsumerStatefulWidget {
  const _UserManagementTab();

  @override
  ConsumerState<_UserManagementTab> createState() => _UserManagementTabState();
}

class _UserManagementTabState extends ConsumerState<_UserManagementTab> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final usersStream = ref.watch(adminServiceProvider).watchAllUsers();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search by name or email...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (val) =>
                setState(() => _searchQuery = val.toLowerCase()),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<UserModel>>(
            stream: usersStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LoadingState(message: 'Loading users...');
              }
              if (snapshot.hasError) {
                return ErrorState(error: snapshot.error.toString());
              }
              final users = snapshot.data!
                  .where(
                    (u) =>
                        u.name.toLowerCase().contains(_searchQuery) ||
                        u.email.toLowerCase().contains(_searchQuery),
                  )
                  .toList();

              if (users.isEmpty) {
                return const EmptyState(
                  title: 'No users found',
                  message: 'Try a different search term.',
                  icon: '👥',
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: users.length,
                itemBuilder: (context, index) =>
                    _UserListItem(user: users[index]),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _UserListItem extends ConsumerWidget {
  final UserModel user;
  const _UserListItem({required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: CircleAvatar(
          backgroundColor: AppColors.crimson.withOpacity(0.1),
          child: Icon(_getRoleIcon(user.role), color: AppColors.crimson),
        ),
        title: Text(
          user.name,
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(user.email, style: const TextStyle(fontSize: 12)),
            Text(
              'Role: ${user.role.name.toUpperCase()}',
              style: TextStyle(
                fontSize: 10,
                color: AppColors.crimson,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        trailing: Switch(
          value: !user.isBanned,
          activeThumbColor: Colors.green,
          inactiveThumbColor: Colors.red,
          inactiveTrackColor: Colors.red.withOpacity(0.3),
          onChanged: (val) async {
            await ref
                .read(adminServiceProvider)
                .updateUserStatus(user.id, isBanned: !val);
            await ref
                .read(adminServiceProvider)
                .logAdminAction(
                  ref.read(authServiceProvider).currentUser!.uid,
                  '${val ? 'Unbanned' : 'Banned'} user ${user.email}',
                );
          },
        ),
      ),
    );
  }

  IconData _getRoleIcon(UserRole role) {
    switch (role) {
      case UserRole.customer:
        return Icons.person_rounded;
      case UserRole.restaurant:
        return Icons.store_rounded;
      case UserRole.rider:
        return Icons.delivery_dining_rounded;
      case UserRole.admin:
        return Icons.admin_panel_settings_rounded;
    }
  }
}

// ─── ORDER MONITORING TAB ───
class _OrderMonitoringTab extends ConsumerWidget {
  const _OrderMonitoringTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersStream = ref.watch(adminServiceProvider).watchAllOrders();

    return StreamBuilder<List<OrderModel>>(
      stream: ordersStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingState(message: 'Loading orders...');
        }
        if (snapshot.hasError) {
          return ErrorState(error: snapshot.error.toString());
        }
        final orders = snapshot.data!;

        if (orders.isEmpty) {
          return const EmptyState(
            title: 'No orders yet',
            message: 'Waiting for customers to place orders.',
            icon: '📦',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: orders.length,
          itemBuilder: (context, index) {
            final order = orders[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: ExpansionTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _getStatusColor(order.status).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.receipt_rounded,
                    color: _getStatusColor(order.status),
                    size: 20,
                  ),
                ),
                title: Text(
                  'Order #${order.id.length >= 8 ? order.id.substring(0, 8).toUpperCase() : order.id.toUpperCase()}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  'Status: ${order.status.name.toUpperCase()} • Rs. ${order.totalAmount}',
                  style: const TextStyle(fontSize: 12),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _infoRow('Customer ID', order.customerId),
                        _infoRow('Restaurant ID', order.restaurantId),
                        _infoRow('Rider ID', order.riderId ?? 'Unassigned'),
                        _infoRow(
                          'Created At',
                          DateFormat(
                            'dd MMM yyyy, HH:mm',
                          ).format(order.createdAt),
                        ),
                        const SizedBox(height: 8),
                        const Divider(),
                        ...order.items.map(
                          (item) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(item.name),
                                Text('x${item.quantity}'),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          Text(value, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  Color _getStatusColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return Colors.orange;
      case OrderStatus.accepted:
        return Colors.blue;
      case OrderStatus.preparing:
        return Colors.purple;
      case OrderStatus.readyForPickup:
        return Colors.teal;
      case OrderStatus.outForDelivery:
        return Colors.indigo;
      case OrderStatus.delivered:
        return Colors.green;
      case OrderStatus.cancelled:
        return Colors.red;
    }
  }
}

// ─── SYSTEM TAB (Notifications & Logs) ───
class _SystemTab extends ConsumerStatefulWidget {
  const _SystemTab();

  @override
  ConsumerState<_SystemTab> createState() => _SystemTabState();
}

class _SystemTabState extends ConsumerState<_SystemTab> {
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final logsStream = ref.watch(adminServiceProvider).watchAdminLogs();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildNotificationPanel(),
          const SizedBox(height: 32),
          Text('Activity Logs', style: AppTextStyles.headingSmall),
          const SizedBox(height: 16),
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: logsStream,
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final logs = snapshot.data!;
              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: logs.length,
                itemBuilder: (context, index) {
                  final log = logs[index];
                  return ListTile(
                    leading: const Icon(Icons.history_rounded, size: 20),
                    title: Text(
                      log['action'] ?? '',
                      style: const TextStyle(fontSize: 13),
                    ),
                    subtitle: Text(
                      DateFormat(
                        'HH:mm:ss, dd MMM',
                      ).format((log['timestamp'] as Timestamp).toDate()),
                      style: const TextStyle(fontSize: 10),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationPanel() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Global Notification',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Title',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _bodyController,
            decoration: const InputDecoration(
              labelText: 'Message Body',
              border: OutlineInputBorder(),
            ),
            maxLines: 2,
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _sendNotification,
              icon: const Icon(Icons.send_rounded),
              label: const Text('Broadcast Notification'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.crimson,
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _sendNotification() async {
    if (_titleController.text.isEmpty || _bodyController.text.isEmpty) return;
    await ref
        .read(adminServiceProvider)
        .sendSystemNotification(_titleController.text, _bodyController.text);
    await ref
        .read(adminServiceProvider)
        .logAdminAction(
          ref.read(authServiceProvider).currentUser!.uid,
          'Sent global notification: ${_titleController.text}',
        );
    _titleController.clear();
    _bodyController.clear();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Notification broadcasted!')),
      );
    }
  }
}

// ─── Reuse existing Application Card with small adjustments ───
class _ApplicationCard extends ConsumerWidget {
  final OnboardingApplication application;
  const _ApplicationCard({required this.application});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  application.userRole == 'restaurant'
                      ? Icons.store
                      : Icons.delivery_dining,
                  color: AppColors.crimson,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        application.userName,
                        style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        application.userEmail,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                _buildActionButtons(context, ref),
              ],
            ),
            const Divider(height: 32),
            _infoRow('Business', application.restaurantName ?? 'Individual'),
            _infoRow('Role', application.userRole.toUpperCase()),
            _infoRow('Status', application.status.name.toUpperCase()),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: const TextStyle(color: Colors.grey, fontSize: 12),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.check_circle, color: Colors.green),
          onPressed: () => _approve(context, ref),
        ),
        IconButton(
          icon: const Icon(Icons.cancel, color: Colors.red),
          onPressed: () => _reject(context, ref),
        ),
      ],
    );
  }

  void _approve(BuildContext context, WidgetRef ref) async {
    final adminUid = ref.read(authServiceProvider).currentUser!.uid;
    await ref
        .read(onboardingServiceProvider)
        .approveApplication(
          applicationId: application.id,
          userId: application.userId,
          adminUid: adminUid,
        );
    await ref
        .read(adminServiceProvider)
        .logAdminAction(
          adminUid,
          'Approved application for ${application.userEmail}',
        );
  }

  void _reject(BuildContext context, WidgetRef ref) async {
    final adminUid = ref.read(authServiceProvider).currentUser!.uid;
    await ref
        .read(onboardingServiceProvider)
        .rejectApplication(
          applicationId: application.id,
          userId: application.userId,
          adminUid: adminUid,
          reason: 'Document verification failed.',
        );
    await ref
        .read(adminServiceProvider)
        .logAdminAction(
          adminUid,
          'Rejected application for ${application.userEmail}',
        );
  }
}
