import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/calculation_utils.dart';
import '../../dashboard/providers/capital_provider.dart';

// ─────────────────────────────────────────────────────────
//  Kategori verisi
// ─────────────────────────────────────────────────────────
class _Category {
  final String name;
  final String shortLabel;
  final IconData icon;
  const _Category(this.name, this.shortLabel, this.icon);
}

const _allCategories = [
  _Category('Market & Gıda', 'Market', Icons.shopping_bag_outlined),
  _Category('Ulaşım & Yakıt', 'Ulaşım', Icons.directions_car_outlined),
  _Category('Fatura & Hizmet', 'Fatura', Icons.receipt_long_outlined),
  _Category('Eğlence & Sosyal', 'Eğlence', Icons.sports_esports_outlined),
  _Category('Sağlık & Bakım', 'Sağlık', Icons.medical_services_outlined),
  _Category('Eğitim & Gelişim', 'Eğitim', Icons.school_outlined),
  _Category('Kira', 'Kira', Icons.home_outlined),
  _Category('Maaş', 'Maaş', Icons.payments_outlined),
  _Category('Diğer', 'Diğer', Icons.more_horiz),
];

// ─────────────────────────────────────────────────────────
//  İşlem tipi
// ─────────────────────────────────────────────────────────
enum TxType { expense, income, transfer }

// ═══════════════════════════════════════════════════════════
//  YENİ İŞLEM EKRANI — Tam sayfa modal/stack
// ═══════════════════════════════════════════════════════════
class AddTransactionScreen extends ConsumerStatefulWidget {
  /// Başlangıç tipi (ana sayfadan gelir/gider seçimini geçebilirsiniz)
  final TxType initialType;

  const AddTransactionScreen({
    super.key,
    this.initialType = TxType.expense,
  });

  @override
  ConsumerState<AddTransactionScreen> createState() =>
      _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen>
    with SingleTickerProviderStateMixin {
  // ── State ─────────────────────────────────────────────
  late TxType _type;
  int _rawCents = 0; // Kuruş cinsinden tam sayı
  String _selectedCategory = 'Market & Gıda';
  final _noteCtrl = TextEditingController();
  DateTime _date = DateTime.now();
  bool _isSaving = false;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  // ── Hesaplama ─────────────────────────────────────────
  double get _amount => _rawCents / 100.0;

  String get _formattedAmount {
    final liras = _rawCents ~/ 100;
    final cents = _rawCents % 100;
    final liraStr = liras == 0
        ? '0'
        : liras.toString().replaceAllMapped(
            RegExp(r'\B(?=(\d{3})+(?!\d))'),
            (m) => '.',
          );
    return '$liraStr,${cents.toString().padStart(2, '0')}';
  }

  String get _buttonLabel {
    if (_saved) return 'Kaydedildi ✓';
    return switch (_type) {
      TxType.expense => 'Harcamayı Kaydet',
      TxType.income => 'Geliri Kaydet',
      TxType.transfer => 'Transferi Onayla',
    };
  }

  // ── Tuş takımı ────────────────────────────────────────
  void _keypadPress(String val) {
    HapticFeedback.selectionClick();
    if (val == ',') return;
    final digit = int.tryParse(val);
    if (digit != null && _rawCents < 99999999) {
      setState(() => _rawCents = _rawCents * 10 + digit);
    }
  }

  void _keypadBackspace() {
    HapticFeedback.selectionClick();
    setState(() => _rawCents = _rawCents ~/ 10);
  }

  void _addQuick(int liras) {
    HapticFeedback.lightImpact();
    setState(() => _rawCents += liras * 100);
  }

  // ── Kaydet ────────────────────────────────────────────
  Future<void> _save() async {
    if (_rawCents == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen bir tutar girin.')),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() => _isSaving = true);

    final notifier = ref.read(capitalProvider.notifier);

    if (_type == TxType.income) {
      notifier.addCapitalInflow(_amount);
    } else if (_type == TxType.expense) {
      notifier.addManualExpense(
        category: _selectedCategory,
        amount: _amount,
        note: _noteCtrl.text.isEmpty ? null : _noteCtrl.text,
      );
    } else if (_type == TxType.transfer) {
      notifier.addManualExpense(
        category: 'Transfer',
        amount: _amount,
        note: _noteCtrl.text.isEmpty ? 'Hesaplar Arası Transfer' : _noteCtrl.text,
      );
    }

    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;

    setState(() {
      _isSaving = false;
      _saved = true;
    });

    await Future.delayed(const Duration(milliseconds: 600));
    if (mounted) Navigator.of(context).pop();
  }

  // ── Tarih seçici ──────────────────────────────────────
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: ColorScheme.light(
            primary: AppColors.onSurface,
            onPrimary: Colors.white,
            surface: AppColors.surfaceContainerLowest,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Tip Seçici (Gider / Gelir / Transfer)
              _TypeSelector(
                selected: _type,
                onChanged: (t) => setState(() => _type = t),
              ),
              const SizedBox(height: 16),

              // 2. Tutar Görüntüleme
              _AmountDisplay(
                formattedAmount: _formattedAmount,
                onQuickAdd: _addQuick,
              ),
              const SizedBox(height: 16),

              // 3. Kategori Bandı
              _CategoryBand(
                selected: _selectedCategory,
                onSelected: (c) => setState(() => _selectedCategory = c),
                txType: _type,
              ),
              const SizedBox(height: 16),

              // 4. Hesap / Tarih / Fiş / Not
              _ConfigCard(
                date: _date,
                noteCtrl: _noteCtrl,
                onPickDate: _pickDate,
              ),
              const SizedBox(height: 16),

              // 5. Sayısal Tuş Takımı
              _NumericKeypad(
                onPress: _keypadPress,
                onBackspace: _keypadBackspace,
              ),
              const SizedBox(height: 16),

              // 6. Kaydet Butonu
              _SaveButton(
                label: _buttonLabel,
                isLoading: _isSaving,
                isSaved: _saved,
                txType: _type,
                onTap: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.surface.withValues(alpha: 0.92),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: AppColors.outlineVariant.withValues(alpha: 0.3),
      leading: IconButton(
        icon: const Icon(Icons.close, size: 24, color: AppColors.onSurface),
        onPressed: () => Navigator.of(context).pop(),
        tooltip: 'Kapat',
      ),
      title: const Text(
        'Yeni İşlem',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.onSurface,
        ),
      ),
      centerTitle: true,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.onSurface,
            ),
            child: const Icon(Icons.person, size: 18, color: Colors.white),
          ),
        ),
      ],
    );
  }
}

// ── 1. Tip Seçici ─────────────────────────────────────────────────────────────

class _TypeSelector extends StatelessWidget {
  final TxType selected;
  final ValueChanged<TxType> onChanged;

  const _TypeSelector({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(50),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _TypePill(
              icon: Icons.arrow_outward,
              label: 'Gider',
              type: TxType.expense,
              selected: selected,
              onTap: () => onChanged(TxType.expense),
            ),
            _TypePill(
              icon: Icons.arrow_downward,
              label: 'Gelir',
              type: TxType.income,
              selected: selected,
              onTap: () => onChanged(TxType.income),
            ),
            _TypePill(
              icon: Icons.sync_alt,
              label: 'Transfer',
              type: TxType.transfer,
              selected: selected,
              onTap: () => onChanged(TxType.transfer),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final TxType type;
  final TxType selected;
  final VoidCallback onTap;

  const _TypePill({
    required this.icon,
    required this.label,
    required this.type,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = selected == type;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.onSurface : Colors.transparent,
          borderRadius: BorderRadius.circular(50),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  )
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: isSelected ? Colors.white : AppColors.onSurfaceVariant,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
                color: isSelected ? Colors.white : AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── 2. Tutar Gösterimi ────────────────────────────────────────────────────────

class _AmountDisplay extends StatelessWidget {
  final String formattedAmount;
  final ValueChanged<int> onQuickAdd;

  const _AmountDisplay({
    required this.formattedAmount,
    required this.onQuickAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Etiket
          const Text(
            'TUTAR BELİRLEYİN',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
              color: AppColors.outline,
            ),
          ),
          const SizedBox(height: 8),

          // Büyük tutar
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const Text(
                '₺',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: AppColors.outline,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                formattedAmount,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 42,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1.0,
                  color: AppColors.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Hızlı preset butonları
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [50, 100, 250, 500].map((v) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _QuickPreset(
                    label: '+₺$v',
                    onTap: () => onQuickAdd(v),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickPreset extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuickPreset({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

// ── 3. Kategori Bandı ─────────────────────────────────────────────────────────

class _CategoryBand extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelected;
  final TxType txType;

  const _CategoryBand({
    required this.selected,
    required this.onSelected,
    required this.txType,
  });

  @override
  Widget build(BuildContext context) {
    // Gelir tipinde farklı kategoriler
    final cats = txType == TxType.income
        ? [
            const _Category('Maaş', 'Maaş', Icons.payments_outlined),
            const _Category('Serbest Çalışma', 'Serbest', Icons.work_outline),
            const _Category('Yatırım Geliri', 'Yatırım', Icons.trending_up),
            const _Category('Diğer Gelir', 'Diğer', Icons.more_horiz),
          ]
        : _allCategories;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Başlık
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'KATEGORİ',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            Text(
              selected,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.secondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Yatay kaydırmalı pill listesi
        SizedBox(
          height: 48,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.zero,
            itemCount: cats.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final cat = cats[i];
              final isSelected = cat.name == selected;
              return _CategoryPill(
                category: cat,
                isSelected: isSelected,
                onTap: () => onSelected(cat.name),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CategoryPill extends StatelessWidget {
  final _Category category;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryPill({
    required this.category,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.onSurface : AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isSelected ? 0.1 : 0.04),
              blurRadius: isSelected ? 8 : 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              category.icon,
              size: 18,
              color: isSelected ? Colors.white : AppColors.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Text(
              category.shortLabel,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: isSelected ? Colors.white : AppColors.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── 4. Konfig Kartı (Hesap / Tarih / Fiş / Not) ───────────────────────────────

class _ConfigCard extends StatelessWidget {
  final DateTime date;
  final TextEditingController noteCtrl;
  final VoidCallback onPickDate;

  const _ConfigCard({
    required this.date,
    required this.noteCtrl,
    required this.onPickDate,
  });

  String _formatDate(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(d.year, d.month, d.day);
    if (target == today) {
      return 'Bugün, ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    }
    return '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Hesap seçici
          _ConfigRow(
            leading: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surfaceContainerHigh,
              ),
              child: const Icon(
                Icons.account_balance_outlined,
                size: 20,
                color: AppColors.onSurface,
              ),
            ),
            title: 'ÖDEME HESABI',
            subtitle: 'Vadesiz TL (•••• 4012)',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Text(
                  '₺18.420',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                SizedBox(width: 2),
                Icon(Icons.expand_more, size: 20, color: AppColors.outline),
              ],
            ),
            onTap: () {},
          ),
          _RowDivider(),

          // İki sütun: Tarih + Fiş
          Row(
            children: [
              Expanded(
                child: _ConfigRow(
                  leading: const Icon(
                    Icons.calendar_today_outlined,
                    size: 20,
                    color: AppColors.onSurfaceVariant,
                  ),
                  title: 'TARİH',
                  subtitle: _formatDate(date),
                  trailing: const Icon(
                    Icons.edit_calendar_outlined,
                    size: 18,
                    color: AppColors.outline,
                  ),
                  onTap: onPickDate,
                ),
              ),
              Container(width: 1, height: 48, color: AppColors.surfaceContainerLow),
              Expanded(
                child: _ConfigRow(
                  leading: const Icon(
                    Icons.receipt_outlined,
                    size: 20,
                    color: AppColors.onSurfaceVariant,
                  ),
                  title: 'FİŞ & BELGE',
                  subtitleWidget: const Text(
                    'Fotoğraf Ekle',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.secondary,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.add_a_photo_outlined,
                    size: 20,
                    color: AppColors.secondary,
                  ),
                  onTap: () {},
                ),
              ),
            ],
          ),
          _RowDivider(),

          // Not alanı
          Row(
            children: [
              const Icon(
                Icons.edit_note_outlined,
                size: 20,
                color: AppColors.outline,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: noteCtrl,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.onSurface,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'İşlem notu veya fiş açıklaması...',
                    hintStyle: TextStyle(
                      fontSize: 14,
                      color: AppColors.outline,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ConfigRow extends StatelessWidget {
  final Widget leading;
  final String title;
  final String? subtitle;
  final Widget? subtitleWidget;
  final Widget? trailing;
  final VoidCallback onTap;

  const _ConfigRow({
    required this.leading,
    required this.title,
    this.subtitle,
    this.subtitleWidget,
    this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                      color: AppColors.outline,
                    ),
                  ),
                  if (subtitleWidget != null)
                    subtitleWidget!
                  else
                    Text(
                      subtitle ?? '',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 4),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}

class _RowDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(vertical: 4),
      color: AppColors.surfaceContainerLow,
    );
  }
}

// ── 5. Sayısal Tuş Takımı ─────────────────────────────────────────────────────

class _NumericKeypad extends StatelessWidget {
  final ValueChanged<String> onPress;
  final VoidCallback onBackspace;

  const _NumericKeypad({
    required this.onPress,
    required this.onBackspace,
  });

  @override
  Widget build(BuildContext context) {
    final keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', ',', '0', '⌫'];

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 2.0,
        children: keys.map((k) {
          final isBackspace = k == '⌫';
          return _KeypadButton(
            label: k,
            isBackspace: isBackspace,
            onTap: isBackspace ? null : () => onPress(k),
            onBackspace: isBackspace ? onBackspace : null,
          );
        }).toList(),
      ),
    );
  }
}

class _KeypadButton extends StatelessWidget {
  final String label;
  final bool isBackspace;
  final VoidCallback? onTap;
  final VoidCallback? onBackspace;

  const _KeypadButton({
    required this.label,
    required this.isBackspace,
    this.onTap,
    this.onBackspace,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: isBackspace ? onBackspace : onTap,
        onLongPress: isBackspace
            ? () {
                HapticFeedback.mediumImpact();
                onBackspace?.call();
              }
            : null,
        borderRadius: BorderRadius.circular(10),
        child: Center(
          child: isBackspace
              ? const Icon(
                  Icons.backspace_outlined,
                  size: 22,
                  color: AppColors.onSurface,
                )
              : Text(
                  label,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 22,
                    fontWeight: FontWeight.w500,
                    color: AppColors.onSurface,
                  ),
                ),
        ),
      ),
    );
  }
}

// ── 6. Kaydet Butonu ──────────────────────────────────────────────────────────

class _SaveButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final bool isSaved;
  final TxType txType;
  final VoidCallback onTap;

  const _SaveButton({
    required this.label,
    required this.isLoading,
    required this.isSaved,
    required this.txType,
    required this.onTap,
  });

  Color get _bg {
    if (isSaved) return AppColors.secondary;
    return AppColors.onSurface;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: double.infinity,
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(50),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(50),
        child: InkWell(
          onTap: (isLoading || isSaved) ? null : onTap,
          borderRadius: BorderRadius.circular(50),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isLoading)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                else
                  const Icon(Icons.check_circle_outlined,
                      size: 22, color: Colors.white),
                const SizedBox(width: 8),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Text(
                    label,
                    key: ValueKey(label),
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
