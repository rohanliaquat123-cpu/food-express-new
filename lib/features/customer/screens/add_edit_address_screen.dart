import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/app_theme.dart';
import '../../../models/address_model.dart';
import '../../../services/auth_service.dart';
import '../../../services/address_service.dart';

class AddEditAddressScreen extends ConsumerStatefulWidget {
  final AddressModel? address;
  const AddEditAddressScreen({super.key, this.address});

  @override
  ConsumerState<AddEditAddressScreen> createState() => _AddEditAddressScreenState();
}

class _AddEditAddressScreenState extends ConsumerState<AddEditAddressScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _labelController;
  late TextEditingController _addressController;
  late TextEditingController _phoneController;
  bool _isDefault = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _labelController = TextEditingController(text: widget.address?.label ?? '');
    _addressController = TextEditingController(text: widget.address?.fullAddress ?? '');
    _phoneController = TextEditingController(text: widget.address?.phone ?? '');
    _isDefault = widget.address?.isDefault ?? false;
  }

  @override
  void dispose() {
    _labelController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final userId = ref.read(authStateProvider).value?.uid;
      if (userId == null) return;

      final addressService = ref.read(addressServiceProvider);
      
      final newAddress = AddressModel(
        id: widget.address?.id ?? const Uuid().v4(),
        label: _labelController.text.trim(),
        fullAddress: _addressController.text.trim(),
        phone: _phoneController.text.trim(),
        isDefault: _isDefault,
        latitude: widget.address?.latitude, // In a real app, we'd pick this from map
        longitude: widget.address?.longitude,
      );

      if (widget.address == null) {
        await addressService.addAddress(userId, newAddress);
      } else {
        await addressService.updateAddress(userId, newAddress);
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving address: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        title: Text(widget.address == null ? 'Add Address' : 'Edit Address'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('Address Label'),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                children: ['Home', 'Office', 'Other'].map((label) {
                  final isSelected = _labelController.text == label;
                  return ChoiceChip(
                    label: Text(label),
                    selected: isSelected,
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _labelController.text = label);
                      }
                    },
                    selectedColor: AppColors.crimson.withOpacity(0.1),
                    labelStyle: TextStyle(
                      color: isSelected ? AppColors.crimson : AppColors.textPrimary,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              if (_labelController.text == 'Other' || !_isCommonLabel(_labelController.text))
                TextFormField(
                  controller: _labelController,
                  decoration: const InputDecoration(
                    hintText: 'e.g. My Flat, Mom\'s House',
                    labelText: 'Custom Label',
                  ),
                  validator: (val) => val == null || val.isEmpty ? 'Required' : null,
                ),
              const SizedBox(height: 24),
              _buildSectionTitle('Address Details'),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressController,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Full Address (House #, Street, Area...)',
                  alignLabelWithHint: true,
                ),
                validator: (val) => val == null || val.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 24),
              _buildSectionTitle('Contact Number'),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  hintText: 'Phone number for delivery',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: (val) => val == null || val.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 24),
              SwitchListTile(
                title: const Text('Set as default address', style: AppTextStyles.labelBold),
                subtitle: const Text('This address will be selected by default for new orders'),
                value: _isDefault,
                activeColor: AppColors.crimson,
                onChanged: (val) => setState(() => _isDefault = val),
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton(
            onPressed: _isLoading ? null : _save,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 56),
            ),
            child: _isLoading
                ? const CircularProgressIndicator(color: Colors.white)
                : Text(widget.address == null ? 'Save Address' : 'Update Address'),
          ),
        ),
      ),
    );
  }

  bool _isCommonLabel(String label) {
    return ['Home', 'Office', 'Other', ''].contains(label);
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: AppTextStyles.labelBold.copyWith(color: AppColors.textMuted),
    );
  }
}
