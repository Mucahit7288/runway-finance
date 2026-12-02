import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme_colors.dart';
import '../../settings/presentation/profile_security_screen.dart';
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
    return AppBar(
      backgroundColor: context.cardColor.withValues(alpha: 0.92),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: context.borderSubtle.withValues(alpha: 0.3),
      titleSpacing: 20,
      title: Text(
        'Abonelik',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: context.textPrimary,
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: IconButton(
            tooltip: 'Profil ve Güvenlik',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProfileSecurityScreen()),
              );
            },
            icon: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.primaryButtonBg,
              ),
              child: Icon(Icons.person, size: 18, color: context.primaryButtonFg),
            ),
          ),
        ),
      ],
    );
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
