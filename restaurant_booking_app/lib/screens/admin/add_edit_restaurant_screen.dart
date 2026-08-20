import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/restaurant_model.dart';
import '../../providers/restaurant_provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/app_constants.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../services/maps_service.dart';

class AddEditRestaurantScreen extends StatefulWidget {
  final RestaurantModel? restaurant;
  const AddEditRestaurantScreen({super.key, this.restaurant});

  @override
  State<AddEditRestaurantScreen> createState() =>
      _AddEditRestaurantScreenState();
}

class _AddEditRestaurantScreenState extends State<AddEditRestaurantScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _latCtrl = TextEditingController();
  final _lngCtrl = TextEditingController();
  final _mapsUrlCtrl = TextEditingController();

  List<String> _selectedCuisines = [];
  String _selectedPriceRange = '\$\$';
  List<String> _selectedTimeSlots = [];
  List<File> _newImages = [];
  List<String> _existingImages = [];
  bool _isActive = true;

  bool get _isEditing => widget.restaurant != null;
  bool get _hasLocation =>
      _latCtrl.text.isNotEmpty && _lngCtrl.text.isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      final r = widget.restaurant!;
      _nameCtrl.text = r.name;
      _descCtrl.text = r.description;
      _addressCtrl.text = r.address;
      _phoneCtrl.text = r.phone ?? '';
      _mapsUrlCtrl.text = r.googleMapsUrl ?? '';
      if (r.latitude != null) _latCtrl.text = r.latitude.toString();
      if (r.longitude != null) _lngCtrl.text = r.longitude.toString();
      _selectedCuisines = List.from(r.cuisines);
      _selectedPriceRange = r.priceRange;
      _selectedTimeSlots = List.from(r.timeSlots);
      _existingImages = List.from(r.images);
      _isActive = r.isActive;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _addressCtrl.dispose();
    _phoneCtrl.dispose();
    _latCtrl.dispose();
    _lngCtrl.dispose();
    _mapsUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final picker = ImagePicker();
    final picked = await picker.pickMultiImage(imageQuality: 80);
    if (picked.isNotEmpty) {
      setState(() => _newImages.addAll(picked.map((x) => File(x.path))));
    }
  }

  Future<void> _testLocation() async {
    final lat = double.tryParse(_latCtrl.text.trim());
    final lng = double.tryParse(_lngCtrl.text.trim());
    if (lat == null || lng == null) {
      _showSnack('Enter valid latitude and longitude first');
      return;
    }
    await MapsService.openLocation(
      latitude: lat,
      longitude: lng,
      label: _nameCtrl.text.trim().isNotEmpty
          ? _nameCtrl.text.trim()
          : 'Restaurant',
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCuisines.isEmpty) {
      _showSnack('Please select at least one cuisine type');
      return;
    }
    if (_selectedTimeSlots.isEmpty) {
      _showSnack('Please select at least one time slot');
      return;
    }

    double? lat;
    double? lng;

    if (_addressCtrl.text.trim().isNotEmpty &&
        (_latCtrl.text.isEmpty || _lngCtrl.text.isEmpty)) {

      final location = await MapsService.getCoordinatesFromAddress(
          _addressCtrl.text.trim());

      if (location != null) {
        _latCtrl.text = location.latitude.toString();
        _lngCtrl.text = location.longitude.toString();
      }
    }

    lat = double.tryParse(_latCtrl.text.trim());
    lng = double.tryParse(_lngCtrl.text.trim());



    // Build Google Maps URL from coordinates if not manually set
    String? mapsUrl = _mapsUrlCtrl.text.trim().isNotEmpty
        ? _mapsUrlCtrl.text.trim()
        : (lat != null && lng != null)
        ? MapsService.buildMapsUrl(lat, lng,
        label: _nameCtrl.text.trim())
        : (_addressCtrl.text.trim().isNotEmpty
        ? MapsService.buildAddressSearchUrl(
        _addressCtrl.text.trim())
        : null);

    final provider = context.read<RestaurantProvider>();
    final adminId = context.read<AuthProvider>().user!.uid;
    bool success;

    if (_isEditing) {
      final updated = widget.restaurant!.copyWith(
        name: _nameCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        address: _addressCtrl.text.trim(),
        cuisines: _selectedCuisines,
        priceRange: _selectedPriceRange,
        phone:
        _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
        timeSlots: _selectedTimeSlots,
        images: _existingImages,
        isActive: _isActive,
        latitude: lat,
        longitude: lng,
        googleMapsUrl: mapsUrl,
      );
      success = await provider.updateRestaurant(updated, _newImages);
    } else {
      final restaurant = RestaurantModel(
        id: '',
        adminId: adminId,
        name: _nameCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        cuisines: _selectedCuisines,
        priceRange: _selectedPriceRange,
        address: _addressCtrl.text.trim(),
        city: AppConstants.city,
        images: [],
        timeSlots: _selectedTimeSlots,
        phone:
        _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
        latitude: lat,
        longitude: lng,
        googleMapsUrl: mapsUrl,
        createdAt: DateTime.now(),
      );
      success = await provider.addRestaurant(restaurant, _newImages);
    }

    if (!mounted) return;
    if (success) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content:
        Text(_isEditing ? 'Restaurant updated!' : 'Restaurant added!'),
        backgroundColor: AppTheme.success,
        behavior: SnackBarBehavior.floating,
      ));
    } else {
      _showSnack(provider.error ?? 'Something went wrong');
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: AppTheme.error,
      behavior: SnackBarBehavior.floating,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Restaurant' : 'Add Restaurant'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Basic Info ────────────────────────────────
              AppTextField(
                controller: _nameCtrl,
                label: 'Restaurant Name',
                hint: 'e.g. The Grand Spice',
                prefixIcon: Icons.store_outlined,
                validator: (v) =>
                v == null || v.isEmpty ? 'Enter restaurant name' : null,
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _descCtrl,
                label: 'Description',
                hint: 'Tell diners about your restaurant...',
                prefixIcon: Icons.description_outlined,
                maxLines: 3,
                validator: (v) =>
                v == null || v.isEmpty ? 'Enter description' : null,
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _addressCtrl,
                label: 'Address',
                hint: 'Full address in Rajkot',
                prefixIcon: Icons.location_on_outlined,
                validator: (v) =>
                v == null || v.isEmpty ? 'Enter address' : null,
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _phoneCtrl,
                label: 'Phone (optional)',
                hint: '+91 98765 43210',
                keyboardType: TextInputType.phone,
                prefixIcon: Icons.phone_outlined,
              ),
              const SizedBox(height: 20),

              // ── Google Maps Location ──────────────────────
              _buildLocationSection(),
              const SizedBox(height: 20),

              // ── Multi-Cuisine ─────────────────────────────
              _label('Cuisine Types'),
              const SizedBox(height: 4),
              Text('Select all that apply',
                  style: GoogleFonts.dmSans(
                      color: AppTheme.textMuted, fontSize: 12)),
              const SizedBox(height: 10),
              _buildCuisineSelector(),
              const SizedBox(height: 20),

              // ── Price Range ───────────────────────────────
              _label('Price Range'),
              const SizedBox(height: 10),
              Row(
                children: AppConstants.priceRanges.map((p) {
                  final selected = _selectedPriceRange == p;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () =>
                          setState(() => _selectedPriceRange = p),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppTheme.primary
                              : AppTheme.surfaceLight,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: selected
                                  ? AppTheme.primary
                                  : AppTheme.cardBorder),
                        ),
                        child: Column(
                          children: [
                            Text(p,
                                textAlign: TextAlign.center,
                                style: GoogleFonts.dmSans(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700)),
                            Text(
                              AppConstants.priceRangeLabels[p]!,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.dmSans(
                                  color: selected
                                      ? Colors.white70
                                      : AppTheme.textMuted,
                                  fontSize: 9),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // ── Time Slots ────────────────────────────────
              _label('Available Time Slots'),
              const SizedBox(height: 4),
              Text('Select all slots you want to offer',
                  style: GoogleFonts.dmSans(
                      color: AppTheme.textMuted, fontSize: 12)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppConstants.defaultTimeSlots.map((slot) {
                  final selected = _selectedTimeSlots.contains(slot);
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        if (selected) {
                          _selectedTimeSlots.remove(slot);
                        } else {
                          _selectedTimeSlots.add(slot);
                        }
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppTheme.primary
                            : AppTheme.surfaceLight,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: selected
                                ? AppTheme.primary
                                : AppTheme.cardBorder),
                      ),
                      child: Text(slot,
                          style: GoogleFonts.dmSans(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.w400)),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // ── Photos ────────────────────────────────────
              _label('Photos'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ..._existingImages.map((url) => _imageThumb(
                    child: Image.network(url,
                        width: 90, height: 90, fit: BoxFit.cover),
                    onRemove: () =>
                        setState(() => _existingImages.remove(url)),
                  )),
                  ..._newImages.map((file) => _imageThumb(
                    child: Image.file(file,
                        width: 90, height: 90, fit: BoxFit.cover),
                    onRemove: () =>
                        setState(() => _newImages.remove(file)),
                  )),
                  GestureDetector(
                    onTap: _pickImages,
                    child: Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceLight,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.cardBorder),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_photo_alternate_outlined,
                              color: AppTheme.textMuted, size: 28),
                          SizedBox(height: 4),
                          Text('Add Photo',
                              style: TextStyle(
                                  color: AppTheme.textMuted,
                                  fontSize: 10)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              if (_isEditing) ...[
                const SizedBox(height: 20),
                Row(
                  children: [
                    Switch(
                      value: _isActive,
                      onChanged: (v) => setState(() => _isActive = v),
                      activeColor: AppTheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text('Restaurant Active',
                        style: GoogleFonts.dmSans(color: Colors.white)),
                  ],
                ),
              ],

              const SizedBox(height: 32),
              Consumer<RestaurantProvider>(
                builder: (_, provider, __) => AppButton(
                  label:
                  _isEditing ? 'Update Restaurant' : 'Add Restaurant',
                  isLoading: provider.isLoading,
                  onPressed: _save,
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  // ── Google Maps Location Section ─────────────────────────
  Widget _buildLocationSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _hasLocation
              ? AppTheme.success.withValues(alpha: 0.4)
              : AppTheme.cardBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.map_outlined,
                color: _hasLocation ? AppTheme.success : AppTheme.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Google Maps Location',
                style: GoogleFonts.dmSans(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              const Spacer(),
              if (_hasLocation)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.success.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                        color: AppTheme.success.withValues(alpha: 0.3)),
                  ),
                  child: Text('Set ✓',
                      style: GoogleFonts.dmSans(
                          color: AppTheme.success,
                          fontSize: 11,
                          fontWeight: FontWeight.w600)),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Customers will be able to open your restaurant in Google Maps directly from the app.',
            style: GoogleFonts.dmSans(
                color: AppTheme.textMuted, fontSize: 12, height: 1.4),
          ),
          const SizedBox(height: 16),

          // How to get coordinates hint


          const SizedBox(height: 12),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () async {

                if (_addressCtrl.text.trim().isEmpty) {
                  _showSnack("Please enter address first");
                  return;
                }

                final location =
                await MapsService.getCoordinatesFromAddress(
                    _addressCtrl.text.trim());

                if (location == null) {
                  _showSnack("Address not found");
                  return;
                }

                setState(() {
                  _latCtrl.text = location.latitude.toString();
                  _lngCtrl.text = location.longitude.toString();
                });

                _showSnack("Coordinates loaded successfully");

              },
              icon: const Icon(Icons.location_searching),
              label: const Text("Get Coordinates"),
            ),
          ),


          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color: AppTheme.primary.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline,
                    color: AppTheme.primary, size: 14),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'To get coordinates: Open Google Maps → Long press your restaurant location → Copy the lat,lng shown at the top.',
                    style: GoogleFonts.dmSans(
                        color: AppTheme.textSecondary,
                        fontSize: 11,
                        height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Lat / Lng fields
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _latCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                      decimal: true, signed: true),
                  style: GoogleFonts.dmSans(color: Colors.white),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Latitude',
                    hintText: '23.0225',
                    labelStyle: GoogleFonts.dmSans(
                        color: AppTheme.textMuted, fontSize: 13),
                    hintStyle: GoogleFonts.dmSans(
                        color: AppTheme.textMuted, fontSize: 13),
                    filled: true,
                    fillColor: AppTheme.surfaceLight,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                      const BorderSide(color: AppTheme.cardBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                      const BorderSide(color: AppTheme.cardBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                          color: AppTheme.primary, width: 2),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _lngCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                      decimal: true, signed: true),
                  style: GoogleFonts.dmSans(color: Colors.white),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Longitude',
                    hintText: '72.5714',
                    labelStyle: GoogleFonts.dmSans(
                        color: AppTheme.textMuted, fontSize: 13),
                    hintStyle: GoogleFonts.dmSans(
                        color: AppTheme.textMuted, fontSize: 13),
                    filled: true,
                    fillColor: AppTheme.surfaceLight,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                      const BorderSide(color: AppTheme.cardBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                      const BorderSide(color: AppTheme.cardBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                          color: AppTheme.primary, width: 2),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Optional: custom maps URL override
          TextFormField(
            controller: _mapsUrlCtrl,
            style: GoogleFonts.dmSans(color: Colors.white, fontSize: 13),
            decoration: InputDecoration(
              labelText: 'Custom Google Maps Link (optional)',
              hintText: 'https://maps.app.goo.gl/...',
              labelStyle: GoogleFonts.dmSans(
                  color: AppTheme.textMuted, fontSize: 13),
              hintStyle: GoogleFonts.dmSans(
                  color: AppTheme.textMuted, fontSize: 12),
              filled: true,
              fillColor: AppTheme.surfaceLight,
              prefixIcon: const Icon(Icons.link,
                  color: AppTheme.textMuted, size: 18),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppTheme.cardBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppTheme.cardBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide:
                const BorderSide(color: AppTheme.primary, width: 2),
              ),
              contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            ),
          ),
          const SizedBox(height: 12),

          // Test location button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _testLocation,
              icon: const Icon(Icons.open_in_new, size: 16),
              label: Text('Test — Open in Google Maps',
                  style: GoogleFonts.dmSans(fontWeight: FontWeight.w600)),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primary,
                side: const BorderSide(color: AppTheme.primary),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Multi-Cuisine Selector ────────────────────────────────
  Widget _buildCuisineSelector() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_selectedCuisines.isNotEmpty) ...[
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _selectedCuisines
                  .map((c) => Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(c,
                        style: GoogleFonts.dmSans(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => setState(
                              () => _selectedCuisines.remove(c)),
                      child: const Icon(Icons.close,
                          color: Colors.white, size: 14),
                    ),
                  ],
                ),
              ))
                  .toList(),
            ),
            const SizedBox(height: 12),
            const Divider(color: AppTheme.cardBorder, height: 1),
            const SizedBox(height: 12),
          ],
          Text('Available cuisines:',
              style: GoogleFonts.dmSans(
                  color: AppTheme.textMuted, fontSize: 11)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: AppConstants.cuisineTypes
                .where((c) => !_selectedCuisines.contains(c))
                .map((c) => GestureDetector(
              onTap: () =>
                  setState(() => _selectedCuisines.add(c)),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceLight,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.cardBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.add,
                        color: AppTheme.textMuted, size: 14),
                    const SizedBox(width: 4),
                    Text(c,
                        style: GoogleFonts.dmSans(
                            color: AppTheme.textSecondary,
                            fontSize: 12)),
                  ],
                ),
              ),
            ))
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _imageThumb(
      {required Widget child, required VoidCallback onRemove}) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(width: 90, height: 90, child: child),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                  color: AppTheme.error, shape: BoxShape.circle),
              child:
              const Icon(Icons.close, color: Colors.white, size: 12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _label(String text) => Text(text,
      style: GoogleFonts.dmSans(
          color: AppTheme.textSecondary,
          fontSize: 14,
          fontWeight: FontWeight.w600));
}
