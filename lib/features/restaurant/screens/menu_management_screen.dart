import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/menu_item_model.dart';
import '../../../models/restaurant_model.dart';
import '../../../services/restaurant_service.dart';
import '../../../core/app_theme.dart';

class MenuManagementScreen extends ConsumerStatefulWidget {
  final String restaurantId;

  const MenuManagementScreen({super.key, required this.restaurantId});

  @override
  ConsumerState<MenuManagementScreen> createState() => _MenuManagementScreenState();
}

class _MenuManagementScreenState extends ConsumerState<MenuManagementScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final menuItemsAsync = ref.watch(menuItemsProvider(widget.restaurantId));
    final restaurantAsync = ref.watch(myRestaurantProvider);

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        title: const Text('Menu Management'),
        backgroundColor: AppColors.crimson,
        foregroundColor: AppColors.white,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.white,
          labelColor: AppColors.white,
          unselectedLabelColor: AppColors.white.withValues(alpha: 0.7),
          tabs: const [
            Tab(text: 'Items'),
            Tab(text: 'Categories'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildItemsTab(menuItemsAsync, restaurantAsync),
          _buildCategoriesTab(restaurantAsync),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          if (_tabController.index == 0) {
            final restaurant = restaurantAsync.value;
            if (restaurant != null) {
              _showAddEditItemDialog(context, ref, restaurant.categories);
            }
          } else {
            _showAddCategoryDialog(context);
          }
        },
        backgroundColor: AppColors.crimson,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildItemsTab(AsyncValue<List<MenuItem>> menuItemsAsync, AsyncValue<Restaurant?> restaurantAsync) {
    return menuItemsAsync.when(
      data: (items) {
        if (items.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.restaurant_menu, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text('Your menu is empty.', style: TextStyle(color: Colors.grey)),
              ],
            ),
          );
        }

        final restaurant = restaurantAsync.value;
        final categories = restaurant?.categories ?? ['Main'];

        // Group items by category
        final groupedItems = <String, List<MenuItem>>{};
        for (var item in items) {
          groupedItems.putIfAbsent(item.category, () => []).add(item);
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: categories.where((c) => groupedItems.containsKey(c) || items.any((i) => i.category == c)).map((category) {
            final categoryItems = groupedItems[category] ?? [];
            if (categoryItems.isEmpty) return const SizedBox.shrink();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                  child: Text(
                    category.toUpperCase(),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold, 
                      color: AppColors.crimson, 
                      letterSpacing: 1.2,
                      fontSize: 14,
                    ),
                  ),
                ),
                ...categoryItems.map((item) => Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: InkWell(
                    onTap: () => _showAddEditItemDialog(context, ref, categories, item: item),
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: item.imageUrl != null 
                              ? Image.network(
                                  item.imageUrl!, 
                                  width: 80, 
                                  height: 80, 
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => _placeholderImage(),
                                )
                              : _placeholderImage(),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.name, 
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  item.description, 
                                  maxLines: 2, 
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Rs. ${item.price.toStringAsFixed(0)}', 
                                  style: const TextStyle(
                                    color: AppColors.crimson, 
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            children: [
                              Switch(
                                value: item.isAvailable,
                                activeThumbColor: AppColors.success,
                                onChanged: (val) {
                                  ref.read(restaurantServiceProvider).updateMenuItem(item.id, {'isAvailable': val});
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, size: 20, color: Colors.grey),
                                onPressed: () => _showAddEditItemDialog(context, ref, categories, item: item),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                )),
              ],
            );
          }).toList(),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }

  Widget _buildCategoriesTab(AsyncValue<Restaurant?> restaurantAsync) {
    return restaurantAsync.when(
      data: (restaurant) {
        if (restaurant == null) return const SizedBox.shrink();
        final categories = restaurant.categories;

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: categories.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final category = categories[index];
            return Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                title: Text(category, style: const TextStyle(fontWeight: FontWeight.w600)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      onPressed: () => _showEditCategoryDialog(category),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 20, color: Colors.red),
                      onPressed: () => _confirmDeleteCategory(category),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }

  Widget _placeholderImage() {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        color: AppColors.crimson.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(Icons.fastfood, color: AppColors.crimson, size: 32),
    );
  }

  void _showAddEditItemDialog(BuildContext context, WidgetRef ref, List<String> categories, {MenuItem? item}) {
    final nameCtrl = TextEditingController(text: item?.name);
    final descCtrl = TextEditingController(text: item?.description);
    final priceCtrl = TextEditingController(text: item?.price.toString());
    final imageCtrl = TextEditingController(text: item?.imageUrl);
    final allergensCtrl = TextEditingController(text: item?.allergens.join(', '));
    String selectedCategory = item?.category ?? (categories.isNotEmpty ? categories.first : 'Main');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
          left: 20,
          right: 20,
          top: 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item == null ? 'Add New Item' : 'Edit Item',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: nameCtrl, 
                decoration: InputDecoration(
                  labelText: 'Item Name',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descCtrl, 
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: priceCtrl, 
                      decoration: InputDecoration(
                        labelText: 'Price (Rs.)',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: selectedCategory,
                      decoration: InputDecoration(
                        labelText: 'Category',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                      onChanged: (val) {
                        if (val != null) selectedCategory = val;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: imageCtrl, 
                decoration: InputDecoration(
                  labelText: 'Image URL',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  suffixIcon: const Icon(Icons.image_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: allergensCtrl, 
                decoration: InputDecoration(
                  labelText: 'Allergens (comma separated)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  helperText: 'e.g. Nuts, Dairy, Gluten',
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  if (item != null)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          await ref.read(restaurantServiceProvider).deleteMenuItem(item.id);
                          if (context.mounted) Navigator.pop(ctx);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('Delete'),
                      ),
                    ),
                  if (item != null) const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () async {
                        final newItem = MenuItem(
                          id: item?.id ?? '',
                          restaurantId: widget.restaurantId,
                          name: nameCtrl.text.trim(),
                          description: descCtrl.text.trim(),
                          price: double.tryParse(priceCtrl.text) ?? 0.0,
                          category: selectedCategory,
                          imageUrl: imageCtrl.text.trim().isEmpty ? null : imageCtrl.text.trim(),
                          allergens: allergensCtrl.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
                          isAvailable: item?.isAvailable ?? true,
                        );

                        if (item == null) {
                          await ref.read(restaurantServiceProvider).addMenuItem(newItem);
                        } else {
                          await ref.read(restaurantServiceProvider).updateMenuItem(item.id, newItem.toMap());
                        }
                        if (context.mounted) Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.crimson,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(item == null ? 'Add Item' : 'Update Item'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddCategoryDialog(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Category'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'e.g. Desserts'),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (ctrl.text.trim().isNotEmpty) {
                await ref.read(restaurantServiceProvider).addCategory(widget.restaurantId, ctrl.text.trim());
                if (context.mounted) Navigator.pop(ctx);
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.crimson),
            child: const Text('Add', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showEditCategoryDialog(String oldCategory) {
    final ctrl = TextEditingController(text: oldCategory);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Category'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'Category Name'),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (ctrl.text.trim().isNotEmpty && ctrl.text.trim() != oldCategory) {
                final restaurant = ref.read(myRestaurantProvider).value;
                if (restaurant != null) {
                  final newCategories = restaurant.categories.map((c) => c == oldCategory ? ctrl.text.trim() : c).toList();
                  await ref.read(restaurantServiceProvider).updateCategories(widget.restaurantId, newCategories);
                }
                if (context.mounted) Navigator.pop(ctx);
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.crimson),
            child: const Text('Update', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteCategory(String category) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Category?'),
        content: Text('Are you sure you want to delete "$category"? Items in this category will remain but their category label will stay the same.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              await ref.read(restaurantServiceProvider).removeCategory(widget.restaurantId, category);
              if (context.mounted) Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
