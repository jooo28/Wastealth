// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../../core/widgets/wastealth_brand.dart';
import '../../core/constants/app_appearance.dart';
import '../../core/localization/localized_text.dart';

import 'package:flutter/material.dart' hide Text, Icon;

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static Color get _background => AppAppearance.color(0xFFF3EBDD);
  static Color get _surface => AppAppearance.color(0xFFF8F2E8);
  static Color get _surfaceDark => AppAppearance.color(0xFFE7DCCB);
  static Color get _olive => AppAppearance.color(0xFF596047);
  static Color get _deepOlive => AppAppearance.color(0xFF343A2B);
  static Color get _softOlive => AppAppearance.color(0xFFD9D7C4);
  static Color get _paleOlive => AppAppearance.color(0xFFE8E4D5);
  static Color get _sand => AppAppearance.color(0xFFE5D4BC);
  static Color get _warmGold => AppAppearance.color(0xFFC5A56A);
  static Color get _mutedText => AppAppearance.color(0xFF777468);
  static Color get _border => AppAppearance.color(0xFFDCD1C1);
  static Color get _danger => AppAppearance.color(0xFF9A5A50);

  BoxDecoration _cardDecoration({
    Color? color,
    double radius = 23,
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
        title: AboutLocalizedText(
          'About Wastealth',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: _deepOlive,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 35),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeroSection(),
              const SizedBox(height: 24),

              _buildSectionTitle(
                icon: Icons.auto_awesome_outlined,
                title: 'What is Wastealth?',
              ),
              const SizedBox(height: 11),
              _buildWhiteCard(
                child: AboutLocalizedText(
                  'Wastealth is an independent digital campus marketplace for Jagannath University students. Sell unused items, buy affordable pre-owned essentials and lend or borrow useful products without payment or deposit. Together, we can build a more sustainable campus.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.65,
                    color: _mutedText,
                  ),
                ),
              ),

              const SizedBox(height: 26),
              _buildSectionTitle(
                icon: Icons.report_problem_outlined,
                title: 'Our Inspiration',
              ),
              const SizedBox(height: 11),
              _buildProblemCard(),

              const SizedBox(height: 26),
              _buildSectionTitle(
                icon: Icons.lightbulb_outline_rounded,
                title: 'Our Solution',
              ),
              const SizedBox(height: 11),
              _buildSolutionCard(),

              const SizedBox(height: 26),
              _buildSectionTitle(
                icon: Icons.route_outlined,
                title: 'How It Works',
              ),
              const SizedBox(height: 14),
              _buildHowItWorks(),

              const SizedBox(height: 27),
              _buildSectionTitle(
                icon: Icons.category_outlined,
                title: 'Supported Categories',
              ),
              const SizedBox(height: 13),
              _buildMaterials(),

              const SizedBox(height: 27),
              _buildCircularEconomyCard(),

              const SizedBox(height: 27),
              _buildSectionTitle(
                icon: Icons.favorite_outline_rounded,
                title: 'Why Wastealth?',
              ),
              const SizedBox(height: 12),
              _buildBenefits(),

              const SizedBox(height: 27),
              _buildSectionTitle(
                icon: Icons.groups_outlined,
                title: 'Our Features & Core Values',
              ),
              const SizedBox(height: 11),
              _buildWhiteCard(
                child: AboutLocalizedText(
                  'Student verification, free lending, QR/PIN confirmation, student communication, mutual reviews, Bengali and English, and Light/Dark/System appearance support a connected campus. Our values are collaboration, environmental responsibility, affordability, transparency, resource reuse and respect for privacy.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.65,
                    color: _mutedText,
                  ),
                ),
              ),
              const SizedBox(height: 27),
              _buildMissionCard(),

              const SizedBox(height: 20),
              _buildPrototypeNotice(),

              const SizedBox(height: 28),
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 25, 22, 24),
      decoration: _cardDecoration(
        color: _surfaceDark,
        radius: 28,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            right: -45,
            top: -55,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                color: _softOlive.withValues(alpha: 0.6),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            children: [
              Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  color: _softOlive,
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(color: _border),
                ),
                child: const Center(child: WastealthBrandMark(size: 62)),
              ),
              const SizedBox(height: 12),
              Image.asset('assets/images/jnu_emblem.png', width: 54, height: 54, fit: BoxFit.contain),
              const SizedBox(height: 12),
               AboutLocalizedText(
                'Wastealth',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Erhofa',
                  fontSize: 27,
                  fontWeight: FontWeight.w700,
                  color: _deepOlive,
                ),
              ),
              const SizedBox(height: 6),
               AboutLocalizedText(
                'Where Waste Finds Value.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: _olive,
                ),
              ),
              const SizedBox(height: 13),
               AboutLocalizedText(
                'Made for Jagannath University students. Buy, sell, lend, borrow and reuse.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.5,
                  color: _mutedText,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle({
    required IconData icon,
    required String title,
  }) {
    return Row(
      children: [
        Container(
          width: 37,
          height: 37,
          decoration: BoxDecoration(
            color: _softOlive,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            icon,
            size: 19,
            color: _olive,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: AboutLocalizedText(
            title,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: _deepOlive,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWhiteCard({
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: child,
    );
  }

  Widget _buildProblemCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(
        color: _sand,
        radius: 22,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AboutLocalizedText(
            'One student’s unused item can be another student’s essential resource.',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _danger,
            ),
          ),
          SizedBox(height: 10),
          AboutLocalizedText(
            'At Jagannath University, students often have spare books, calculators, devices, clothes and everyday essentials that can help classmates and juniors.',
            style: TextStyle(
              fontSize: 12,
              height: 1.6,
              color: _textColor,
            ),
          ),
          SizedBox(height: 11),
          AboutLocalizedText(
            'Wastealth is inspired by the belief that student collaboration, reuse and responsible exchanges can make academic life easier and more affordable.',
            style: TextStyle(
              fontSize: 12,
              height: 1.6,
              color: _textColor,
            ),
          ),
        ],
      ),
    );
  }

  static Color get _textColor => AppAppearance.color(0xFF34372E);

  Widget _buildSolutionCard() {
    return _buildWhiteCard(
      child: Column(
        children: [
          _solutionRow(
            Icons.sell_outlined,
            'List',
            'Verified students can list pre-owned items for sale or offer useful items for free lending.',
          ),
          _smallDivider(),
          _solutionRow(
            Icons.search_rounded,
            'Discover',
            'Find affordable items or borrow temporary necessities from fellow JnU students.',
          ),
          _smallDivider(),
          _solutionRow(
            Icons.chat_bubble_outline_rounded,
            'Connect',
            'Buyers, sellers, lenders and borrowers communicate through the marketplace.',
          ),
          _smallDivider(),
          _solutionRow(
            Icons.handshake_outlined,
            'Exchange & Share',
            'Agree on a safe campus exchange. Lending uses one-time QR or PIN confirmation for handover and return.',
          ),
          _smallDivider(),
          _solutionRow(
            Icons.autorenew_rounded,
            'Reuse',
            'Keep useful resources in circulation and reduce unnecessary campus waste.',
          ),
        ],
      ),
    );
  }

  Widget _solutionRow(
    IconData icon,
    String title,
    String description,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _softOlive,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              icon,
              size: 20,
              color: _olive,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AboutLocalizedText(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _deepOlive,
                  ),
                ),
                const SizedBox(height: 3),
                AboutLocalizedText(
                  description,
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.5,
                    color: _mutedText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _smallDivider() {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 7),
      child: Divider(
        height: 1,
        color: _border,
      ),
    );
  }

  Widget _buildHowItWorks() {
    final steps = [
      const _AboutStep(
        number: '01',
        title: 'List an Item',
        description:
            'Verify your student identity, then create a sale or free lending listing with accurate item details.',
      ),
      const _AboutStep(
        number: '02',
        title: 'Find a Match',
        description:
            'Browse Buy/Sell or Lend/Borrow. Post a need if you cannot find a suitable item.',
      ),
      const _AboutStep(
        number: '03',
        title: 'Connect',
        description:
            'Discuss the item with a fellow student and agree on the order or borrowing duration.',
      ),
      const _AboutStep(
        number: '04',
        title: 'Handover & Return',
        description:
            'Meet at a safe, permitted location. Inspect the item and use the lending QR/PIN only for actual handover or return.',
      ),
      const _AboutStep(
        number: '05',
        title: 'Create Value',
        description:
            'Complete the exchange responsibly, return borrowed items on time and rate genuine experiences.',
      ),
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 12),
      decoration: _cardDecoration(),
      child: Column(
        children: List.generate(
          steps.length,
          (index) {
            final step = steps[index];

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Container(
                      width: 45,
                      height: 45,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: index == steps.length - 1
                            ? _warmGold
                            : _olive,
                        shape: BoxShape.circle,
                      ),
                      child: AboutLocalizedText(
                        step.number,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _surface,
                        ),
                      ),
                    ),
                    if (index != steps.length - 1)
                      Container(
                        width: 2,
                        height: 53,
                        color: _softOlive,
                      ),
                  ],
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(
                      top: 2,
                      bottom: 18,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AboutLocalizedText(
                          step.title,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: _deepOlive,
                          ),
                        ),
                        const SizedBox(height: 4),
                        AboutLocalizedText(
                          step.description,
                          style: TextStyle(
                            fontSize: 10.5,
                            height: 1.45,
                            color: _mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildMaterials() {
    const materials = [
      _MaterialItem(
        'Plastic',
        Icons.local_drink_outlined,
      ),
      _MaterialItem(
        'Paper',
        Icons.article_outlined,
      ),
      _MaterialItem(
        'Metal',
        Icons.build_outlined,
      ),
      _MaterialItem(
        'Glass',
        Icons.wine_bar_outlined,
      ),
      _MaterialItem(
        'E-Waste',
        Icons.devices_other_outlined,
      ),
      _MaterialItem(
        'Textile',
        Icons.checkroom_outlined,
      ),
      _MaterialItem(
        'Organic',
        Icons.eco_outlined,
      ),
      _MaterialItem(
        'Industrial',
        Icons.factory_outlined,
      ),
    ];

    return GridView.builder(
      itemCount: materials.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 9,
        mainAxisSpacing: 9,
        childAspectRatio: 0.88,
      ),
      itemBuilder: (context, index) {
        final material = materials[index];

        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 4,
            vertical: 10,
          ),
          decoration: _cardDecoration(
            radius: 17,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                material.icon,
                size: 23,
                color: _olive,
              ),
              const SizedBox(height: 7),
              AboutLocalizedText(
                material.name,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  color: _deepOlive,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCircularEconomyCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(
        color: _sand,
        radius: 24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Row(
            children: [
              Icon(
                Icons.autorenew_rounded,
                size: 28,
                color: _olive,
              ),
              SizedBox(width: 10),
              Expanded(
                child: AboutLocalizedText(
                  'Supporting a Circular Economy',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: _deepOlive,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
           AboutLocalizedText(
            'A circular campus keeps useful items in circulation instead of discarding them. Sharing and reuse can reduce unnecessary spending and waste at Jagannath University.',
            style: TextStyle(
              fontSize: 11.5,
              height: 1.55,
              color: _mutedText,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _circleStep(
                Icons.delete_outline_rounded,
                'Waste',
              ),
              _arrow(),
              _circleStep(
                Icons.handshake_outlined,
                'Match',
              ),
              _arrow(),
              _circleStep(
                Icons.recycling_rounded,
                'Reuse',
              ),
              _arrow(),
              _circleStep(
                Icons.auto_awesome_rounded,
                'Value',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _circleStep(
    IconData icon,
    String label,
  ) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: _surface.withValues(alpha: 0.85),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 20,
              color: _olive,
            ),
          ),
          const SizedBox(height: 6),
          AboutLocalizedText(
            label,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w600,
              color: _deepOlive,
            ),
          ),
        ],
      ),
    );
  }

  Widget _arrow() {
    return Padding(
      padding: EdgeInsets.only(bottom: 19),
      child: Icon(
        Icons.arrow_forward_rounded,
        size: 14,
        color: _olive,
      ),
    );
  }

  Widget _buildBenefits() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _benefitCard(
                Icons.payments_outlined,
                'Create Value',
                'Students can earn from unused items and help classmates save money.',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _benefitCard(
                Icons.factory_outlined,
                'Free Sharing',
                'Borrow useful items without rent or deposit when you need them temporarily.',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _benefitCard(
                Icons.eco_outlined,
                'Reduce Waste',
                'Reuse books, bags and devices instead of adding to campus waste.',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _benefitCard(
                Icons.groups_outlined,
                'Student Community',
                'Connect JnU students through verified marketplace activity, respectful communication and honest ratings.',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _benefitCard(
    IconData icon,
    String title,
    String description,
  ) {
    return Container(
      constraints: const BoxConstraints(
        minHeight: 148,
      ),
      padding: const EdgeInsets.all(15),
      decoration: _cardDecoration(
        radius: 21,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 39,
            height: 39,
            decoration: BoxDecoration(
              color: _softOlive,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              size: 19,
              color: _olive,
            ),
          ),
          const SizedBox(height: 10),
          AboutLocalizedText(
            title,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: _deepOlive,
            ),
          ),
          const SizedBox(height: 4),
          AboutLocalizedText(
            description,
            style: TextStyle(
              fontSize: 9.5,
              height: 1.45,
              color: _mutedText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMissionCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(21),
      decoration: _cardDecoration(
        color: _deepOlive,
        radius: 25,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.flag_outlined,
            size: 29,
            color: _warmGold,
          ),
          SizedBox(height: 12),
          AboutLocalizedText(
            'Our Mission',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: _surface,
            ),
          ),
          SizedBox(height: 8),
          AboutLocalizedText(
            'Our mission is to build an affordable, collaborative and responsible marketplace for Jagannath University students. Our vision is a greener campus where reuse replaces waste, sharing reduces unnecessary expenses and student collaboration creates lasting value.',
            style: TextStyle(
              fontSize: 11.5,
              height: 1.6,
              color: _paleOlive,
            ),
          ),
          SizedBox(height: 14),
          AboutLocalizedText(
            'One Campus. One Community. Endless Possibilities.',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: _warmGold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrototypeNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _paleOlive,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.science_outlined,
            size: 20,
            color: _olive,
          ),
          SizedBox(width: 10),
          Expanded(
            child: AboutLocalizedText(
              'Wastealth is an independent student-focused academic project, not an official administrative service or institutionally endorsed platform of Jagannath University. Some payment and support features remain prototypes.',
              style: TextStyle(
                fontSize: 10.5,
                height: 1.5,
                color: _textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Center(
      child: Column(
        children: [
          Icon(
            Icons.recycling_rounded,
            size: 27,
            color: _olive,
          ),
          SizedBox(height: 7),
          AboutLocalizedText(
            'Wastealth',
            style: TextStyle(
                  fontFamily: 'Erhofa',
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _deepOlive,
            ),
          ),
          SizedBox(height: 3),
          AboutLocalizedText(
            'Where Waste Finds Value.',
            style: TextStyle(
              fontSize: 10.5,
              color: _mutedText,
            ),
          ),
          SizedBox(height: 7),
          AboutLocalizedText(
            'Version 1.0.0',
            style: TextStyle(
              fontSize: 9.5,
              color: _mutedText,
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutStep {
  final String number;
  final String title;
  final String description;

  const _AboutStep({
    required this.number,
    required this.title,
    required this.description,
  });
}

class _MaterialItem {
  final String name;
  final IconData icon;

  const _MaterialItem(
    this.name,
    this.icon,
  );
}


/// Screen-local translation keeps all existing layout and app logic unchanged.
/// Only visible labels are translated; the English originals remain intact.
class AboutLocalizedText extends StatelessWidget {
  const AboutLocalizedText(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  static const Map<String, String> _bn = {
    'About Wastealth': 'Wastealth সম্পর্কে',
    'What is Wastealth?': 'Wastealth কী?',

    'Our Solution': 'আমাদের সমাধান',
    'How It Works': 'যেভাবে কাজ করে',
    'Supported Categories': 'পণ্যের ক্যাটাগরি',
    'Why Wastealth?': 'কেন Wastealth?',
    'Where Waste Finds Value.': 'যেখানে বর্জ্য পায় নতুন মূল্য।',

    'List': 'তালিকাভুক্ত করুন',

    'Discover': 'খুঁজে দেখুন',

    'Connect': 'সংযুক্ত হোন',

    'Reuse': 'পুনরায় ব্যবহার',

    'List an Item': 'পণ্য যোগ করুন',

    'Find a Match': 'উপযুক্ত ক্রেতা খুঁজুন',

    'Create Value': 'মূল্য তৈরি করুন',

    'Plastic': 'প্লাস্টিক',
    'Paper': 'কাগজ',
    'Metal': 'ধাতু',
    'Glass': 'কাচ',
    'E-Waste': 'ই-বর্জ্য',
    'Textile': 'বস্ত্র',
    'Organic': 'জৈব বর্জ্য',
    'Industrial': 'শিল্প বর্জ্য',
    'Supporting a Circular Economy': 'চক্রাকার অর্থনীতিকে এগিয়ে নেওয়া',

    'Waste': 'বর্জ্য',
    'Match': 'সংযোগ',
    'Value': 'মূল্য',

    'Reduce Waste': 'বর্জ্য কমান',

    'Our Mission': 'আমাদের লক্ষ্য',

    'Version 1.0.0': 'সংস্করণ ১.০.০',
    'Wastealth is an independent digital campus marketplace for Jagannath University students. Sell unused items, buy affordable pre-owned essentials and lend or borrow useful products without payment or deposit. Together, we can build a more sustainable campus.': 'Wastealth জগন্নাথ বিশ্ববিদ্যালয়ের শিক্ষার্থীদের জন্য তৈরি একটি স্বতন্ত্র ডিজিটাল ক্যাম্পাস মার্কেটপ্লেস। অপ্রয়োজনীয় পণ্য বিক্রি করুন, সাশ্রয়ী মূল্যে ব্যবহৃত সামগ্রী কিনুন এবং কোনো অর্থ বা জামানত ছাড়াই প্রয়োজনীয় পণ্য ধার দিন বা নিন। একসঙ্গে আমরা একটি টেকসই ক্যাম্পাস গড়ে তুলতে পারি।',
    'Made for Jagannath University students. Buy, sell, lend, borrow and reuse.': 'জগন্নাথ বিশ্ববিদ্যালয়ের শিক্ষার্থীদের জন্য। কেনাবেচা, ধার দেওয়া-নেওয়া ও পুনর্ব্যবহার।',
    'Our Inspiration': 'আমাদের অনুপ্রেরণা',
    'One student’s unused item can be another student’s essential resource.': 'একজন শিক্ষার্থীর অব্যবহৃত পণ্য অন্য শিক্ষার্থীর প্রয়োজনীয় সম্পদ হতে পারে।',
    'At Jagannath University, students often have spare books, calculators, devices, clothes and everyday essentials that can help classmates and juniors.': 'জগন্নাথ বিশ্ববিদ্যালয়ের শিক্ষার্থীদের কাছে অনেক সময় অতিরিক্ত বই, ক্যালকুলেটর, যন্ত্র, পোশাক ও দৈনন্দিন সামগ্রী থাকে, যা সহপাঠী ও জুনিয়রদের কাজে লাগতে পারে।',
    'Wastealth is inspired by the belief that student collaboration, reuse and responsible exchanges can make academic life easier and more affordable.': 'সহপাঠীদের সহযোগিতা, পুনর্ব্যবহার ও দায়িত্বশীল বিনিময় শিক্ষাজীবনকে সহজ ও সাশ্রয়ী করতে পারে—এই বিশ্বাস থেকেই Wastealth-এর যাত্রা।',
    'Verified students can list pre-owned items for sale or offer useful items for free lending.': 'যাচাইকৃত শিক্ষার্থীরা ব্যবহৃত পণ্য বিক্রি বা বিনামূল্যে ধার দেওয়ার জন্য তালিকাভুক্ত করতে পারেন।',
    'Find affordable items or borrow temporary necessities from fellow JnU students.': 'জগন্নাথ বিশ্ববিদ্যালয়ের সহপাঠীদের কাছ থেকে সাশ্রয়ী পণ্য খুঁজুন বা সাময়িক প্রয়োজনীয় সামগ্রী ধার নিন।',
    'Buyers, sellers, lenders and borrowers communicate through the marketplace.': 'ক্রেতা, বিক্রেতা, ধারদাতা ও ধারগ্রহীতা মার্কেটপ্লেসে যোগাযোগ করেন।',
    'Exchange & Share': 'বিনিময় ও ভাগাভাগি',
    'Agree on a safe campus exchange. Lending uses one-time QR or PIN confirmation for handover and return.': 'নিরাপদ ক্যাম্পাস বিনিময়ের ব্যবস্থা করুন। ধার দেওয়া-নেওয়ায় হস্তান্তর ও ফেরত নিশ্চিত করতে একবার ব্যবহারযোগ্য কিউআর বা পিন ব্যবহৃত হয়।',
    'Keep useful resources in circulation and reduce unnecessary campus waste.': 'ব্যবহারযোগ্য সম্পদ কাজে লাগিয়ে ক্যাম্পাসের অপ্রয়োজনীয় বর্জ্য কমান।',
    'Verify your student identity, then create a sale or free lending listing with accurate item details.': 'শিক্ষার্থী পরিচয় যাচাই করে সঠিক পণ্যের তথ্যসহ বিক্রয় বা বিনামূল্যে ধার দেওয়ার তালিকা তৈরি করুন।',
    'Browse Buy/Sell or Lend/Borrow. Post a need if you cannot find a suitable item.': 'কেনা-বেচা বা ধার দেওয়া-নেওয়া অংশে পণ্য খুঁজুন। উপযুক্ত পণ্য না পেলে প্রয়োজন জানান।',
    'Discuss the item with a fellow student and agree on the order or borrowing duration.': 'সহপাঠীর সঙ্গে পণ্য নিয়ে আলোচনা করে অর্ডার বা ধার নেওয়ার সময়সীমা ঠিক করুন।',
    'Handover & Return': 'হস্তান্তর ও ফেরত',
    'Meet at a safe, permitted location. Inspect the item and use the lending QR/PIN only for actual handover or return.': 'নিরাপদ ও অনুমোদিত স্থানে দেখা করুন। পণ্য পরীক্ষা করে শুধু বাস্তব হস্তান্তর বা ফেরতের সময় ধারের কিউআর বা পিন ব্যবহার করুন।',
    'Complete the exchange responsibly, return borrowed items on time and rate genuine experiences.': 'দায়িত্বশীলভাবে বিনিময় সম্পন্ন করুন, ধার নেওয়া পণ্য সময়মতো ফেরত দিন এবং প্রকৃত অভিজ্ঞতা মূল্যায়ন করুন।',
    'A circular campus keeps useful items in circulation instead of discarding them. Sharing and reuse can reduce unnecessary spending and waste at Jagannath University.': 'চক্রাকার ক্যাম্পাসে ব্যবহারযোগ্য পণ্য ফেলে না দিয়ে দীর্ঘ সময় কাজে লাগানো হয়। ভাগাভাগি ও পুনর্ব্যবহার জগন্নাথ বিশ্ববিদ্যালয়ে অপ্রয়োজনীয় ব্যয় ও বর্জ্য কমাতে পারে।',
    'Students can earn from unused items and help classmates save money.': 'শিক্ষার্থীরা অব্যবহৃত পণ্য থেকে আয় করতে পারেন এবং সহপাঠীদের খরচ কমাতে সাহায্য করতে পারেন।',
    'Free Sharing': 'বিনামূল্যে ভাগাভাগি',
    'Borrow useful items without rent or deposit when you need them temporarily.': 'সাময়িক প্রয়োজনে ভাড়া বা জামানত ছাড়াই প্রয়োজনীয় পণ্য ধার নিন।',
    'Reuse books, bags and devices instead of adding to campus waste.': 'ক্যাম্পাসের বর্জ্য না বাড়িয়ে বই, ব্যাগ ও যন্ত্র পুনরায় ব্যবহার করুন।',
    'Student Community': 'শিক্ষার্থীসমাজ',
    'Connect JnU students through verified marketplace activity, respectful communication and honest ratings.': 'যাচাইকৃত মার্কেটপ্লেস কার্যক্রম, সম্মানজনক যোগাযোগ ও সৎ মূল্যায়নের মাধ্যমে জগন্নাথ বিশ্ববিদ্যালয়ের শিক্ষার্থীদের যুক্ত করুন।',
    'Our mission is to build an affordable, collaborative and responsible marketplace for Jagannath University students. Our vision is a greener campus where reuse replaces waste, sharing reduces unnecessary expenses and student collaboration creates lasting value.': 'আমাদের লক্ষ্য জগন্নাথ বিশ্ববিদ্যালয়ের শিক্ষার্থীদের জন্য সাশ্রয়ী, সহযোগিতামূলক ও দায়িত্বশীল মার্কেটপ্লেস গড়ে তোলা। আমাদের স্বপ্ন এমন একটি সবুজ ক্যাম্পাস, যেখানে অপচয়ের পরিবর্তে পুনর্ব্যবহার, অপ্রয়োজনীয় ব্যয়ের পরিবর্তে ভাগাভাগি এবং শিক্ষার্থীদের পারস্পরিক সহযোগিতা স্থায়ী মূল্য তৈরি করবে।',
    'One Campus. One Community. Endless Possibilities.': 'একটি ক্যাম্পাস, একটি শিক্ষার্থীসমাজ, অসীম সম্ভাবনা।',
    'Wastealth is an independent student-focused academic project, not an official administrative service or institutionally endorsed platform of Jagannath University. Some payment and support features remain prototypes.': 'Wastealth শিক্ষার্থীকেন্দ্রিক একটি স্বতন্ত্র শিক্ষামূলক প্রকল্প; এটি জগন্নাথ বিশ্ববিদ্যালয়ের আনুষ্ঠানিক প্রশাসনিক সেবা বা বিশ্ববিদ্যালয় অনুমোদিত প্ল্যাটফর্ম হিসেবে দাবি করে না। কিছু পেমেন্ট ও সহায়তা সুবিধা এখনো পরীক্ষামূলক।',
    'Student verification, free lending, QR/PIN confirmation, student communication, mutual reviews, Bengali and English, and Light/Dark/System appearance support a connected campus. Our values are collaboration, environmental responsibility, affordability, transparency, resource reuse and respect for privacy.': 'শিক্ষার্থী যাচাই, বিনামূল্যে ধার দেওয়া-নেওয়া, কিউআর বা পিন নিশ্চিতকরণ, সহপাঠীদের যোগাযোগ, পারস্পরিক মূল্যায়ন, বাংলা ও ইংরেজি এবং লাইট, ডার্ক ও সিস্টেম থিম একটি সংযুক্ত ক্যাম্পাস গড়তে সহায়তা করে। আমাদের মূল্যবোধ হলো সহযোগিতা, পরিবেশগত দায়িত্বশীলতা, সাশ্রয়ী শিক্ষাজীবন, স্বচ্ছতা, সম্পদের পুনর্ব্যবহার এবং গোপনীয়তার প্রতি সম্মান।',
    'Our Features & Core Values': 'আমাদের সুবিধা ও মূলনীতি',
  };

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    final isBangla = Localizations.localeOf(context).languageCode == 'bn';
    return Text(
      isBangla ? (_bn[data] ?? data) : data,
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}
