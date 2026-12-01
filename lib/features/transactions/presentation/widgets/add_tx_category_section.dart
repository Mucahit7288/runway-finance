import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import 'add_tx_models.dart';

/// MRU sıralamalı yatay kategori seçici şeridi.
class AddTxCategorySection extends StatefulWidget {
  final String selected;
  final bool isAutoSuggested;
  final List<AddTxCategory> categories;
  final ValueChanged<AddTxCategory> onCategoryTap;

  const AddTxCategorySection({
    super.key,
    required this.selected,
    this.isAutoSuggested = false,
    required this.categories,
    required this.onCategoryTap,
  });

  @override
  State<AddTxCategorySection> createState() => _AddTxCategorySectionState();
}

class _AddTxCategorySectionState extends State<AddTxCategorySection> {
  final ScrollController _scrollController = ScrollController();

  @override
  void didUpdateWidget(covariant AddTxCategorySection oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Yeni bir kategori seçildiğinde başa (0. indekse) yumuşak kaydır
    if (widget.selected != oldWidget.selected &&
        _scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'KATEGORİ',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (widget.isAutoSuggested) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.secondaryContainer.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.auto_awesome,
                            size: 10,
                            color: AppColors.secondary,
                          ),
                          SizedBox(width: 3),
                          Text(
                            'Akıllı Seçim',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      widget.selected,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.secondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 38,
          child: ListView.separated(
            controller: _scrollController,
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.zero,
            itemCount: widget.categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final cat = widget.categories[i];
              final isSelected = cat.name == widget.selected;
              return _CategoryPill(
                category: cat,
                isSelected: isSelected,
                onTap: () => widget.onCategoryTap(cat),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CategoryPill extends StatelessWidget {
  final AddTxCategory category;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryPill({
    required this.category,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDiger = category.name == 'Diğer';

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.onSurface
              : (isDiger
                  ? AppColors.surfaceContainerHigh
                  : AppColors.surfaceContainerLowest),
          borderRadius: BorderRadius.circular(10),
          border: isDiger && !isSelected
              ? Border.all(
                  color: AppColors.outlineVariant.withValues(alpha: 0.8),
                  width: 1,
                )
              : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isSelected ? 0.08 : 0.02),
              blurRadius: isSelected ? 6 : 3,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isDiger ? Icons.add_circle_outline : category.icon,
              size: 15,
              color: isSelected
                  ? Colors.white
                  : (isDiger ? AppColors.secondary : AppColors.onSurfaceVariant),
            ),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: Text(
                isDiger ? 'Diğer (+)' : category.shortLabel,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected ? Colors.white : AppColors.onSurface,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Özel kategori oluşturma alt sayfasını açar.
void showAddTxCategorySheet({
  required BuildContext context,
  required TxType txType,
  required ValueChanged<AddTxCategory> onCategoryCreated,
}) {
  final typeName = switch (txType) {
    TxType.expense => 'Gider',
    TxType.income => 'Gelir',
    TxType.transfer => 'Transfer',
  };

  final textCtrl = TextEditingController();
  IconData selectedIcon = Icons.category_outlined;

  const availableIcons = [
    Icons.shopping_bag_outlined,
    Icons.shopping_cart_outlined,
    Icons.restaurant_outlined,
    Icons.local_cafe_outlined,
    Icons.fastfood_outlined,
    Icons.directions_car_outlined,
    Icons.local_gas_station_outlined,
    Icons.flight_outlined,
    Icons.fitness_center_outlined,
    Icons.sports_esports_outlined,
    Icons.movie_outlined,
    Icons.music_note_outlined,
    Icons.pets_outlined,
    Icons.home_outlined,
    Icons.build_outlined,
    Icons.devices_outlined,
    Icons.school_outlined,
    Icons.medical_services_outlined,
    Icons.favorite_border_outlined,
    Icons.savings_outlined,
    Icons.credit_card_outlined,
    Icons.sync_alt_outlined,
    Icons.card_giftcard_outlined,
    Icons.work_outline,
    Icons.brush_outlined,
    Icons.checkroom_outlined,
    Icons.child_care_outlined,
    Icons.eco_outlined,
  ];

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final bottomInset = MediaQuery.of(sheetCtx).viewInsets.bottom;

          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: EdgeInsets.only(bottom: bottomInset),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.outlineVariant.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Yeni $typeName Kategorisi',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Kategori adını yazın ve bir simge seçin',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.close,
                          size: 20,
                          color: AppColors.outline,
                        ),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'KATEGORİ ADI',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.6,
                      color: AppColors.outline,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: textCtrl,
                    autofocus: false,
                    textCapitalization: TextCapitalization.sentences,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.onSurface,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Örn: Kahve, Spor, Araç Bakımı, Netflix...',
                      hintStyle: const TextStyle(
                        fontSize: 13,
                        color: AppColors.outline,
                      ),
                      prefixIcon: Icon(
                        selectedIcon,
                        color: AppColors.onSurface,
                        size: 20,
                      ),
                      filled: true,
                      fillColor: AppColors.surfaceContainerLow,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onChanged: (_) => setSheetState(() {}),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'SİMGE SEÇİN',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.6,
                      color: AppColors.outline,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 140,
                    child: GridView.builder(
                      physics: const BouncingScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                      ),
                      itemCount: availableIcons.length,
                      itemBuilder: (_, i) {
                        final ic = availableIcons[i];
                        final isSelected = ic == selectedIcon;
                        return InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setSheetState(() => selectedIcon = ic);
                          },
                          borderRadius: BorderRadius.circular(10),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.onSurface
                                  : AppColors.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(10),
                              border: isSelected
                                  ? Border.all(
                                      color: AppColors.onSurface,
                                      width: 1.5,
                                    )
                                  : null,
                            ),
                            child: Icon(
                              ic,
                              size: 20,
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.onSurfaceVariant,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.onSurface,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      onPressed: () {
                        final name = textCtrl.text.trim();
                        if (name.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content:
                                  Text('Lütfen kategori için bir isim yazın.'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                          return;
                        }
                        final newCat = AddTxCategory.custom(name, selectedIcon);
                        Navigator.pop(ctx);
                        onCategoryCreated(newCat);
                      },
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add, size: 18),
                          SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Kategoriyi Ekle ve Seç',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: TextButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        onCategoryCreated(
                          const AddTxCategory('Diğer', 'Diğer', Icons.more_horiz),
                        );
                      },
                      child: const Text(
                        'Veya "Diğer" kategorisi olarak kullan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.onSurfaceVariant,
                        ),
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
  ).whenComplete(textCtrl.dispose);
}
