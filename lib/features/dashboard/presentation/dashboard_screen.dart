import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../providers/capital_provider.dart';
import 'widgets/budget_health_card.dart';
import 'widgets/dashboard_header.dart';
import 'widgets/hero_balance_card.dart';
import 'widgets/offline_queue_banner.dart';
import 'widgets/quick_actions_row.dart';
import 'widgets/recent_transactions_section.dart';
import 'widgets/smart_insight_pill.dart';
import 'widgets/upcoming_bills_preview.dart';

/// Dashboard — Minimalist Neobank Ana Sayfa
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final capitalState = ref.watch(capitalProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Minimalist Başlık & Kısayollar
              const DashboardHeader(),
              const SizedBox(height: 12),
              const OfflineQueueBanner(),

              // 2. Birleşik Varlık & Nakit Akışı Hero Kartı
              HeroBalanceCard(capitalState: capitalState),
              const SizedBox(height: 16),

              // 3. 4'lü Hızlı Aksiyonlar (Para Ekle / Gider Ekle / Transfer / Sesli-AI)
              const DashboardQuickActionsRow(),
              const SizedBox(height: 16),

              // 4. Konsolide Bütçe & Sağlık Kartı
              BudgetHealthCard(capitalState: capitalState),
              const SizedBox(height: 12),

              // 5. Tek Satır AI İçgörü Rozeti
              SmartInsightPill(capitalState: capitalState),
              const SizedBox(height: 16),

              // 6. Yaklaşan Ödemeler / Faturalar Önizlemesi
              const UpcomingBillsPreview(),
              const SizedBox(height: 16),

              // 7. Son İşlemler
              RecentTransactionsSection(capitalState: capitalState),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
