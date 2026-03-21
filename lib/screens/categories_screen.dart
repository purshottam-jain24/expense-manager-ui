import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
import '../utils/constants.dart';
import 'dart:convert';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  List<Map<String, dynamic>> _customCategories = [];
  bool _isLoading = true;

  static const _storageKey = 'custom_categories';

  // Icons to pick from
  static const List<IconData> _availableIcons = [
    Icons.restaurant_rounded,
    Icons.shopping_bag_rounded,
    Icons.directions_car_rounded,
    Icons.movie_rounded,
    Icons.receipt_long_rounded,
    Icons.medical_services_rounded,
    Icons.school_rounded,
    Icons.local_grocery_store_rounded,
    Icons.home_rounded,
    Icons.work_rounded,
    Icons.trending_up_rounded,
    Icons.swap_horiz_rounded,
    Icons.atm_rounded,
    Icons.credit_card_rounded,
    Icons.phone_android_rounded,
    Icons.security_rounded,
    Icons.card_giftcard_rounded,
    Icons.pets_rounded,
    Icons.fitness_center_rounded,
    Icons.flight_rounded,
    Icons.local_cafe_rounded,
    Icons.local_gas_station_rounded,
    Icons.local_hospital_rounded,
    Icons.local_laundry_service_rounded,
    Icons.local_parking_rounded,
    Icons.local_pharmacy_rounded,
    Icons.music_note_rounded,
    Icons.sports_esports_rounded,
    Icons.checkroom_rounded,
    Icons.child_care_rounded,
    Icons.cleaning_services_rounded,
    Icons.construction_rounded,
    Icons.delivery_dining_rounded,
    Icons.eco_rounded,
    Icons.electric_bolt_rounded,
    Icons.handyman_rounded,
    Icons.laptop_rounded,
    Icons.palette_rounded,
    Icons.savings_rounded,
    Icons.volunteer_activism_rounded,
  ];

  // Colors to pick from
  static const List<Color> _availableColors = [
    Color(0xFFFF6B6B),
    Color(0xFF6C63FF),
    Color(0xFF00D2FF),
    Color(0xFFFFAB40),
    Color(0xFF00E676),
    Color(0xFFFF4081),
    Color(0xFF448AFF),
    Color(0xFF69F0AE),
    Color(0xFFCE93D8),
    Color(0xFF8C9EFF),
    Color(0xFFFFD54F),
    Color(0xFFEF5350),
    Color(0xFF26C6DA),
    Color(0xFF7E57C2),
    Color(0xFFFF8A80),
    Color(0xFF90A4AE),
    Color(0xFFE040FB),
    Color(0xFF00BFA5),
    Color(0xFFFF6E40),
    Color(0xFF76FF03),
  ];

  @override
  void initState() {
    super.initState();
    _loadCustomCategories();
  }

  Future<void> _loadCustomCategories() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_storageKey);
    if (data != null) {
      final list = jsonDecode(data) as List;
      _customCategories = list.cast<Map<String, dynamic>>();
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _saveCustomCategories() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_customCategories));
  }

  List<_CategoryItem> get _allCategories {
    final items = <_CategoryItem>[];

    // Default categories
    for (final cat in AppConstants.categories) {
      items.add(_CategoryItem(
        name: cat.name,
        icon: cat.icon,
        color: cat.color,
        isDefault: true,
      ));
    }

    // Custom categories
    for (int i = 0; i < _customCategories.length; i++) {
      final cat = _customCategories[i];
      items.add(_CategoryItem(
        name: cat['name'] as String,
        icon: _availableIcons[(cat['iconIndex'] as int).clamp(0, _availableIcons.length - 1)],
        color: Color(cat['color'] as int),
        isDefault: false,
        customIndex: i,
      ));
    }

    return items;
  }

  void _showAddEditSheet({Map<String, dynamic>? category, int? index}) {
    final nameController = TextEditingController(
      text: category?['name'] as String? ?? '',
    );
    int selectedIconIndex = category?['iconIndex'] as int? ?? 0;
    Color selectedColor =
        category != null ? Color(category['color'] as int) : _availableColors[0];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final colors = Theme.of(ctx).colorScheme;
            final textTheme = Theme.of(ctx).textTheme;

            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.85,
              ),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                left: 24,
                right: 24,
                top: 16,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: colors.onSurface.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      category != null ? 'Edit Category' : 'New Category',
                      style: textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 20),

                    // Preview
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: selectedColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(
                          _availableIcons[selectedIconIndex],
                          color: selectedColor,
                          size: 40,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Name
                    TextField(
                      controller: nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Category Name',
                        hintText: 'e.g., Subscriptions',
                        prefixIcon: Icon(Icons.label_rounded, size: 20),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Icon picker
                    Text('Icon',
                        style: textTheme.labelLarge
                            ?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 160,
                      child: GridView.builder(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 8,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                        itemCount: _availableIcons.length,
                        itemBuilder: (_, i) {
                          final isSelected = i == selectedIconIndex;
                          return GestureDetector(
                            onTap: () =>
                                setSheetState(() => selectedIconIndex = i),
                            child: Container(
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? selectedColor.withValues(alpha: 0.2)
                                    : colors.onSurface
                                        .withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(10),
                                border: isSelected
                                    ? Border.all(
                                        color: selectedColor, width: 2)
                                    : null,
                              ),
                              child: Icon(
                                _availableIcons[i],
                                size: 20,
                                color: isSelected
                                    ? selectedColor
                                    : colors.onSurface
                                        .withValues(alpha: 0.5),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Color picker
                    Text('Color',
                        style: textTheme.labelLarge
                            ?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: _availableColors.map((color) {
                        final isSelected = color.value == selectedColor.value;
                        return GestureDetector(
                          onTap: () =>
                              setSheetState(() => selectedColor = color),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: isSelected
                                  ? Border.all(
                                      color: colors.onSurface, width: 3)
                                  : null,
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: color.withValues(alpha: 0.4),
                                        blurRadius: 8,
                                      )
                                    ]
                                  : null,
                            ),
                            child: isSelected
                                ? const Icon(Icons.check_rounded,
                                    color: Colors.white, size: 18)
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),

                    // Save
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed: () {
                          final name = nameController.text.trim();
                          if (name.isEmpty) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(
                                content: Text('Please enter a category name'),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                            return;
                          }

                          final data = {
                            'name': name,
                            'iconIndex': selectedIconIndex,
                            'color': selectedColor.value,
                          };

                          setState(() {
                            if (index != null) {
                              _customCategories[index] = data;
                            } else {
                              _customCategories.add(data);
                            }
                          });
                          _saveCustomCategories();
                          Navigator.of(ctx).pop();
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          category != null ? 'Update' : 'Add Category',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Categories'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _showAddEditSheet(),
            tooltip: 'Add Category',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryColor))
          : ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: _allCategories.length,
              itemBuilder: (context, index) {
                final cat = _allCategories[index];
                return _buildCategoryTile(cat, isDark);
              },
            ),
    );
  }

  Widget _buildCategoryTile(_CategoryItem cat, bool isDark) {
    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: cat.color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(cat.icon, color: cat.color, size: 22),
      ),
      title: Text(
        cat.name,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        cat.isDefault ? 'Default' : 'Custom',
        style: TextStyle(
          fontSize: 12,
          color: cat.isDefault
              ? (isDark
                  ? AppTheme.textSecondaryDark
                  : AppTheme.textSecondaryLight)
              : AppTheme.primaryColor,
        ),
      ),
      trailing: cat.isDefault
          ? null
          : PopupMenuButton<String>(
              icon: Icon(
                Icons.more_vert_rounded,
                color: isDark
                    ? AppTheme.textSecondaryDark
                    : AppTheme.textSecondaryLight,
              ),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              onSelected: (value) {
                if (value == 'edit') {
                  _showAddEditSheet(
                    category: _customCategories[cat.customIndex!],
                    index: cat.customIndex,
                  );
                } else if (value == 'delete') {
                  setState(
                      () => _customCategories.removeAt(cat.customIndex!));
                  _saveCustomCategories();
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_rounded, size: 18),
                      SizedBox(width: 10),
                      Text('Edit'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_rounded,
                          size: 18, color: AppTheme.accentRed),
                      const SizedBox(width: 10),
                      Text('Delete',
                          style: TextStyle(color: AppTheme.accentRed)),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _CategoryItem {
  final String name;
  final IconData icon;
  final Color color;
  final bool isDefault;
  final int? customIndex;

  const _CategoryItem({
    required this.name,
    required this.icon,
    required this.color,
    required this.isDefault,
    this.customIndex,
  });
}
