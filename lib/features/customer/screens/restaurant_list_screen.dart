import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/app_theme.dart';
import '../../../models/restaurant_model.dart';
import '../../../services/restaurant_service.dart';
import 'restaurant_detail_screen.dart';

class RestaurantListScreen extends ConsumerStatefulWidget {
  final String? filterCuisine;
  const RestaurantListScreen({super.key, this.filterCuisine});

  @override
  ConsumerState<RestaurantListScreen> createState() =>
      _RestaurantListScreenState();
}

class _RestaurantListScreenState
    extends ConsumerState<RestaurantListScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedCuisine;
  double _minRating = 0.0;
  String _sortBy = 'rating'; // 'rating' | 'deliveryTime' | 'deliveryFee'

  final List<String> _cuisines = [
    'All', 'Burgers', 'Pizza', 'Pakistani', 'Chinese', 'Drinks', 'Desserts'
  ];

  @override
  void initState() {
    super.initState();
    _selectedCuisine = widget.filterCuisine;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Restaurant> _applyFilters(List<Restaurant> restaurants) {
    var filtered = restaurants.where((r) {
      final matchesSearch = _searchQuery.isEmpty ||
          r.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          r.cuisineType.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesCuisine = _selectedCuisine == null ||
          _selectedCuisine == 'All' ||
          r.cuisineType.toLowerCase() ==
              _selectedCuisine!.toLowerCase();
      final matchesRating = r.rating >= _minRating;
      return matchesSearch && matchesCuisine && matchesRating;
    }).toList();

    switch (_sortBy) {
      case 'rating':
        filtered.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case 'deliveryTime':
        filtered.sort(
            (a, b) => a.deliveryTimeMinutes.compareTo(b.deliveryTimeMinutes));
        break;
      case 'deliveryFee':
        filtered.sort((a, b) => a.deliveryFee.compareTo(b.deliveryFee));
        break;
    }
    return filtered;
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FilterSheet(
        initialRating: _minRating,
        initialSort: _sortBy,
        onApply: (rating, sort) {
          setState(() {
            _minRating = rating;
            _sortBy = sort;
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final restaurantsAsync = ref.watch(restaurantsStreamProvider);

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        title: const Text('Browse Restaurants'),
        backgroundColor: AppColors.crimson,
        foregroundColor: AppColors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            onPressed: _showFilterSheet,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Container(
            color: AppColors.crimson,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _searchQuery = v),
              style: const TextStyle(
                  color: AppColors.textPrimary, fontFamily: 'Poppins'),
              decoration: InputDecoration(
                hintText: 'Search restaurants, cuisines...',
                prefixIcon:
                    const Icon(Icons.search, color: AppColors.textMuted),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear,
                            color: AppColors.textMuted),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppColors.white,
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // Cuisine filter chips
          Container(
            height: 50,
            color: AppColors.white,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              separatorBuilder: (ctx, idx) => const SizedBox(width: 8),
              itemCount: _cuisines.length,
              itemBuilder: (context, i) {
                final cuisine = _cuisines[i];
                final isSelected = cuisine == 'All'
                    ? _selectedCuisine == null || _selectedCuisine == 'All'
                    : _selectedCuisine == cuisine;
                return FilterChip(
                  label: Text(cuisine),
                  selected: isSelected,
                  onSelected: (_) => setState(() {
                    _selectedCuisine = cuisine == 'All' ? null : cuisine;
                  }),
                  selectedColor: AppColors.crimson,
                  labelStyle: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color:
                        isSelected ? AppColors.white : AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                  side: BorderSide.none,
                  backgroundColor: AppColors.blush,
                  checkmarkColor: AppColors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                );
              },
            ),
          ),

          const Divider(height: 1),

          // Sort info row
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              children: [
                restaurantsAsync.when(
                  data: (r) {
                    final count = _applyFilters(r).length;
                    return Text('$count restaurants',
                        style: AppTextStyles.bodySmall
                            .copyWith(fontWeight: FontWeight.w600));
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (e, s) => const SizedBox.shrink(),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: _showFilterSheet,
                  child: Row(
                    children: [
                      Icon(Icons.sort, size: 16, color: AppColors.crimson),
                      const SizedBox(width: 4),
                      Text(
                        _sortBy == 'rating'
                            ? 'Top rated'
                            : _sortBy == 'deliveryTime'
                                ? 'Fastest'
                                : 'Cheapest delivery',
                        style: AppTextStyles.bodySmall
                            .copyWith(color: AppColors.crimson),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Restaurant list
          Expanded(
            child: restaurantsAsync.when(
              data: (restaurants) {
                final filtered = _applyFilters(restaurants);
                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('😕',
                            style: TextStyle(fontSize: 48)),
                        const SizedBox(height: 16),
                        Text('No restaurants found',
                            style: AppTextStyles.headingSmall),
                        const SizedBox(height: 8),
                        Text('Try different filters',
                            style: AppTextStyles.bodySmall),
                      ],
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  separatorBuilder: (ctx, idx) =>
                      const SizedBox(height: 14),
                  itemCount: filtered.length,
                  itemBuilder: (context, i) =>
                      _RestaurantListTile(restaurant: filtered[i]),
                );
              },
              loading: () => const Center(
                  child: CircularProgressIndicator(
                      color: AppColors.crimson)),
              error: (e, s) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Restaurant List Tile ─────────────────────────────────────────

class _RestaurantListTile extends StatelessWidget {
  final Restaurant restaurant;
  const _RestaurantListTile({required this.restaurant});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RestaurantDetailScreen(restaurant: restaurant),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.crimson.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            // Logo
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.blush,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(_cuisineEmoji(restaurant.cuisineType),
                    style: const TextStyle(fontSize: 36)),
              ),
            ),
            const SizedBox(width: 14),
            // Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(restaurant.name,
                            style: AppTextStyles.headingSmall,
                            overflow: TextOverflow.ellipsis),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.crimson,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star,
                                color: AppColors.star, size: 12),
                            const SizedBox(width: 3),
                            Text(restaurant.rating.toStringAsFixed(1),
                                style: const TextStyle(
                                    color: AppColors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    fontFamily: 'Poppins')),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(restaurant.cuisineType,
                      style: AppTextStyles.bodySmall
                          .copyWith(color: AppColors.crimson)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      _infoChip(Icons.access_time,
                          '${restaurant.deliveryTimeMinutes} min'),
                      const SizedBox(width: 10),
                      _infoChip(
                        Icons.delivery_dining,
                        restaurant.deliveryFee == 0
                            ? 'Free'
                            : 'Rs. ${restaurant.deliveryFee.toStringAsFixed(0)}',
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: restaurant.isOpen
                              ? AppColors.success.withValues(alpha: 0.12)
                              : Colors.grey.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          restaurant.isOpen ? 'Open' : 'Closed',
                          style: TextStyle(
                              color: restaurant.isOpen
                                  ? AppColors.success
                                  : Colors.grey,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Poppins'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoChip(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppColors.textMuted),
        const SizedBox(width: 3),
        Text(label, style: AppTextStyles.bodySmall),
      ],
    );
  }

  String _cuisineEmoji(String cuisine) {
    switch (cuisine.toLowerCase()) {
      case 'burgers': return '🍔';
      case 'pizza': return '🍕';
      case 'pakistani': return '🍛';
      case 'chinese': return '🥡';
      default: return '🍽️';
    }
  }
}

// ─── Filter Bottom Sheet ──────────────────────────────────────────

class _FilterSheet extends StatefulWidget {
  final double initialRating;
  final String initialSort;
  final void Function(double rating, String sort) onApply;

  const _FilterSheet({
    required this.initialRating,
    required this.initialSort,
    required this.onApply,
  });

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late double _rating;
  late String _sort;

  @override
  void initState() {
    super.initState();
    _rating = widget.initialRating;
    _sort = widget.initialSort;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text('Filters', style: AppTextStyles.headingMedium),
          const SizedBox(height: 20),

          Text('Minimum Rating', style: AppTextStyles.labelBold),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.star, color: AppColors.star, size: 18),
              Expanded(
                child: Slider(
                  value: _rating,
                  min: 0,
                  max: 5,
                  divisions: 10,
                  activeColor: AppColors.crimson,
                  label: _rating.toStringAsFixed(1),
                  onChanged: (v) => setState(() => _rating = v),
                ),
              ),
              Text(_rating.toStringAsFixed(1),
                  style: AppTextStyles.labelBold),
            ],
          ),
          const SizedBox(height: 16),

          Text('Sort By', style: AppTextStyles.labelBold),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              _sortChip('Top Rated', 'rating'),
              _sortChip('Fastest Delivery', 'deliveryTime'),
              _sortChip('Lowest Fee', 'deliveryFee'),
            ],
          ),
          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                widget.onApply(_rating, _sort);
                Navigator.pop(context);
              },
              child: const Text('Apply Filters'),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _sortChip(String label, String value) {
    final selected = _sort == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _sort = value),
      selectedColor: AppColors.crimson,
      labelStyle: TextStyle(
        fontFamily: 'Poppins',
        fontSize: 12,
        color: selected ? AppColors.white : AppColors.textSecondary,
        fontWeight: FontWeight.w500,
      ),
      backgroundColor: AppColors.blush,
      side: BorderSide.none,
    );
  }
}
