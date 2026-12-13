import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
import 'add_tx_models.dart';

/// Yumuşak animasyonlu yatay kategori seçici şeridi.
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
  final Map<String, GlobalKey> _pillKeys = {};

  GlobalKey _keyFor(String name) =>
      _pillKeys.putIfAbsent(name, () => GlobalKey());

  @override
  void didUpdateWidget(covariant AddTxCategorySection oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Seçili kategori değiştiğinde görünür alana akıcı kaydır (atlama yapmadan)
    if (widget.selected != oldWidget.selected) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final keyCtx = _pillKeys[widget.selected]?.currentContext;
        if (keyCtx != null) {
          Scrollable.ensureVisible(
            keyCtx,
            alignment: 0.35,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
          );
        }
      });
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
            Text(
              'KATEGORİ',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
                color: context.textMuted,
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
                        color: context.isDark
                            ? context.accentGreen.withValues(alpha: 0.18)
                            : AppColors.secondaryContainer
                                .withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.auto_awesome,
                            size: 10,
                            color: context.accentGreen,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            'Akıllı Seçim',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                              color: context.accentGreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.25),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      ),
                      child: Text(
                        widget.selected,
                        key: ValueKey(widget.selected),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: context.accentGreen,
                        ),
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
          height: 40,
          child: ListView.separated(
            controller: _scrollController,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
            itemCount: widget.categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final cat = widget.categories[i];
              final isSelected = cat.name == widget.selected;
              return _CategoryPill(
                key: _keyFor(cat.name),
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
    super.key,
    required this.category,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDiger = category.name == 'Diğer';
    const selectedBg = AppColors.secondary;

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedScale(
        scale: isSelected ? 1.03 : 1.0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? selectedBg
                : (isDiger
                    ? Theme.of(context).colorScheme.surfaceContainerHigh
                    : context.cardColor),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? selectedBg
                  : context.borderSubtle.withValues(alpha: isDiger ? 0.85 : 0.55),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: isSelected
                    ? selectedBg.withValues(alpha: 0.28)
                    : Colors.black.withValues(alpha: 0.03),
                blurRadius: isSelected ? 8 : 3,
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
                    : (isDiger ? context.accentGreen : context.textMuted),
              ),
              const SizedBox(width: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 120),
                child: Text(
                  isDiger ? 'Diğer (+)' : category.shortLabel,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? Colors.white : context.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                child: isSelected && !isDiger
                    ? const Padding(
                        padding: EdgeInsets.only(left: 5),
                        child: Icon(
                          Icons.check_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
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
            decoration: BoxDecoration(
              color: sheetCtx.cardColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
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
                        color: sheetCtx.borderSubtle.withValues(alpha: 0.6),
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
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: sheetCtx.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Kategori adını yazın ve bir simge seçin',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: sheetCtx.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.close,
                          size: 20,
                          color: sheetCtx.textMuted,
                        ),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'KATEGORİ ADI',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.6,
                      color: sheetCtx.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: textCtrl,
                    autofocus: false,
                    textCapitalization: TextCapitalization.sentences,
                    style: TextStyle(
                      fontSize: 14,
                      color: sheetCtx.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Örn: Kahve, Spor, Araç Bakımı, Netflix...',
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: sheetCtx.textMuted,
                      ),
                      prefixIcon: Icon(
                        selectedIcon,
                        color: sheetCtx.textPrimary,
                        size: 20,
                      ),
                      filled: true,
                      fillColor: sheetCtx.surfaceLowColor,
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
                  Text(
                    'SİMGE SEÇİN',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.6,
                      color: sheetCtx.textMuted,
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
                                  ? sheetCtx.primaryButtonBg
                                  : sheetCtx.surfaceLowColor,
                              borderRadius: BorderRadius.circular(10),
                              border: isSelected
                                  ? Border.all(
                                      color: sheetCtx.primaryButtonBg,
                                      width: 1.5,
                                    )
                                  : null,
                            ),
                            child: Icon(
                              ic,
                              size: 20,
                              color: isSelected
                                  ? sheetCtx.primaryButtonFg
                                  : sheetCtx.textMuted,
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
                        backgroundColor: sheetCtx.primaryButtonBg,
                        foregroundColor: sheetCtx.primaryButtonFg,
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
                      child: Text(
                        'Veya "Diğer" kategorisi olarak kullan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: sheetCtx.textMuted,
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
