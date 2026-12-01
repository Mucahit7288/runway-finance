import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../main.dart' show walletInitialSubTabProvider;
import '../../settings/presentation/profile_security_screen.dart';
import 'add_transaction_screen.dart';
import 'widgets/wallet_add_account_sheet.dart';
import 'widgets/wallet_history_tab.dart';
import 'widgets/wallet_overview_cards.dart';

// ═══════════════════════════════════════════════════════════
//  ANA CÜZDAN EKRANI
// ═══════════════════════════════════════════════════════════
class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    final initialIndex = ref.read(walletInitialSubTabProvider);
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: (initialIndex >= 0 && initialIndex < 2) ? initialIndex : 0,
    );
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        ref.read(walletInitialSubTabProvider.notifier).state =
            _tabController.index;
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(walletInitialSubTabProvider, (prev, next) {
      if (_tabController.index != next) {
        _tabController.animateTo(next);
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(),
      body: SafeArea(
        child: Column(
          children: [
            // Tab bar: Cüzdan / Geçmiş
            Container(
              color: AppColors.surfaceContainerLowest,
              child: TabBar(
                controller: _tabController,
                labelColor: AppColors.onSurface,
                unselectedLabelColor: AppColors.onSurfaceVariant,
                indicatorColor: AppColors.onSurface,
                indicatorWeight: 2,
                labelStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                tabs: const [
                  Tab(text: 'Genel Bakış'),
                  Tab(text: 'İşlem Geçmişi'),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Tab 1: Cüzdan Genel Bakış
                  WalletOverviewTab(
                    onAddAccount: () => WalletAddAccountSheet.show(context),
                    onEditAccount: (account) => WalletAddAccountSheet.show(
                      context,
                      accountToEdit: account,
                    ),
                    onDeleteAccount: (account) =>
                        WalletAddAccountSheet.confirmDelete(
                      context,
                      ref,
                      account,
                    ),
                  ),
                  // Tab 2: İşlem Geçmişi
                  const WalletHistoryTab(),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddSheet(context),
        backgroundColor: AppColors.onSurface,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.add, size: 28),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.surfaceContainerLowest.withValues(alpha: 0.92),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: AppColors.outlineVariant.withValues(alpha: 0.3),
      titleSpacing: 20,
      title: const Text(
        'Cüzdan',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.onSurface,
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const ProfileSecurityScreen(),
                ),
              );
            },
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
        ),
      ],
    );
  }

  void _showAddSheet(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const AddTransactionScreen(),
        fullscreenDialog: true,
      ),
    );
  }
}
