// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../../core/constants/app_appearance.dart';
import '../../core/localization/app_language.dart';
import '../../core/localization/ui_translations.dart';

import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  static Color get _background => AppAppearance.color(0xFFF3EBDD);
  static Color get _surface => AppAppearance.color(0xFFF8F2E8);
  
  static Color get _olive => AppAppearance.color(0xFF596047);
  static Color get _deepOlive => AppAppearance.color(0xFF343A2B);
  static Color get _softOlive => AppAppearance.color(0xFFD9D7C4);
  static Color get _paleOlive => AppAppearance.color(0xFFE8E4D5);
  static Color get _sand => AppAppearance.color(0xFFE5D4BC);
  
  static Color get _mutedText => AppAppearance.color(0xFF777468);
  static Color get _border => AppAppearance.color(0xFFDCD1C1);

  String selectedFilter = 'All';

  double availableBalance = 2450;
  double totalEarned = 5820;
  double totalSpent = 3370;

  final List<_WalletTransaction> transactions = [
    const _WalletTransaction(
      title: 'Aluminium Cans',
      subtitle: 'Payment received',
      amount: 900,
      date: '30 Sep 2026',
      type: 'Earnings',
      isCredit: true,
    ),
    const _WalletTransaction(
      title: 'PET Plastic Bottles',
      subtitle: 'Marketplace purchase',
      amount: 420,
      date: '28 Sep 2026',
      type: 'Payments',
      isCredit: false,
    ),
    const _WalletTransaction(
      title: 'Cotton Fabric Scraps',
      subtitle: 'Payment received',
      amount: 550,
      date: '25 Sep 2026',
      type: 'Earnings',
      isCredit: true,
    ),
    const _WalletTransaction(
      title: 'Cardboard Boxes',
      subtitle: 'Marketplace purchase',
      amount: 400,
      date: '18 Sep 2026',
      type: 'Payments',
      isCredit: false,
    ),
    const _WalletTransaction(
      title: 'Glass Bottles',
      subtitle: 'Payment received',
      amount: 480,
      date: '12 Sep 2026',
      type: 'Earnings',
      isCredit: true,
    ),
  ];

  List<String> get filters => [
        'All',
        'Earnings',
        'Payments',
      ];

  List<_WalletTransaction> get filteredTransactions {
    if (selectedFilter == 'All') {
      return transactions;
    }

    return transactions
        .where(
          (transaction) => transaction.type == selectedFilter,
        )
        .toList();
  }

  BoxDecoration _cardDecoration({
    Color? color,
    double radius = 22,
  }) {
    color ??= _surface;
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: _border),
      boxShadow: const [
        BoxShadow(
          color: Color(0x14000000),
          blurRadius: 22,
          offset: Offset(0, 9),
        ),
      ],
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: _deepOlive,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
        ),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  InputDecoration _amountInputDecoration({
    required String label,
  }) {
    return InputDecoration(
      labelText: UiTranslations.translate(label),
      hintText: UiTranslations.digits('500'),
      prefixText: '৳ ',
      labelStyle: TextStyle(color: _mutedText),
      hintStyle: TextStyle(color: _mutedText),
      prefixStyle: TextStyle(
        color: _deepOlive,
        fontWeight: FontWeight.w700,
      ),
      filled: true,
      fillColor: _surface,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 17,
        vertical: 17,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: _border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: _olive,
          width: 1.4,
        ),
      ),
    );
  }

  void _showAddMoneySheet() {
    final TextEditingController amountController =
        TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(bottomSheetContext)
                .viewInsets
                .bottom,
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(
              24,
              12,
              24,
              28,
            ),
            decoration: BoxDecoration(
              color: _background,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(32),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildSheetHandle(),
                  const SizedBox(height: 22),
                   Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Add Money',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: _deepOlive,
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                   Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Enter the amount you want to add to your wallet.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        color: _mutedText,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: amountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: _amountInputDecoration(
                      label: 'Amount',
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildPaymentNotice(),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () {
                        final amount = double.tryParse(
                          amountController.text.trim(),
                        );

                        if (amount == null || amount <= 0) {
                          _showMessage(
                            'Please enter a valid amount.',
                          );
                          return;
                        }

                        Navigator.pop(bottomSheetContext);

                        setState(() {
                          availableBalance += amount;

                          transactions.insert(
                            0,
                            _WalletTransaction(
                              title: 'Wallet Top Up',
                              subtitle: 'Money added to wallet',
                              amount: amount,
                              date: 'Today',
                              type: 'Earnings',
                              isCredit: true,
                            ),
                          );
                        });

                        _showMessage(
                          '৳${_formatAmount(amount)} added to your demo wallet.',
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _olive,
                        foregroundColor: _surface,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Continue',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showWithdrawSheet() {
    final TextEditingController amountController =
        TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(bottomSheetContext)
                .viewInsets
                .bottom,
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(
              24,
              12,
              24,
              28,
            ),
            decoration: BoxDecoration(
              color: _background,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(32),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildSheetHandle(),
                  const SizedBox(height: 22),
                   Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Withdraw Money',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: _deepOlive,
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Available balance: ৳${_formatAmount(availableBalance)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: _mutedText,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: amountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: _amountInputDecoration(
                      label: 'Withdraw amount',
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildPaymentNotice(),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () {
                        final amount = double.tryParse(
                          amountController.text.trim(),
                        );

                        if (amount == null || amount <= 0) {
                          _showMessage(
                            'Please enter a valid amount.',
                          );
                          return;
                        }

                        if (amount > availableBalance) {
                          _showMessage(
                            'Insufficient wallet balance.',
                          );
                          return;
                        }

                        Navigator.pop(bottomSheetContext);

                        setState(() {
                          availableBalance -= amount;

                          transactions.insert(
                            0,
                            _WalletTransaction(
                              title: 'Wallet Withdrawal',
                              subtitle: 'Withdrawal requested',
                              amount: amount,
                              date: 'Today',
                              type: 'Payments',
                              isCredit: false,
                            ),
                          );
                        });

                        _showMessage(
                          'Demo withdrawal of ৳${_formatAmount(amount)} completed.',
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _olive,
                        foregroundColor: _surface,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Withdraw',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPaymentNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _paleOlive,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: _olive,
          ),
          SizedBox(width: 9),
          Expanded(
            child: Text(
              'This is a prototype wallet. Real bKash, Nagad or bank transactions will be integrated later.',
              style: TextStyle(
                fontSize: 10.5,
                height: 1.45,
                color: _mutedText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSheetHandle() {
    return Center(
      child: Container(
        width: 42,
        height: 4,
        decoration: BoxDecoration(
          color: _border,
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );
  }

  String _formatAmount(double amount) {
    if (amount == amount.roundToDouble()) {
      return amount.toStringAsFixed(0);
    }

    return amount.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    final visibleTransactions = filteredTransactions;

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: Icon(
            Icons.arrow_back_rounded,
            color: _deepOlive,
          ),
        ),
        title: Text(
          'Wallet',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: _deepOlive,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  20,
                  8,
                  20,
                  30,
                ),
                children: [
                  _buildBalanceCard(),
                  const SizedBox(height: 18),
                  _buildSummaryCards(),
                  const SizedBox(height: 27),
                  _buildTransactionHeader(),
                  const SizedBox(height: 14),
                  _buildFilters(),
                  const SizedBox(height: 16),
                  if (visibleTransactions.isEmpty)
                    _buildEmptyTransactions()
                  else
                    ...visibleTransactions.map(
                      (transaction) => Padding(
                        padding: const EdgeInsets.only(
                          bottom: 10,
                        ),
                        child: _buildTransactionCard(
                          transaction,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBalanceCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: _deepOlive,
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x25000000),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Row(
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,
                color: _softOlive,
                size: 21,
              ),
              SizedBox(width: 8),
              Text(
                'Available Balance',
                style: TextStyle(
                  fontSize: 12,
                  color: _softOlive,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '৳${_formatAmount(availableBalance)}',
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w700,
              color: _surface,
            ),
          ),
          const SizedBox(height: 5),
           Text(
            'Wastealth Wallet',
            style: TextStyle(
              fontSize: 10.5,
              color: _softOlive,
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _buildWalletActionButton(
                  icon: Icons.add_rounded,
                  label: 'Add Money',
                  onTap: _showAddMoneySheet,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildWalletActionButton(
                  icon: Icons.north_east_rounded,
                  label: 'Withdraw',
                  onTap: _showWithdrawSheet,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWalletActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      height: 48,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(
          icon,
          size: 18,
        ),
        label: Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: _surface,
          foregroundColor: _deepOlive,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCards() {
    return Row(
      children: [
        Expanded(
          child: _buildSummaryCard(
            icon: Icons.south_west_rounded,
            title: 'Total Earned',
            value: '৳${_formatAmount(totalEarned)}',
            backgroundColor: _softOlive,
            iconColor: _olive,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: _buildSummaryCard(
            icon: Icons.north_east_rounded,
            title: 'Total Spent',
            value: '৳${_formatAmount(totalSpent)}',
            backgroundColor: _sand,
            iconColor: _deepOlive,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard({
    required IconData icon,
    required String title,
    required String value,
    required Color backgroundColor,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(radius: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              size: 19,
              color: iconColor,
            ),
          ),
          const SizedBox(height: 13),
          Text(
            title,
            style: TextStyle(
              fontSize: 10.5,
              color: _mutedText,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: _deepOlive,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionHeader() {
    return Row(
      children: [
         Expanded(
          child: Text(
            'Transactions',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: _deepOlive,
            ),
          ),
        ),
        Text(
          '${transactions.length} total',
          style: TextStyle(
            fontSize: 10.5,
            color: _mutedText,
          ),
        ),
      ],
    );
  }

  Widget _buildFilters() {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: filters.length,
        separatorBuilder: (context, index) {
          return const SizedBox(width: 8);
        },
        itemBuilder: (context, index) {
          final filter = filters[index];
          final selected = selectedFilter == filter;

          return GestureDetector(
            onTap: () {
              setState(() {
                selectedFilter = filter;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(
                milliseconds: 180,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 9,
              ),
              decoration: BoxDecoration(
                color: selected ? _olive : _surface,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: selected ? _olive : _border,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x10000000),
                    blurRadius: 9,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Text(
                filter,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: selected ? _surface : _mutedText,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTransactionCard(
    _WalletTransaction transaction,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(radius: 20),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: transaction.isCredit
                  ? _softOlive
                  : _sand,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              transaction.isCredit
                  ? Icons.south_west_rounded
                  : Icons.north_east_rounded,
              size: 20,
              color: transaction.isCredit
                  ? _olive
                  : _deepOlive,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _deepOlive,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  transaction.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: _mutedText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  transaction.date,
                  style: TextStyle(
                    fontSize: 9.5,
                    color: _mutedText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '${transaction.isCredit ? '+' : '-'}৳${_formatAmount(transaction.amount)}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: transaction.isCredit
                  ? _olive
                  : _deepOlive,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyTransactions() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        vertical: 45,
        horizontal: 25,
      ),
      decoration: _cardDecoration(radius: 22),
      child: Column(
        children: [
          Container(
            width: 75,
            height: 75,
            decoration: BoxDecoration(
              color: _softOlive,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.receipt_long_outlined,
              size: 34,
              color: _olive,
            ),
          ),
          const SizedBox(height: 16),
           Text(
            'No transactions found',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: _deepOlive,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            selectedFilter == 'All'
                ? 'Your wallet activity will appear here.'
                : (AppLanguage.isBangla ? '$selectedFilter ধরনের কোনো লেনদেন নেই।' : 'No $selectedFilter transactions yet.'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              height: 1.5,
              color: _mutedText,
            ),
          ),
        ],
      ),
    );
  }
}

class _WalletTransaction {
  final String title;
  final String subtitle;
  final double amount;
  final String date;
  final String type;
  final bool isCredit;

  const _WalletTransaction({
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.date,
    required this.type,
    required this.isCredit,
  });
}
