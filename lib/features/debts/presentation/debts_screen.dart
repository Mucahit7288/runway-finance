import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme_colors.dart';
import '../providers/debts_provider.dart';
import 'widgets/debt_cards.dart';

export 'widgets/debt_cards.dart' show DebtFilter;

// ═══════════════════════════════════════════════════════════
//  BORÇ & ALACAK EKRANI
// ═══════════════════════════════════════════════════════════
class DebtsScreen extends ConsumerStatefulWidget {
  const DebtsScreen({super.key});

  @override
  ConsumerState<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends ConsumerState<DebtsScreen> {
  DebtFilter _filter = DebtFilter.all;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(debtsProvider);

    final filtered = state.items.where((d) {
      switch (_filter) {
        case DebtFilter.receivable:
          return !d.isDebt;
        case DebtFilter.payable:
          return d.isDebt;
        case DebtFilter.all:
          return true;
      }
    }).toList();

    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: _buildAppBar(context),
      body: SafeArea(
        child: state.isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Özet
                    DebtSummarySection(state: state),
                    const SizedBox(height: 16),

                    // 2. Filtre
                    DebtFilterBar(
                      current: _filter,
                      onChanged: (f) {
                        HapticFeedback.selectionClick();
                        setState(() => _filter = f);
                      },
                    ),
                    const SizedBox(height: 14),

                    // 3. Liste
                    if (filtered.isEmpty)
                      DebtEmptyState(filter: _filter)
                    else
                      ...filtered.map(
                        (d) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: DebtCard(
                            item: d,
                            onToggle: () => ref
                                .read(debtsProvider.notifier)
                                .toggleSettled(d.id),
                            onDelete: () => ref
                                .read(debtsProvider.notifier)
                                .deleteDebt(d.id),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: context.cardColor.withValues(alpha: 0.9),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: context.borderSubtle.withValues(alpha: 0.3),
      titleSpacing: 20,
      title: Text(
        'Borç & Alacak',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: context.textPrimary,
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Material(
            color: context.primaryButtonBg,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              onTap: () {
                HapticFeedback.lightImpact();
                _showAddDebtSheet(context);
              },
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add, size: 18, color: context.primaryButtonFg),
                    const SizedBox(width: 5),
                    Text(
                      'Ekle',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: context.primaryButtonFg,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showAddDebtSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => AddDebtSheet(
        onAdd: (item) => ref.read(debtsProvider.notifier).addDebt(item),
      ),
    );
  }
}
