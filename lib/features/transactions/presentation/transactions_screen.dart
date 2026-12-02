import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme_colors.dart';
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
  late int _currentSubTab;

  @override
  void initState() {
    super.initState();
    final initialIndex = ref.read(walletInitialSubTabProvider);
    _currentSubTab = (initialIndex >= 0 && initialIndex < 2) ? initialIndex : 0;
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: _currentSubTab,
    );
    _tabController.addListener(() {
      if (mounted && _currentSubTab != _tabController.index) {
        setState(() => _currentSubTab = _tabController.index);
      }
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
      backgroundColor: context.bgColor,
      appBar: _buildAppBar(),
      body: SafeArea(
        child: Column(
          children: [
            // Tab bar: Cüzdan / Geçmiş
            Container(
              color: context.cardColor,
              child: TabBar(
                controller: _tabController,
                labelColor: context.textPrimary,
                unselectedLabelColor: context.textMuted,
                indicatorColor: context.textPrimary,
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
      floatingActionButton: _currentSubTab == 1
          ? FloatingActionButton(
              tooltip: 'Yeni İşlem Ekle',
              onPressed: () => _showAddSheet(context),
              backgroundColor: context.primaryButtonBg,
              foregroundColor: context.primaryButtonFg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.add, size: 28),
            )
          : null,
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: context.cardColor.withValues(alpha: 0.92),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: context.borderSubtle.withValues(alpha: 0.3),
      titleSpacing: 20,
      title: Text(
        'Cüzdan',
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
                MaterialPageRoute(
                  builder: (_) => const ProfileSecurityScreen(),
                ),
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

  void _showAddSheet(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const AddTransactionScreen(),
        fullscreenDialog: true,
      ),
    );
  }
}
