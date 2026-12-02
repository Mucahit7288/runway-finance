import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme_colors.dart';
import '../../../core/widgets/leita_design_system.dart';
import '../providers/subscriptions_provider.dart';
import 'add_subscription_screen.dart';
import 'widgets/subscription_cards.dart';

// ═══════════════════════════════════════════════════════════
//  ANA EKRAN
// ═══════════════════════════════════════════════════════════
class SubscriptionsScreen extends ConsumerWidget {
  const SubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(subscriptionsProvider);
    final activeItems = state.items.where((s) => s.isActive).toList()
      ..sort((a, b) => a.paymentDay.compareTo(b.paymentDay));
    final allItems = state.items.toList()
      ..sort((a, b) => a.paymentDay.compareTo(b.paymentDay));

    // Yaklaşan ödemeler (7 gün içinde)
    final upcomingCount =
        activeItems.where((s) => s.daysUntilPayment <= 7).length;

    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: _buildAppBar(context),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Özet Kartı
              SubscriptionSummaryCard(
                state: state,
                upcomingCount: upcomingCount,
              ),
              const SizedBox(height: 16),

              // 2. Yeni Abonelik Ekle Butonu
              if (allItems.isNotEmpty) ...[
                SubscriptionAddButton(onTap: () => _showAddSheet(context)),
                const SizedBox(height: 20),
              ],

              // 3. Bölüm başlığı
              SubscriptionSectionHeader(activeCount: state.activeCount),
              const SizedBox(height: 10),

              // 4. Abonelik Listesi
              if (allItems.isEmpty)
                SubscriptionEmptyState(onAdd: () => _showAddSheet(context))
              else
                SubscriptionList(
                  items: allItems,
                  onEdit: (item) => _showAddSheet(context, itemToEdit: item),
                ),
              const SizedBox(height: 16),

              // 5. Tasarruf İpucu Kartı
              SubscriptionInsightCard(state: state),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return const LeitaPageAppBar(title: 'Abonelik');
  }

  void _showAddSheet(BuildContext context, {SubscriptionItem? itemToEdit}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddSubscriptionScreen(itemToEdit: itemToEdit),
        fullscreenDialog: true,
      ),
    );
  }
}
