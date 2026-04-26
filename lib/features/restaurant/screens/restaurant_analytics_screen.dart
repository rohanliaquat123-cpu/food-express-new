import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/order_service.dart';
import '../../../core/app_theme.dart';

class RestaurantAnalyticsScreen extends ConsumerWidget {
  final String restaurantId;

  const RestaurantAnalyticsScreen({super.key, required this.restaurantId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        title: const Text('Earnings & Reports'),
        backgroundColor: AppColors.crimson,
        foregroundColor: AppColors.white,
        elevation: 0,
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: ref.read(orderServiceProvider).getRestaurantAnalytics(restaurantId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.crimson));
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final data = snapshot.data!;
          final totalEarnings = data['totalEarnings'] as double;
          final totalOrders = data['totalOrders'] as int;
          final avgOrderValue = totalOrders > 0 ? totalEarnings / totalOrders : 0.0;
          final topItems = data['topItems'] as List<Map<String, dynamic>>? ?? [];

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: const BoxDecoration(
                    color: AppColors.crimson,
                    borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Total Revenue',
                        style: TextStyle(color: Colors.white70, fontSize: 16),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Rs. ${totalEarnings.toStringAsFixed(0)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 42,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildMiniStat('Orders', totalOrders.toString()),
                          _buildMiniStat('Avg. Value', 'Rs. ${avgOrderValue.toStringAsFixed(0)}'),
                          _buildMiniStat('Growth', '+12%'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(24),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    Text('Performance Metrics', style: AppTextStyles.headingSmall),
                    const SizedBox(height: 16),
                    _buildMetricCard(
                      'Success Rate',
                      '98.5%',
                      Icons.trending_up,
                      Colors.green,
                    ),
                    const SizedBox(height: 12),
                    _buildMetricCard(
                      'Avg. Prep Time',
                      '22 mins',
                      Icons.timer_outlined,
                      Colors.blue,
                    ),
                    const SizedBox(height: 32),
                    Text('Top Selling Items', style: AppTextStyles.headingSmall),
                    const SizedBox(height: 16),
                    if (topItems.isEmpty)
                      const Center(child: Text('No data available', style: TextStyle(color: Colors.grey)))
                    else
                      ...topItems.map((item) => _buildTopItemRow(item)),
                    const SizedBox(height: 32),
                    _buildExportButton(),
                  ]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMiniStat(String label, String value) {
    return Column(
      children: [
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }

  Widget _buildMetricCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 16)),
          ),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        ],
      ),
    );
  }

  Widget _buildTopItemRow(Map<String, dynamic> item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.fastfood, color: Colors.grey),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item['name'] ?? 'Unknown Item', style: const TextStyle(fontWeight: FontWeight.bold)),
                Text('${item['count']} orders', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
              ],
            ),
          ),
          Text(
            'Rs. ${item['revenue']?.toStringAsFixed(0)}',
            style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.success),
          ),
        ],
      ),
    );
  }

  Widget _buildExportButton() {
    return ElevatedButton.icon(
      onPressed: () {},
      icon: const Icon(Icons.file_download_outlined),
      label: const Text('Download Monthly Report'),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.crimson,
        side: const BorderSide(color: AppColors.crimson),
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 0,
      ),
    );
  }
}
