import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/categories_provider.dart';

class EditCategoriesScreen extends ConsumerStatefulWidget {
  final String initialType; // 'EXPENSE' or 'INCOME'
  const EditCategoriesScreen({super.key, this.initialType = 'EXPENSE'});

  @override
  ConsumerState<EditCategoriesScreen> createState() => _EditCategoriesScreenState();
}

class _EditCategoriesScreenState extends ConsumerState<EditCategoriesScreen> {
  late String _selectedType;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialType;
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider);
    final filteredCategories = categories.where((c) => c.type == _selectedType).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF3F4F6),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Color(0xFF1F2937), size: 24),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Edit Categories',
          style: GoogleFonts.outfit(
            color: const Color(0xFF1F2937),
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.swap_vert_rounded, color: Color(0xFF4B5563)),
            onPressed: () {
              // Reorder/sort logic (optional visual toggle or sort alphabetic)
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Sort feature coming soon!', style: GoogleFonts.outfit()),
                  backgroundColor: const Color(0xFF1968C3),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.add_rounded, color: Color(0xFF1968C3), size: 28),
            onPressed: _showAddCategoryDialog,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 12),
            // Expenses / Income Tab Switcher (capsule toggle)
            Center(
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: () => setState(() => _selectedType = 'EXPENSE'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
                        decoration: BoxDecoration(
                          color: _selectedType == 'EXPENSE' ? const Color(0xFFF59E0B) : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Expenses',
                          style: GoogleFonts.outfit(
                            color: _selectedType == 'EXPENSE' ? Colors.white : const Color(0xFF6B7280),
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() => _selectedType = 'INCOME'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
                        decoration: BoxDecoration(
                          color: _selectedType == 'INCOME' ? const Color(0xFF05B37D) : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Income',
                          style: GoogleFonts.outfit(
                            color: _selectedType == 'INCOME' ? Colors.white : const Color(0xFF6B7280),
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Header for Categories count
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Row(
                children: [
                  Text(
                    'Default Categories',
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF6B7280),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: _selectedType == 'EXPENSE'
                          ? const Color(0xFFFEF3C7) // Soft amber bg
                          : const Color(0xFFD1FAE5), // Soft green bg
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${filteredCategories.length}',
                      style: GoogleFonts.outfit(
                        color: _selectedType == 'EXPENSE'
                            ? const Color(0xFFD97706) // Amber text
                            : const Color(0xFF059669), // Green text
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Categories List Card
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: filteredCategories.length,
                  separatorBuilder: (context, index) => Divider(
                    color: Colors.grey.shade100,
                    height: 1,
                    indent: 64,
                  ),
                  itemBuilder: (context, index) {
                    final cat = filteredCategories[index];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      leading: Container(
                        height: 44,
                        width: 44,
                        decoration: BoxDecoration(
                          color: cat.backgroundColor,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          cat.icon,
                          color: cat.foregroundColor,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        cat.name,
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          color: const Color(0xFF1F2937),
                        ),
                      ),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: Color(0xFFEF4444),
                          size: 20,
                        ),
                        onPressed: () {
                          ref.read(categoriesProvider.notifier).removeCategory(cat.id);
                        },
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  void _showAddCategoryDialog() {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    
    // Default selected options for creation
    IconData selectedIcon = Icons.star_rounded;
    Color selectedBgColor = const Color(0xFFE0F2FE);
    Color selectedFgColor = const Color(0xFF0284C7);

    final List<Map<String, dynamic>> iconsList = [
      {'icon': Icons.restaurant_rounded, 'name': 'Food'},
      {'icon': Icons.directions_car_rounded, 'name': 'Trans'},
      {'icon': Icons.local_mall_rounded, 'name': 'Shopping'},
      {'icon': Icons.movie_creation_rounded, 'name': 'Ent'},
      {'icon': Icons.work_rounded, 'name': 'Work'},
      {'icon': Icons.laptop_chromebook_rounded, 'name': 'Tech'},
      {'icon': Icons.trending_up_rounded, 'name': 'Invest'},
      {'icon': Icons.home_rounded, 'name': 'Home'},
      {'icon': Icons.star_rounded, 'name': 'Star'},
      {'icon': Icons.pets_rounded, 'name': 'Pets'},
      {'icon': Icons.fitness_center_rounded, 'name': 'Sport'},
      {'icon': Icons.flight_rounded, 'name': 'Travel'},
    ];

    final List<Map<String, Color>> colorsList = [
      {'bg': const Color(0xFFFFEAE6), 'fg': const Color(0xFFE26B3D)},
      {'bg': const Color(0xFFE0F2FE), 'fg': const Color(0xFF0284C7)},
      {'bg': const Color(0xFFF3E8FF), 'fg': const Color(0xFF7C3AED)},
      {'bg': const Color(0xFFFCE7F3), 'fg': const Color(0xFFDB2777)},
      {'bg': const Color(0xFFFEF3C7), 'fg': const Color(0xFFD97706)},
      {'bg': const Color(0xFFFEE2E2), 'fg': const Color(0xFFDC2626)},
      {'bg': const Color(0xFFD1FAE5), 'fg': const Color(0xFF059669)},
      {'bg': const Color(0xFFE5E7EB), 'fg': const Color(0xFF4B5563)},
    ];

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              title: Text(
                'Add Category',
                style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        controller: nameController,
                        style: GoogleFonts.outfit(fontSize: 15),
                        decoration: InputDecoration(
                          hintText: 'Category name',
                          hintStyle: GoogleFonts.outfit(color: const Color(0xFF9CA3AF), fontSize: 14),
                          filled: true,
                          fillColor: const Color(0xFFF9FAFB),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                        validator: (val) => val == null || val.trim().isEmpty ? 'Enter name' : null,
                      ),
                      const SizedBox(height: 16),
                      
                      // Select Icon
                      Text(
                        'Select Icon',
                        style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.bold, color: const Color(0xFF6B7280)),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 50,
                        width: 300,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: iconsList.length,
                          itemBuilder: (context, i) {
                            final item = iconsList[i];
                            final icon = item['icon'] as IconData;
                            final isSelected = selectedIcon == icon;
                            return GestureDetector(
                              onTap: () => setDialogState(() => selectedIcon = icon),
                              child: Container(
                                margin: const EdgeInsets.only(right: 8),
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: isSelected ? const Color(0xFF1968C3) : Colors.grey.shade100,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  icon,
                                  color: isSelected ? Colors.white : Colors.grey.shade700,
                                  size: 20,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Select Colors
                      Text(
                        'Select Color Scheme',
                        style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.bold, color: const Color(0xFF6B7280)),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 44,
                        width: 300,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: colorsList.length,
                          itemBuilder: (context, i) {
                            final item = colorsList[i];
                            final bg = item['bg']!;
                            final fg = item['fg']!;
                            final isSelected = selectedBgColor == bg;
                            return GestureDetector(
                              onTap: () => setDialogState(() {
                                selectedBgColor = bg;
                                selectedFgColor = fg;
                              }),
                              child: Container(
                                margin: const EdgeInsets.only(right: 8),
                                height: 36,
                                width: 36,
                                decoration: BoxDecoration(
                                  color: bg,
                                  shape: BoxShape.circle,
                                  border: isSelected
                                      ? Border.all(color: const Color(0xFF1968C3), width: 2)
                                      : null,
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  Icons.check_rounded,
                                  color: isSelected ? fg : Colors.transparent,
                                  size: 16,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('Cancel', style: GoogleFonts.outfit(color: Colors.grey.shade600, fontWeight: FontWeight.w600)),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (formKey.currentState!.validate()) {
                      ref.read(categoriesProvider.notifier).addCategory(
                        nameController.text.trim(),
                        selectedIcon,
                        selectedBgColor,
                        selectedFgColor,
                        _selectedType,
                      );
                      Navigator.pop(context);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1968C3),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: Text('Save', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
