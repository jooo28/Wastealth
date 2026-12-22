// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../../core/constants/app_appearance.dart';
import '../../core/localization/app_language.dart';
import '../../core/localization/ui_translations.dart';

import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';

class PaymentMethodsScreen extends StatefulWidget {
  const PaymentMethodsScreen({super.key});

  @override
  State<PaymentMethodsScreen> createState() =>
      _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends State<PaymentMethodsScreen> {
  static Color get _background => AppAppearance.color(0xFFF3EBDD);
  static Color get _surface => AppAppearance.color(0xFFF8F2E8);
  static Color get _olive => AppAppearance.color(0xFF596047);
  static Color get _deepOlive => AppAppearance.color(0xFF343A2B);
  static Color get _softOlive => AppAppearance.color(0xFFD9D7C4);
  static Color get _paleOlive => AppAppearance.color(0xFFE8E4D5);
  static Color get _sand => AppAppearance.color(0xFFE5D4BC);
  static Color get _warmGold => AppAppearance.color(0xFFC5A56A);
  static Color get _mutedText => AppAppearance.color(0xFF777468);
  static Color get _border => AppAppearance.color(0xFFDCD1C1);
  static Color get _danger => AppAppearance.color(0xFF9A5A50);
  static Color get _dangerLight => AppAppearance.color(0xFFF1D9D3);

  final List<_PaymentMethod> paymentMethods = [
    _PaymentMethod(
      id: 'cash',
      name: 'Cash',
      details: 'Pay during pickup or delivery',
      icon: Icons.payments_outlined,
      type: 'Cash',
      isDefault: true,
    ),
    _PaymentMethod(
      id: 'bkash',
      name: 'bKash',
      details: '01•••••••21',
      icon: Icons.phone_android_rounded,
      type: 'Mobile Banking',
      isDefault: false,
    ),
    _PaymentMethod(
      id: 'nagad',
      name: 'Nagad',
      details: '01•••••••84',
      icon: Icons.smartphone_rounded,
      type: 'Mobile Banking',
      isDefault: false,
    ),
  ];

  BoxDecoration _cardDecoration({
    Color? color,
    double radius = 20,
    Color? borderColor,
  }) {
    color ??= _surface;
    borderColor ??= _border;
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor),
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

  void _setDefault(_PaymentMethod method) {
    setState(() {
      for (final item in paymentMethods) {
        item.isDefault = false;
      }
      method.isDefault = true;
    });

    _showMessage((AppLanguage.isBangla ? '${method.name} এখন আপনার ডিফল্ট পেমেন্ট পদ্ধতি।' : '${method.name} is now your default payment method.'));
  }

  void _deleteMethod(_PaymentMethod method) {
    if (method.id == 'cash') {
      _showMessage('Cash payment cannot be removed.');
      return;
    }

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _background,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
          ),
          icon: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: _dangerLight,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.delete_outline_rounded,
              color: _danger,
              size: 27,
            ),
          ),
          title: Text(
            'Remove Payment Method?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: _deepOlive,
            ),
          ),
          content: Text(
            (AppLanguage.isBangla ? 'আপনি কি নিশ্চিতভাবে ${method.name} সরাতে চান?' : 'Are you sure you want to remove ${method.name}?'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: _mutedText,
            ),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: Text(
                'Cancel',
                style: TextStyle(color: _mutedText),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);

                final wasDefault = method.isDefault;

                setState(() {
                  paymentMethods.remove(method);

                  if (wasDefault && paymentMethods.isNotEmpty) {
                    paymentMethods.first.isDefault = true;
                  }
                });

                _showMessage((AppLanguage.isBangla ? '${method.name} সরানো হয়েছে।' : '${method.name} removed.'));
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _danger,
                foregroundColor: _surface,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
              child: const Text('Remove'),
            ),
          ],
        );
      },
    );
  }

  Widget _sheetContainer({
    required Widget child,
    bool scrollControlled = false,
    BuildContext? sheetContext,
  }) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: scrollControlled && sheetContext != null
            ? MediaQuery.of(sheetContext).viewInsets.bottom
            : 0,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
        decoration: BoxDecoration(
          color: _background,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(32),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(child: child),
        ),
      ),
    );
  }

  void _showMethodOptions(_PaymentMethod method) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return _sheetContainer(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildSheetHandle(),
              const SizedBox(height: 20),
              Row(
                children: [
                  _buildPaymentIcon(method),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          method.name,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: _deepOlive,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          method.details,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: _mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (!method.isDefault)
                _buildOptionTile(
                  icon: Icons.check_circle_outline_rounded,
                  title: 'Set as Default',
                  onTap: () {
                    Navigator.pop(bottomSheetContext);
                    _setDefault(method);
                  },
                ),
              if (method.id != 'cash')
                _buildOptionTile(
                  icon: Icons.edit_outlined,
                  title: 'Edit Payment Method',
                  onTap: () {
                    Navigator.pop(bottomSheetContext);
                    _showMessage(
                      'Editing saved payment methods will be connected later.',
                    );
                  },
                ),
              if (method.id != 'cash')
                _buildOptionTile(
                  icon: Icons.delete_outline_rounded,
                  title: 'Remove Payment Method',
                  danger: true,
                  onTap: () {
                    Navigator.pop(bottomSheetContext);
                    _deleteMethod(method);
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  void _showAddPaymentMethod() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return _sheetContainer(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSheetHandle(),
              const SizedBox(height: 22),
               Text(
                'Add Payment Method',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  color: _deepOlive,
                ),
              ),
              const SizedBox(height: 6),
               Text(
                'Choose how you would like to pay or receive money.',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: _mutedText,
                ),
              ),
              const SizedBox(height: 20),
              _buildAddMethodTile(
                icon: Icons.phone_android_rounded,
                title: 'bKash',
                subtitle: 'Connect a bKash account',
                onTap: () {
                  Navigator.pop(bottomSheetContext);
                  _showMobileAccountForm('bKash');
                },
              ),
              const SizedBox(height: 10),
              _buildAddMethodTile(
                icon: Icons.smartphone_rounded,
                title: 'Nagad',
                subtitle: 'Connect a Nagad account',
                onTap: () {
                  Navigator.pop(bottomSheetContext);
                  _showMobileAccountForm('Nagad');
                },
              ),
              const SizedBox(height: 10),
              _buildAddMethodTile(
                icon: Icons.account_balance_outlined,
                title: 'Bank Account',
                subtitle: 'Add bank withdrawal details',
                onTap: () {
                  Navigator.pop(bottomSheetContext);
                  _showBankAccountForm();
                },
              ),
              const SizedBox(height: 18),
              _buildSecurityNotice(),
            ],
          ),
        );
      },
    );
  }

  InputDecoration _fieldDecoration({
    required String label,
    required String hint,
    required IconData icon,
    bool hideCounter = false,
  }) {
    return InputDecoration(
      labelText: UiTranslations.translate(label),
      hintText: UiTranslations.translate(hint),
      counterText: hideCounter ? '' : null,
      labelStyle: TextStyle(color: _mutedText),
      hintStyle: TextStyle(color: _mutedText),
      prefixIcon: Icon(icon, color: _olive),
      filled: true,
      fillColor: _surface,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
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
          width: 1.3,
        ),
      ),
    );
  }

  Widget _primaryButton({
    required String label,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: _olive,
          foregroundColor: _surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  void _showMobileAccountForm(String provider) {
    final TextEditingController numberController =
        TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return _sheetContainer(
          scrollControlled: true,
          sheetContext: bottomSheetContext,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSheetHandle(),
              const SizedBox(height: 22),
              Text(
                (AppLanguage.isBangla ? '$provider যোগ করুন' : 'Add $provider'),
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  color: _deepOlive,
                ),
              ),
              const SizedBox(height: 6),
               Text(
                'Enter a mobile number for this prototype payment method.',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: _mutedText,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: numberController,
                keyboardType: TextInputType.phone,
                maxLength: 11,
                decoration: _fieldDecoration(
                  label: 'Mobile Number',
                  hint: '01XXXXXXXXX',
                  icon: Icons.phone_outlined,
                  hideCounter: true,
                ),
              ),
              const SizedBox(height: 16),
              _buildSecurityNotice(),
              const SizedBox(height: 20),
              _primaryButton(
                label: 'Add Method',
                onPressed: () {
                  final number = numberController.text.trim();

                  if (number.length != 11 ||
                      !number.startsWith('01')) {
                    _showMessage(
                      'Please enter a valid 11-digit mobile number.',
                    );
                    return;
                  }

                  Navigator.pop(bottomSheetContext);

                  setState(() {
                    paymentMethods.add(
                      _PaymentMethod(
                        id: '${provider.toLowerCase()}_${DateTime.now().millisecondsSinceEpoch}',
                        name: provider,
                        details: _maskPhoneNumber(number),
                        icon: provider == 'bKash'
                            ? Icons.phone_android_rounded
                            : Icons.smartphone_rounded,
                        type: 'Mobile Banking',
                        isDefault: false,
                      ),
                    );
                  });

                  _showMessage(
                    '$provider added to your prototype payment methods.',
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showBankAccountForm() {
    final TextEditingController bankController =
        TextEditingController();
    final TextEditingController accountController =
        TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return _sheetContainer(
          scrollControlled: true,
          sheetContext: bottomSheetContext,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSheetHandle(),
              const SizedBox(height: 22),
               Text(
                'Add Bank Account',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  color: _deepOlive,
                ),
              ),
              const SizedBox(height: 6),
               Text(
                'Use demo information only while developing the prototype.',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: _mutedText,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: bankController,
                decoration: _fieldDecoration(
                  label: 'Bank Name',
                  hint: 'Example Bank',
                  icon: Icons.account_balance_outlined,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: accountController,
                keyboardType: TextInputType.number,
                decoration: _fieldDecoration(
                  label: 'Account Number',
                  hint: 'Demo account number',
                  icon: Icons.numbers_rounded,
                ),
              ),
              const SizedBox(height: 16),
              _buildSecurityNotice(),
              const SizedBox(height: 20),
              _primaryButton(
                label: 'Add Account',
                onPressed: () {
                  final bankName = bankController.text.trim();
                  final accountNumber =
                      accountController.text.trim();

                  if (bankName.isEmpty ||
                      accountNumber.length < 4) {
                    _showMessage(
                      'Please enter valid demo bank information.',
                    );
                    return;
                  }

                  Navigator.pop(bottomSheetContext);

                  setState(() {
                    paymentMethods.add(
                      _PaymentMethod(
                        id: 'bank_${DateTime.now().millisecondsSinceEpoch}',
                        name: bankName,
                        details:
                            'Account ••••${accountNumber.substring(accountNumber.length - 4)}',
                        icon: Icons.account_balance_outlined,
                        type: 'Bank Account',
                        isDefault: false,
                      ),
                    );
                  });

                  _showMessage('Demo bank account added.');
                },
              ),
            ],
          ),
        );
      },
    );
  }

  String _maskPhoneNumber(String number) {
    if (number.length < 4) {
      return number;
    }

    return '${number.substring(0, 2)}•••••••${number.substring(number.length - 2)}';
  }

  Widget _buildSecurityNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _paleOlive,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.shield_outlined,
            size: 18,
            color: _olive,
          ),
          SizedBox(width: 9),
          Expanded(
            child: Text(
              'Prototype only. Do not enter real PINs, OTPs, passwords or sensitive banking credentials.',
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

  Widget _buildOptionTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool danger = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            decoration: _cardDecoration(
              radius: 18,
              color: danger ? _dangerLight : _surface,
              borderColor: danger
                  ? _danger.withValues(alpha: 0.18)
                  : _border,
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: danger ? _dangerLight : _softOlive,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: danger ? _danger : _olive,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: danger ? _danger : _deepOlive,
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: danger ? _danger : _mutedText,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAddMethodTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(19),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: _cardDecoration(radius: 19),
          child: Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: _softOlive,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  icon,
                  color: _olive,
                  size: 21,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: _deepOlive,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: _mutedText,
                      ),
                    ),
                  ],
                ),
              ),
               Icon(
                Icons.add_circle_outline_rounded,
                color: _olive,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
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
          'Payment Methods',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: _deepOlive,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 35),
          children: [
             Text(
              'How you pay',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w700,
                color: _deepOlive,
              ),
            ),
            const SizedBox(height: 7),
             Text(
              'Manage payment methods for marketplace purchases and earnings.',
              style: TextStyle(
                fontSize: 12.5,
                height: 1.5,
                color: _mutedText,
              ),
            ),
            const SizedBox(height: 24),
            _buildDefaultMethodCard(),
            const SizedBox(height: 28),
            Row(
              children: [
                 Expanded(
                  child: Text(
                    'Saved Methods',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: _deepOlive,
                    ),
                  ),
                ),
                Text(
                  (AppLanguage.isBangla ? '${paymentMethods.length}টি পদ্ধতি' : '${paymentMethods.length} methods'),
                  style: TextStyle(
                    fontSize: 10.5,
                    color: _mutedText,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 13),
            ...paymentMethods.map(
              (method) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _buildMethodCard(method),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 53,
              child: ElevatedButton.icon(
                onPressed: _showAddPaymentMethod,
                icon: const Icon(
                  Icons.add_rounded,
                  size: 20,
                ),
                label: const Text(
                  'Add Payment Method',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _olive,
                  foregroundColor: _surface,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            _buildSecurityNotice(),
          ],
        ),
      ),
    );
  }

  Widget _buildDefaultMethodCard() {
    _PaymentMethod? defaultMethod;

    for (final method in paymentMethods) {
      if (method.isDefault) {
        defaultMethod = method;
        break;
      }
    }

    if (defaultMethod == null) {
      return const SizedBox.shrink();
    }

    final method = defaultMethod;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: _deepOlive,
        borderRadius: BorderRadius.circular(27),
        boxShadow: const [
          BoxShadow(
            color: Color(0x25000000),
            blurRadius: 25,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 53,
            height: 53,
            decoration: BoxDecoration(
              color: _surface.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              method.icon,
              size: 25,
              color: _surface,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                 Text(
                  'DEFAULT PAYMENT',
                  style: TextStyle(
                    fontSize: 9,
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w600,
                    color: _warmGold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  method.name,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: _surface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  method.details,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: _softOlive,
                  ),
                ),
              ],
            ),
          ),
           Icon(
            Icons.verified_rounded,
            size: 22,
            color: _warmGold,
          ),
        ],
      ),
    );
  }

  Widget _buildMethodCard(_PaymentMethod method) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          _showMethodOptions(method);
        },
        borderRadius: BorderRadius.circular(21),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: _cardDecoration(
            radius: 21,
            borderColor: method.isDefault
                ? _olive.withValues(alpha: 0.35)
                : _border,
          ),
          child: Row(
            children: [
              _buildPaymentIcon(method),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            method.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: _deepOlive,
                            ),
                          ),
                        ),
                        if (method.isDefault) ...[
                          const SizedBox(width: 7),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _softOlive,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Default',
                              style: TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w600,
                                color: _olive,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      method.details,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: _mutedText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      method.type,
                      style: TextStyle(
                        fontSize: 9.5,
                        color: _mutedText,
                      ),
                    ),
                  ],
                ),
              ),
               Icon(
                Icons.more_vert_rounded,
                size: 21,
                color: _mutedText,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentIcon(_PaymentMethod method) {
    Color background;
    Color foreground;

    switch (method.type) {
      case 'Cash':
        background = _softOlive;
        foreground = _olive;
        break;
      case 'Mobile Banking':
        background = _sand;
        foreground = _deepOlive;
        break;
      case 'Bank Account':
        background = _paleOlive;
        foreground = _olive;
        break;
      default:
        background = _softOlive;
        foreground = _mutedText;
    }

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(
        method.icon,
        size: 22,
        color: foreground,
      ),
    );
  }
}

class _PaymentMethod {
  final String id;
  final String name;
  final String details;
  final IconData icon;
  final String type;
  bool isDefault;

  _PaymentMethod({
    required this.id,
    required this.name,
    required this.details,
    required this.icon,
    required this.type,
    required this.isDefault,
  });
}
