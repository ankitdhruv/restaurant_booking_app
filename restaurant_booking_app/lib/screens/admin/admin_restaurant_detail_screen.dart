import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/restaurant_model.dart';
import '../../models/table_model.dart';
import '../../providers/restaurant_provider.dart';
import '../../providers/booking_provider.dart';
import '../../utils/app_theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import 'add_edit_restaurant_screen.dart';

class AdminRestaurantDetailScreen extends StatefulWidget {
  final String restaurantId;
  const AdminRestaurantDetailScreen({super.key, required this.restaurantId});

  @override
  State<AdminRestaurantDetailScreen> createState() =>
      _AdminRestaurantDetailScreenState();
}

class _AdminRestaurantDetailScreenState
    extends State<AdminRestaurantDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<RestaurantProvider>();
      provider.resetTableState();
      provider.selectRestaurant(widget.restaurantId);
      provider.listenToTables(widget.restaurantId);
      context
          .read<BookingProvider>()
          .listenToRestaurantBookings(widget.restaurantId);
    });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<RestaurantProvider>(
      builder: (_, provider, __) {
        final restaurant = provider.selectedRestaurant;
        if (restaurant == null) {
          return const Scaffold(
            backgroundColor: AppTheme.background,
            body: Center(
                child: CircularProgressIndicator(color: AppTheme.primary)),
          );
        }
        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: AppBar(
            title: Text(restaurant.name),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        AddEditRestaurantScreen(restaurant: restaurant),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: AppTheme.error),
                onPressed: () => _showDeleteDialog(context, restaurant),
              ),
            ],
            bottom: TabBar(
              controller: _tabCtrl,
              labelColor: AppTheme.primary,
              unselectedLabelColor: AppTheme.textMuted,
              indicatorColor: AppTheme.primary,
              tabs: const [
                Tab(text: 'Tables'),
                Tab(text: 'Info'),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabCtrl,
            children: [
              _TablesTab(restaurant: restaurant),
              _InfoTab(restaurant: restaurant),
            ],
          ),
        );
      },
    );
  }

  void _showDeleteDialog(BuildContext context, RestaurantModel r) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Delete Restaurant?',
            style: GoogleFonts.dmSans(
                color: Colors.white, fontWeight: FontWeight.w700)),
        content: Text(
          'This will deactivate "${r.name}". All pending bookings will remain.',
          style: GoogleFonts.dmSans(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await context.read<RestaurantProvider>().deleteRestaurant(r.id);
              if (context.mounted) Navigator.pop(context);
            },
            child: Text('Delete',
                style: GoogleFonts.dmSans(
                    color: AppTheme.error, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

// ─── Tables Tab ────────────────────────────────────────

class _TablesTab extends StatelessWidget {
  final RestaurantModel restaurant;
  const _TablesTab({required this.restaurant});

  @override
  Widget build(BuildContext context) {
    return Consumer<RestaurantProvider>(
      builder: (_, provider, __) {
        final tables = provider.tables;
        return Column(
          children: [
            Expanded(
              child: tables.isEmpty
                  ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.table_restaurant,
                        color: AppTheme.textMuted, size: 60),
                    const SizedBox(height: 16),
                    Text('No tables added',
                        style: GoogleFonts.dmSans(
                            color: AppTheme.textMuted)),
                  ],
                ),
              )
                  : ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: tables.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) =>
                    _TableItem(table: tables[i], provider: provider),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
              child: ElevatedButton.icon(
                onPressed: () =>
                    _showAddTableDialog(context, restaurant.id, provider),
                icon: const Icon(Icons.add),
                label: const Text('Add Table'),
                style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50)),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showAddTableDialog(BuildContext context, String restaurantId,
      RestaurantProvider provider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _AddTableSheet(
          restaurantId: restaurantId, provider: provider),
    );
  }
}

class _TableItem extends StatelessWidget {
  final TableModel table;
  final RestaurantProvider provider;
  const _TableItem({required this.table, required this.provider});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppTheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.table_restaurant,
                color: AppTheme.primary, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Table ${table.tableNumber}',
                    style: GoogleFonts.dmSans(
                        color: Colors.white, fontWeight: FontWeight.w600)),
                Text('${table.tableType} • ${table.capacity} seats',
                    style: GoogleFonts.dmSans(
                        color: AppTheme.textMuted, fontSize: 12)),
                if (table.description != null)
                  Text(table.description!,
                      style: GoogleFonts.dmSans(
                          color: AppTheme.textMuted, fontSize: 11)),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline,
                color: AppTheme.error, size: 20),
            onPressed: () async {
              await provider.deleteTable(table.id);
            },
          ),
        ],
      ),
    );
  }
}

class _AddTableSheet extends StatefulWidget {
  final String restaurantId;
  final RestaurantProvider provider;
  const _AddTableSheet(
      {required this.restaurantId, required this.provider});

  @override
  State<_AddTableSheet> createState() => _AddTableSheetState();
}

class _AddTableSheetState extends State<_AddTableSheet> {
  final _numberCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  int _capacity = 2;
  String _type = 'Indoor';
  bool _saving = false;

  @override
  void dispose() {
    _numberCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    if (_numberCtrl.text.trim().isEmpty) return;
    setState(() => _saving = true);

    final table = TableModel(
      id: '',
      restaurantId: widget.restaurantId,
      tableNumber: _numberCtrl.text.trim(),
      capacity: _capacity,
      tableType: _type,
      description:
      _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
      createdAt: DateTime.now(),
    );

    await widget.provider.addTable(table);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        left: 24,
        right: 24,
        top: 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Add Table',
              style: GoogleFonts.dmSans(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          AppTextField(
            controller: _numberCtrl,
            label: 'Table Number / Name',
            hint: 'e.g. T1, Table 5, Rooftop 1',
            prefixIcon: Icons.table_restaurant,
          ),
          const SizedBox(height: 14),
          Text('Capacity', style: GoogleFonts.dmSans(color: AppTheme.textSecondary, fontSize: 14)),
          const SizedBox(height: 8),
          Row(
            children: List.generate(8, (i) {
              final cap = i + 1;
              final sel = _capacity == cap;
              return GestureDetector(
                onTap: () => setState(() => _capacity = cap),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.only(right: 8),
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: sel ? AppTheme.primary : AppTheme.surfaceLight,
                    shape: BoxShape.circle,
                    border: Border.all(color: sel ? AppTheme.primary : AppTheme.cardBorder),
                  ),
                  child: Center(
                    child: Text('$cap',
                        style: GoogleFonts.dmSans(
                            color: Colors.white,
                            fontWeight: sel ? FontWeight.w700 : FontWeight.w400)),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 14),
          Text('Table Type', style: GoogleFonts.dmSans(color: AppTheme.textSecondary, fontSize: 14)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: TableModel.tableTypes.map((t) {
              final sel = _type == t;
              return GestureDetector(
                onTap: () => setState(() => _type = t),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: sel ? AppTheme.primary : AppTheme.surfaceLight,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: sel ? AppTheme.primary : AppTheme.cardBorder),
                  ),
                  child: Text(t, style: GoogleFonts.dmSans(color: Colors.white, fontSize: 13)),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          AppTextField(
            controller: _descCtrl,
            label: 'Description (optional)',
            hint: 'e.g. Near window, best view',
            prefixIcon: Icons.info_outline,
          ),
          const SizedBox(height: 20),
          AppButton(
            label: 'Add Table',
            isLoading: _saving,
            onPressed: _add,
          ),
        ],
      ),
    );
  }
}

// ─── Info Tab ────────────────────────────────────────

class _InfoTab extends StatelessWidget {
  final RestaurantModel restaurant;
  const _InfoTab({required this.restaurant});

  @override
  Widget build(BuildContext context) {
    final r = restaurant;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _row('Name', r.name),
        _row('Cuisine', r.cuisine),
        _row('Price Range', r.priceRange),
        _row('Address', r.address),
        if (r.phone != null) _row('Phone', r.phone!),
        _row('City', r.city),
        _row('Status', r.isActive ? 'Active' : 'Inactive'),
        _row('Tables', 'See Tables tab'),
        const SizedBox(height: 16),
        Text('Time Slots',
            style: GoogleFonts.dmSans(
                color: AppTheme.textSecondary, fontSize: 13)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: r.timeSlots
              .map((s) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.primary.withOpacity(0.3)),
            ),
            child: Text(s,
                style: GoogleFonts.dmSans(color: AppTheme.primary, fontSize: 12)),
          ))
              .toList(),
        ),
        const SizedBox(height: 16),
        Text('Description',
            style: GoogleFonts.dmSans(
                color: AppTheme.textSecondary, fontSize: 13)),
        const SizedBox(height: 4),
        Text(r.description,
            style: GoogleFonts.dmSans(
                color: Colors.white, fontSize: 14, height: 1.5)),
      ],
    );
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(label,
              style: GoogleFonts.dmSans(
                  color: AppTheme.textMuted, fontSize: 13)),
        ),
        Expanded(
          child: Text(value,
              style: GoogleFonts.dmSans(color: Colors.white, fontSize: 13)),
        ),
      ],
    ),
  );
}
