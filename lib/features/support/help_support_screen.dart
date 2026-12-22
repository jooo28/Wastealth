// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../../core/constants/app_appearance.dart';
import '../../core/localization/ui_translations.dart';

import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';

class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
  static Color get _background => AppAppearance.color(0xFFF3EBDD);
  static Color get _surface => AppAppearance.color(0xFFF8F2E8);
  static Color get _surfaceDark => AppAppearance.color(0xFFE7DCCB);
  static Color get _olive => AppAppearance.color(0xFF596047);
  static Color get _deepOlive => AppAppearance.color(0xFF343A2B);
  static Color get _softOlive => AppAppearance.color(0xFFD9D7C4);
  static Color get _paleOlive => AppAppearance.color(0xFFE8E4D5);
  static Color get _sand => AppAppearance.color(0xFFE5D4BC);
  
  static Color get _text => AppAppearance.color(0xFF34372E);
  static Color get _mutedText => AppAppearance.color(0xFF777468);
  static Color get _border => AppAppearance.color(0xFFDCD1C1);

  // Screen-specific translations. Original English strings remain stable for app logic.
  static const Map<String, String> _bnStrings = {
    'How do I sell a material?': 'আমি কীভাবে উপকরণ বিক্রি করব?',
    'Open the Sell tab, add the material information, quantity, price, location and available pickup or delivery options. Then publish your listing.': 'বিক্রি করুন ট্যাবে গিয়ে উপকরণের তথ্য, পরিমাণ, মূল্য, অবস্থান এবং সংগ্রহ বা সরবরাহের ব্যবস্থা লিখুন। তারপর আপনার বিজ্ঞাপন প্রকাশ করুন।',
    'How do I buy a listed material?': 'তালিকাভুক্ত উপকরণ কীভাবে কিনব?',
    'Browse materials from Home or Categories, open the item details and tap Buy Now. Review the order information, choose pickup or delivery and select a payment method.': 'হোম বা ক্যাটাগরি থেকে উপকরণ খুঁজুন, বিস্তারিত দেখুন এবং এখনই কিনুন চাপুন। অর্ডারের তথ্য যাচাই করে সংগ্রহ বা সরবরাহ এবং পেমেন্টের পদ্ধতি নির্বাচন করুন।',
    'Can I negotiate with a seller?': 'আমি কি বিক্রেতার সঙ্গে দাম নিয়ে আলোচনা করতে পারি?',
    'Yes. If a listing is marked as negotiable, you can use the marketplace chat to discuss the price and other details with the seller.': 'হ্যাঁ। কোনো উপকরণের দাম আলোচনাযোগ্য হলে মার্কেটপ্লেস চ্যাটে বিক্রেতার সঙ্গে মূল্য ও অন্যান্য বিষয় নিয়ে আলোচনা করতে পারবেন।',
    'How does pickup work?': 'নিজে সংগ্রহ করার ব্যবস্থা কীভাবে কাজ করে?',
    'If Buyer Pickup is available, the buyer and seller can coordinate the pickup details after the order is confirmed.': 'ক্রেতা নিজে সংগ্রহ করার সুবিধা থাকলে অর্ডার নিশ্চিত হওয়ার পর ক্রেতা ও বিক্রেতা সংগ্রহের বিস্তারিত ঠিক করতে পারবেন।',
    'How does delivery work?': 'সরবরাহের ব্যবস্থা কীভাবে কাজ করে?',
    'For listings where delivery is available, the buyer can select Delivery during checkout and provide a delivery address.': 'সরবরাহের সুবিধা থাকলে ক্রেতা অর্ডার করার সময় সরবরাহ নির্বাচন করে ঠিকানা দিতে পারবেন।',
    'How can I manage my listings?': 'আমার বিজ্ঞাপনগুলো কীভাবে পরিচালনা করব?',
    'Go to Profile and open My Listings. From there you can view your active and sold materials and manage listing status.': 'প্রোফাইলে গিয়ে আমার বিজ্ঞাপনগুলো খুলুন। সেখানে সক্রিয় ও বিক্রি হওয়া উপকরণ দেখতে এবং বিজ্ঞাপনের অবস্থা পরিচালনা করতে পারবেন।',
    'Where can I see my orders?': 'আমার অর্ডারগুলো কোথায় দেখব?',
    'Open the Orders tab from the bottom navigation. You can switch between Buying and Selling orders.': 'নিচের মেনু থেকে অর্ডার ট্যাব খুলুন। সেখানে ক্রয় ও বিক্রয়ের অর্ডার আলাদাভাবে দেখতে পারবেন।',
    'How do I report a problem?': 'সমস্যা কীভাবে জানাব?',
    'Use the Report a Problem option on this page. Describe the issue clearly so the support team can understand what happened.': 'এই পৃষ্ঠার সমস্যা জানান বিকল্পটি ব্যবহার করুন। সমস্যাটি স্পষ্টভাবে লিখুন, যাতে সহায়তা দল বুঝতে পারে কী ঘটেছে।',
    'Contact Support': 'সহায়তায় যোগাযোগ করুন',

    'Email Support': 'ইমেইলে সহায়তা',

    'Support email integration will be connected later.': 'ইমেইল সহায়তা সুবিধা পরে যুক্ত করা হবে।',
    'Live Chat': 'সরাসরি চ্যাট',

    'Live support chat will be connected later.': 'সরাসরি সহায়তা চ্যাট পরে যুক্ত করা হবে।',
    'Call Support': 'ফোনে সহায়তা',
    'Support phone service will be added later': 'ফোনে সহায়তার সুবিধা পরে যুক্ত করা হবে',
    'Support calling will be connected later.': 'ফোনে যোগাযোগের সুবিধা পরে যুক্ত করা হবে।',
    'Report a Problem': 'সমস্যা জানান',
    'Tell us what went wrong. Please avoid sharing passwords, PINs or OTP codes.': 'কী সমস্যা হয়েছে আমাদের জানান। পাসওয়ার্ড, পিন বা ওটিপি শেয়ার করবেন না।',
    'Problem Type': 'সমস্যার ধরন',
    'Marketplace': 'মার্কেটপ্লেস',
    'Order': 'অর্ডার',
    'Payment': 'পেমেন্ট',
    'Chat': 'চ্যাট',
    'Account': 'অ্যাকাউন্ট',
    'Other': 'অন্যান্য',
    'Problem Title': 'সমস্যার শিরোনাম',
    'Example: Order status is not updating': 'যেমন: অর্ডারের অবস্থা পরিবর্তন হচ্ছে না',
    'Description': 'বিস্তারিত বিবরণ',
    'Describe what happened...': 'কী ঘটেছে বিস্তারিত লিখুন...',
    'Never include your password, payment PIN, OTP or other sensitive credentials in a support report.': 'সহায়তার জন্য পাঠানো প্রতিবেদনে কখনো পাসওয়ার্ড, পেমেন্ট পিন, ওটিপি বা অন্য কোনো গোপন তথ্য লিখবেন না।',
    'Please add a title and description.': 'শিরোনাম ও বিস্তারিত বিবরণ লিখুন।',

    'Submit Report': 'অভিযোগ জমা দিন',
    'Help & Support': 'সাহায্য ও সহায়তা',

    'Search help...': 'সহায়তার বিষয় খুঁজুন...',
    'Help Topics': 'সহায়তার বিষয়সমূহ',
    'Buying': 'ক্রয়',
    'Orders & purchases': 'অর্ডার ও কেনাকাটা',

    'Browse materials from Home or Categories.': 'হোম বা ক্যাটাগরি থেকে উপকরণ খুঁজে দেখুন।',
    'Review the material details, seller information, price and quantity.': 'উপকরণের বিবরণ, বিক্রেতার তথ্য, মূল্য ও পরিমাণ যাচাই করুন।',
    'Use Chat if you need to ask the seller a question.': 'বিক্রেতাকে কিছু জানতে হলে চ্যাট ব্যবহার করুন।',
    'Tap Buy Now and review your checkout information.': 'এখনই কিনুন চাপ দিয়ে অর্ডারের তথ্য যাচাই করুন।',
    'Choose pickup or delivery based on the listing options.': 'বিজ্ঞাপনে দেওয়া সুবিধা অনুযায়ী সংগ্রহ বা সরবরাহ বেছে নিন।',
    'Selling': 'বিক্রয়',
    'Listings & buyers': 'বিজ্ঞাপন ও ক্রেতা',

    'Open Sell from the bottom navigation.': 'নিচের মেনু থেকে বিক্রি করুন খুলুন।',
    'Add an accurate title, category and description.': 'সঠিক শিরোনাম, ক্যাটাগরি ও বিবরণ লিখুন।',
    'Mention the correct quantity, condition and price.': 'সঠিক পরিমাণ, অবস্থা ও মূল্য উল্লেখ করুন।',
    'Add your general location and pickup or delivery options.': 'আপনার সাধারণ অবস্থান ও সংগ্রহ বা সরবরাহের ব্যবস্থা লিখুন।',
    'Manage active and sold listings from My Listings.': 'আমার বিজ্ঞাপনগুলো থেকে সক্রিয় ও বিক্রি হওয়া বিজ্ঞাপন পরিচালনা করুন।',
    'Orders': 'অর্ডার',
    'Pickup & delivery': 'সংগ্রহ ও সরবরাহ',
    'Orders & Delivery': 'অর্ডার ও সরবরাহ',
    'Keep track of buying and selling orders from one place.': 'এক জায়গা থেকে ক্রয় ও বিক্রয়ের অর্ডারগুলোর খোঁজ রাখুন।',
    'Open Orders to see your Buying and Selling activity.': 'ক্রয় ও বিক্রয়ের কার্যক্রম দেখতে অর্ডার খুলুন।',
    'Check the current order status before arranging pickup.': 'সংগ্রহের ব্যবস্থা করার আগে অর্ডারের বর্তমান অবস্থা দেখুন।',
    'Confirm pickup or delivery details with the other user.': 'অন্য ব্যবহারকারীর সঙ্গে সংগ্রহ বা সরবরাহের বিস্তারিত নিশ্চিত করুন।',
    'Do not mark an order completed before the exchange is finished.': 'উপকরণ হস্তান্তর শেষ হওয়ার আগে অর্ডার সম্পন্ন হিসেবে চিহ্নিত করবেন না।',
    'Payments': 'পেমেন্টসমূহ',
    'Wallet & methods': 'ওয়ালেট ও পদ্ধতি',
    'Payments & Wallet': 'পেমেন্ট ও ওয়ালেট',
    'Manage your prototype wallet and payment preferences.': 'পরীক্ষামূলক ওয়ালেট ও পেমেন্টের পছন্দসমূহ পরিচালনা করুন।',
    'Wallet shows prototype balance and transaction history.': 'ওয়ালেটে পরীক্ষামূলক ব্যালেন্স ও লেনদেনের ইতিহাস দেখা যায়।',
    'Payment Methods contains Cash, bKash, Nagad and bank options.': 'পেমেন্ট পদ্ধতিতে নগদ, bKash, Nagad ও ব্যাংকের বিকল্প রয়েছে।',
    'Never share your PIN, password or OTP with another user.': 'অন্য ব্যবহারকারীকে কখনো পিন, পাসওয়ার্ড বা ওটিপি দেবেন না।',
    'Real payment gateway integration will be added later.': 'প্রকৃত পেমেন্ট গেটওয়ে পরে যুক্ত করা হবে।',
    'Frequently Asked Questions': 'সাধারণ জিজ্ঞাসা',
    'No help results found': 'কোনো সহায়তার ফল পাওয়া যায়নি',
    'Try searching with another keyword.': 'অন্য শব্দ দিয়ে খোঁজার চেষ্টা করুন।',
    'Need More Help?': 'আরও সহায়তা প্রয়োজন?',

    'Marketplace Safety': 'মার্কেটপ্লেসের নিরাপত্তা',
    'Learn how to trade more safely': 'আরও নিরাপদে কেনাবেচার নিয়ম জানুন',

    'Keep important marketplace communication inside the app.': 'মার্কেটপ্লেসের গুরুত্বপূর্ণ কথোপকথন অ্যাপের মধ্যেই রাখুন।',

    'Arrange pickup in a safe, public campus location and inspect the item before paying.': 'ক্যাম্পাসের নিরাপদ জনসমাগমস্থলে পণ্য গ্রহণ করুন এবং টাকা দেওয়ার আগে পণ্য পরীক্ষা করুন।',
    'Do not share passwords, OTP codes or payment PINs.': 'পাসওয়ার্ড, ওটিপি বা পেমেন্ট পিন শেয়ার করবেন না।',

    'This support center currently uses prototype data. Real support tickets and communication services will be connected with the backend later.': 'এই সহায়তা কেন্দ্রে বর্তমানে পরীক্ষামূলক তথ্য ব্যবহার করা হচ্ছে। প্রকৃত সহায়তা টিকিট ও যোগাযোগসেবা পরে ব্যাকএন্ডের সঙ্গে যুক্ত করা হবে।',
    'Who can use Wastealth?': 'Wastealth কারা ব্যবহার করতে পারবেন?',
    'Wastealth is designed for Jagannath University students. Approved student verification and applicable recent authentication are required for restricted buying, selling and lending activities.': 'Wastealth জগন্নাথ বিশ্ববিদ্যালয়ের শিক্ষার্থীদের জন্য তৈরি। নিয়ন্ত্রিত কেনাবেচা ও ধার কার্যক্রমের জন্য অনুমোদিত শিক্ষার্থী যাচাই এবং প্রযোজ্য সাম্প্রতিক পরিচয় নিশ্চিতকরণ প্রয়োজন।',
    'How do I verify my student identity?': 'শিক্ষার্থী পরিচয় কীভাবে যাচাই করব?',
    'Open Student Verification from Profile. Submit your student ID, department, batch, academic session and university ID card image for manual review. Check your application status after submission.': 'প্রোফাইল থেকে শিক্ষার্থী যাচাই খুলুন। শিক্ষার্থী আইডি, বিভাগ, ব্যাচ, সেশন ও বিশ্ববিদ্যালয়ের পরিচয়পত্রের ছবি জমা দিন। জমা দেওয়ার পর আবেদনের অবস্থা দেখুন।',
    'How do I sell an item?': 'কীভাবে পণ্য বিক্রি করব?',
    'Open Sell. Add accurate photos, title, description, condition, price, quantity and pickup or delivery information, then publish your listing.': 'বিক্রি করুন অংশ খুলুন। পণ্যের সঠিক ছবি, নাম, বিবরণ, অবস্থা, মূল্য, পরিমাণ ও সংগ্রহ বা সরবরাহের তথ্য দিয়ে প্রকাশ করুন।',
    'How do I purchase an item?': 'কীভাবে পণ্য কিনব?',
    'Browse Buy/Sell, review the product and seller information, and proceed with your order. Inspect the product before paying.': 'কেনা-বেচা অংশে পণ্য ও বিক্রেতার তথ্য যাচাই করে অর্ডার করুন। টাকা দেওয়ার আগে পণ্য পরীক্ষা করুন।',
    'How do I borrow an item for free?': 'বিনামূল্যে কীভাবে ধার নেব?',
    'In Lend/Borrow, select an item, choose a duration within the lender’s limit and submit your reason. Arrange collection when accepted. No payment or deposit is required.': 'ধার দেওয়া-নেওয়া অংশে পণ্য নির্বাচন করুন। ধারদাতার সীমার মধ্যে সময়সীমা ও প্রয়োজনের কারণ দিয়ে আবেদন করুন। গ্রহণ করা হলে সংগ্রহের ব্যবস্থা করুন। কোনো অর্থ বা জামানত লাগে না।',
    'How do I lend an item?': 'কীভাবে ধার দেব?',
    'Use Lend an item, enter item details, condition, maximum duration and pickup location. Review incoming requests and accept or decline them.': 'ধার দেওয়ার পণ্য যোগ করুন। বিবরণ, অবস্থা, সর্বোচ্চ সময়সীমা ও সংগ্রহের স্থান লিখুন। প্রাপ্ত আবেদন যাচাই করে গ্রহণ বা প্রত্যাখ্যান করুন।',
    'Why are QR codes and PINs required?': 'কিউআর কোড ও পিন কেন প্রয়োজন?',
    'One-time codes confirm actual handover and return between the two students. Only use the code with the intended student during the physical exchange; never confirm receipt early.': 'একবার ব্যবহারযোগ্য কোড দুই শিক্ষার্থীর বাস্তব হস্তান্তর ও ফেরত নিশ্চিত করে। শুধু নির্ধারিত শিক্ষার্থীর সঙ্গে বাস্তব আদান-প্রদানের সময় কোড ব্যবহার করুন; আগে গ্রহণ নিশ্চিত করবেন না।',
    'What if I cannot return an item on time?': 'নির্ধারিত সময়ে পণ্য ফেরত দিতে না পারলে কী করব?',
    'Request an extension before the deadline and within the maximum duration. The original deadline remains unless approved. Currently, one unresolved borrowing request or loan blocks a new request; overdue items must be returned.': 'সময়সীমা শেষ হওয়ার আগে সর্বোচ্চ সীমার মধ্যে সময় বৃদ্ধির আবেদন করুন। অনুমোদন না হলে আগের সময়সীমা বহাল থাকবে। বর্তমানে একটি অসমাপ্ত ধার আবেদন বা ধার থাকলে নতুন আবেদন করা যায় না; মেয়াদোত্তীর্ণ পণ্য ফেরত দিন।',
    'What if I cannot find the item I need?': 'প্রয়োজনীয় পণ্য খুঁজে না পেলে কী করব?',
    'Use Post a need in Lend/Borrow to describe your requirement. Other JnU students can respond with suitable lending offers.': 'ধার দেওয়া-নেওয়া অংশে প্রয়োজন জানানোর অপশন ব্যবহার করে বিবরণ দিন। জগন্নাথ বিশ্ববিদ্যালয়ের অন্য শিক্ষার্থীরা উপযুক্ত পণ্য ধার দেওয়ার প্রস্তাব দিতে পারবেন।',
    'Where should I exchange items?': 'কোথায় পণ্য আদান-প্রদান করব?',
    'Choose a mutually convenient, safe and permitted public meeting location on the Jagannath University campus. Avoid isolated places.': 'জগন্নাথ বিশ্ববিদ্যালয় ক্যাম্পাসে উভয়ের সুবিধাজনক, নিরাপদ ও অনুমোদিত জনসমাগমপূর্ণ স্থান নির্বাচন করুন। নির্জন স্থান এড়িয়ে চলুন।',
    'What should I do if something goes wrong?': 'কোনো সমস্যা হলে কী করব?',
    'Keep relevant transaction records and messages. Direct support and report submission are not yet connected. Contact project operators through an available channel, and appropriate university authorities for urgent safety concerns.': 'প্রাসঙ্গিক লেনদেনের তথ্য ও বার্তা সংরক্ষণ করুন। সরাসরি সহায়তা ও অভিযোগ পাঠানো এখনো সংযুক্ত নয়। কার্যকর মাধ্যমে প্রকল্প পরিচালকদের এবং জরুরি নিরাপত্তাজনিত ঘটনায় যথাযথ বিশ্ববিদ্যালয় কর্তৃপক্ষের সঙ্গে যোগাযোগ করুন।',
    'How do I change language or appearance?': 'ভাষা বা থিম কীভাবে বদলাব?',
    'Select Bengali or English from Language and Light, Dark or System from Appearance.': 'ভাষা অপশন থেকে বাংলা বা ইংরেজি এবং অ্যাপের চেহারা অপশন থেকে লাইট, ডার্ক বা সিস্টেম নির্বাচন করুন।',
    'Here for Every JnU Student.': 'জগন্নাথ বিশ্ববিদ্যালয়ের প্রতিটি শিক্ষার্থীর পাশে।',
    'Find guidance on student verification, campus buying and selling, free lending, returns and safety.': 'শিক্ষার্থী যাচাই, ক্যাম্পাসে কেনাবেচা, বিনামূল্যে ধার, ফেরত ও নিরাপত্তা সম্পর্কে নির্দেশনা জানুন।',
    'Buying Campus Essentials': 'ক্যাম্পাসের প্রয়োজনীয় পণ্য কেনা',
    'Selling to Fellow Students': 'সহপাঠীদের কাছে পণ্য বিক্রি',
    'Find affordable pre-owned books, devices and everyday items from fellow JnU students.': 'জগন্নাথ বিশ্ববিদ্যালয়ের সহপাঠীদের কাছ থেকে সাশ্রয়ী বই, যন্ত্র ও দৈনন্দিন সামগ্রী খুঁজুন।',
    'Create honest listings for the items you no longer need so fellow students can reuse them.': 'অপ্রয়োজনীয় পণ্যের সঠিক তথ্যসহ তালিকা তৈরি করুন, যাতে সহপাঠীরা পুনরায় ব্যবহার করতে পারেন।',
    'Support contact options (not connected yet)': 'সহায়তার যোগাযোগের বিকল্প (এখনো সংযুক্ত নয়)',
    'Prepare a sample report; it is not sent yet': 'নমুনা অভিযোগ তৈরি করুন; এখনো পাঠানো হয় না',
    'Prototype report completed locally. No report was sent.': 'নমুনা অভিযোগ স্থানীয়ভাবে তৈরি হয়েছে। কোনো অভিযোগ পাঠানো হয়নি।',
    'Email support is not connected yet': 'ইমেইল সহায়তা এখনো সংযুক্ত নয়',
    'Live support chat is not connected yet': 'সরাসরি সহায়তা চ্যাট এখনো সংযুক্ত নয়',
    'Preserve evidence of suspicious activity and contact project operators through an available channel.': 'সন্দেহজনক কার্যক্রমের প্রমাণ রাখুন এবং কার্যকর মাধ্যমে প্রকল্প পরিচালকদের জানান।',
    'Follow these precautions when buying, selling, lending or borrowing with fellow JnU students.': 'জগন্নাথ বিশ্ববিদ্যালয়ের সহপাঠীদের সঙ্গে কেনাবেচা ও ধার কার্যক্রমে এই সতর্কতা মানুন।',
    'Inspect the item before confirming a purchase, handover or return.': 'কেনাকাটা, হস্তান্তর বা ফেরত নিশ্চিত করার আগে পণ্য পরীক্ষা করুন।',
    'These support contact options are prototypes and cannot send requests yet.': 'এই যোগাযোগের সুবিধাগুলো পরীক্ষামূলক; এখনো অনুরোধ পাঠাতে পারে না।',
  };

  String _tr(String value) {
    if (Localizations.localeOf(context).languageCode != 'bn') return value;
    return _bnStrings[value] ?? UiTranslations.translate(value);
  }

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  final List<_FaqItem> _faqs = const [
    _FaqItem(
      question: 'Who can use Wastealth?',
      answer: 'Wastealth is designed for Jagannath University students. Approved student verification and applicable recent authentication are required for restricted buying, selling and lending activities.',
    ),
    _FaqItem(
      question: 'How do I verify my student identity?',
      answer: 'Open Student Verification from Profile. Submit your student ID, department, batch, academic session and university ID card image for manual review. Check your application status after submission.',
    ),
    _FaqItem(
      question: 'How do I sell an item?',
      answer: 'Open Sell. Add accurate photos, title, description, condition, price, quantity and pickup or delivery information, then publish your listing.',
    ),
    _FaqItem(
      question: 'How do I purchase an item?',
      answer: 'Browse Buy/Sell, review the product and seller information, and proceed with your order. Inspect the product before paying.',
    ),
    _FaqItem(
      question: 'How do I borrow an item for free?',
      answer: 'In Lend/Borrow, select an item, choose a duration within the lender’s limit and submit your reason. Arrange collection when accepted. No payment or deposit is required.',
    ),
    _FaqItem(
      question: 'How do I lend an item?',
      answer: 'Use Lend an item, enter item details, condition, maximum duration and pickup location. Review incoming requests and accept or decline them.',
    ),
    _FaqItem(
      question: 'Why are QR codes and PINs required?',
      answer: 'One-time codes confirm actual handover and return between the two students. Only use the code with the intended student during the physical exchange; never confirm receipt early.',
    ),
    _FaqItem(
      question: 'What if I cannot return an item on time?',
      answer: 'Request an extension before the deadline and within the maximum duration. The original deadline remains unless approved. Currently, one unresolved borrowing request or loan blocks a new request; overdue items must be returned.',
    ),
    _FaqItem(
      question: 'What if I cannot find the item I need?',
      answer: 'Use Post a need in Lend/Borrow to describe your requirement. Other JnU students can respond with suitable lending offers.',
    ),
    _FaqItem(
      question: 'Where should I exchange items?',
      answer: 'Choose a mutually convenient, safe and permitted public meeting location on the Jagannath University campus. Avoid isolated places.',
    ),
    _FaqItem(
      question: 'What should I do if something goes wrong?',
      answer: 'Keep relevant transaction records and messages. Direct support and report submission are not yet connected. Contact project operators through an available channel, and appropriate university authorities for urgent safety concerns.',
    ),
    _FaqItem(
      question: 'How do I change language or appearance?',
      answer: 'Select Bengali or English from Language and Light, Dark or System from Appearance.',
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<_FaqItem> get _filteredFaqs {
    if (_searchQuery.trim().isEmpty) return _faqs;
    final query = _searchQuery.toLowerCase();
    return _faqs.where((faq) {
      return faq.question.toLowerCase().contains(query) ||
          faq.answer.toLowerCase().contains(query) ||
          _tr(faq.question).toLowerCase().contains(query) ||
          _tr(faq.answer).toLowerCase().contains(query);
    }).toList();
  }

  BoxDecoration _floatingCard({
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
          color: Color(0x18000000),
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
      ),
    );
  }

  void _showHelpTopic({
    required String title,
    required IconData icon,
    required String description,
    required List<String> points,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.78,
          ),
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
          decoration: BoxDecoration(
            color: _background,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(32),
            ),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sheetHandle(),
                  const SizedBox(height: 22),
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: _softOlive,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      icon,
                      color: _olive,
                      size: 26,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      color: _deepOlive,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.55,
                      color: _mutedText,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ...points.map(
                    (point) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: _softOlive,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.check_rounded,
                              size: 15,
                              color: _olive,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                point,
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.5,
                                  color: _text,
                                ),
                              ),
                            ),
                          ),
                        ],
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

  void _showContactSupportSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sheetHandle(),
                const SizedBox(height: 22),
                Text(
                  _tr('Contact Support'),
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: _deepOlive,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _tr('These support contact options are prototypes and cannot send requests yet.'),
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: _mutedText,
                  ),
                ),
                const SizedBox(height: 20),
                _contactOption(
                  icon: Icons.email_outlined,
                  title: _tr('Email Support'),
                  subtitle: _tr('Email support is not connected yet'),
                  onTap: () {
                    Navigator.pop(bottomSheetContext);
                    _showMessage(
                      _tr('Support email integration will be connected later.'),
                    );
                  },
                ),
                const SizedBox(height: 10),
                _contactOption(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: _tr('Live Chat'),
                  subtitle: _tr('Live support chat is not connected yet'),
                  onTap: () {
                    Navigator.pop(bottomSheetContext);
                    _showMessage(
                      _tr('Live support chat will be connected later.'),
                    );
                  },
                ),
                const SizedBox(height: 10),
                _contactOption(
                  icon: Icons.phone_outlined,
                  title: _tr('Call Support'),
                  subtitle: _tr('Support phone service will be added later'),
                  onTap: () {
                    Navigator.pop(bottomSheetContext);
                    _showMessage(
                      _tr('Support calling will be connected later.'),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showReportProblemSheet() {
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();

    String selectedType = 'Marketplace';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.88,
                ),
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
                decoration: BoxDecoration(
                  color: _background,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(32),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sheetHandle(),
                        const SizedBox(height: 22),
                        Text(
                          _tr('Report a Problem'),
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                            color: _deepOlive,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _tr('Tell us what went wrong. Please avoid sharing passwords, PINs or OTP codes.'),
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.5,
                            color: _mutedText,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          _tr('Problem Type'),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: _deepOlive,
                          ),
                        ),
                        const SizedBox(height: 9),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            'Marketplace',
                            'Order',
                            'Payment',
                            'Chat',
                            'Account',
                            'Other',
                          ].map((type) {
                            final selected = selectedType == type;
                            return ChoiceChip(
                              label: Text(_tr(type)),
                              selected: selected,
                              onSelected: (_) {
                                setModalState(() {
                                  selectedType = type;
                                });
                              },
                              selectedColor: _softOlive,
                              backgroundColor: _surface,
                              side: BorderSide(
                                color: selected ? _olive : _border,
                              ),
                              labelStyle: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: selected ? _deepOlive : _mutedText,
                              ),
                              showCheckmark: false,
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 18),
                        TextField(
                          controller: titleController,
                          decoration: _inputDecoration(
                            label: _tr('Problem Title'),
                            hint: _tr('Example: Order status is not updating'),
                            icon: Icons.title_rounded,
                          ),
                        ),
                        const SizedBox(height: 13),
                        TextField(
                          controller: descriptionController,
                          minLines: 4,
                          maxLines: 6,
                          maxLength: 500,
                          decoration: _inputDecoration(
                            label: _tr('Description'),
                            hint: _tr('Describe what happened...'),
                            icon: Icons.description_outlined,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: _sand,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.shield_outlined,
                                size: 18,
                                color: AppAppearance.color(0xFF8B7144),
                              ),
                              SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  _tr('Never include your password, payment PIN, OTP or other sensitive credentials in a support report.'),
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    height: 1.45,
                                    color: AppAppearance.color(0xFF6D5A3C),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              if (titleController.text.trim().isEmpty ||
                                  descriptionController.text.trim().isEmpty) {
                                _showMessage(
                                  _tr('Please add a title and description.'),
                                );
                                return;
                              }

                              Navigator.pop(bottomSheetContext);

                              _showMessage(
                                _tr('Prototype report completed locally. No report was sent.'),
                              );
                            },
                            icon: const Icon(
                              Icons.send_rounded,
                              size: 18,
                            ),
                            label: Text(
                              _tr('Submit Report'),
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _olive,
                              foregroundColor: _surface,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      titleController.dispose();
      descriptionController.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    final filteredFaqs = _filteredFaqs;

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
          _tr('Help & Support'),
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
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(21),
              decoration: BoxDecoration(
                color: _surfaceDark,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: AppAppearance.color(0xFFD9CCB9),
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x18000000),
                    blurRadius: 25,
                    offset: Offset(0, 12),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -28,
                    top: -35,
                    child: Container(
                      width: 135,
                      height: 135,
                      decoration: BoxDecoration(
                        color: _softOlive.withValues(alpha: 0.75),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.support_agent_rounded,
                        color: _olive,
                        size: 34,
                      ),
                      SizedBox(height: 15),
                      Text(
                        _tr('Here for Every JnU Student.'),
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w700,
                          color: _deepOlive,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        _tr('Find guidance on student verification, campus buying and selling, free lending, returns and safety.'),
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.5,
                          color: _mutedText,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              decoration: _floatingCard(radius: 18),
              child: TextField(
                controller: _searchController,
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
                decoration: InputDecoration(
                  hintText: UiTranslations.translate(_tr('Search help...')),
                  hintStyle: TextStyle(
                    fontSize: 12,
                    color: _mutedText,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: _olive,
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                            });
                          },
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 19,
                          ),
                        )
                      : null,
                  filled: true,
                  fillColor: _surface,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 16,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(
                      color: _olive,
                      width: 1.3,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
            _sectionTitle(_tr('Help Topics')),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.15,
              children: [
                _helpTopicCard(
                  icon: Icons.shopping_bag_outlined,
                  title: _tr('Buying'),
                  subtitle: _tr('Orders & purchases'),
                  onTap: () {
                    _showHelpTopic(
                      title: _tr('Buying Campus Essentials'),
                      icon: Icons.shopping_bag_outlined,
                      description:
                          _tr('Find affordable pre-owned books, devices and everyday items from fellow JnU students.'),
                      points: [
                        _tr('Browse materials from Home or Categories.'),
                        _tr('Review the material details, seller information, price and quantity.'),
                        _tr('Use Chat if you need to ask the seller a question.'),
                        _tr('Tap Buy Now and review your checkout information.'),
                        _tr('Choose pickup or delivery based on the listing options.'),
                      ],
                    );
                  },
                ),
                _helpTopicCard(
                  icon: Icons.sell_outlined,
                  title: _tr('Selling'),
                  subtitle: _tr('Listings & buyers'),
                  onTap: () {
                    _showHelpTopic(
                      title: _tr('Selling to Fellow Students'),
                      icon: Icons.sell_outlined,
                      description:
                          _tr('Create honest listings for the items you no longer need so fellow students can reuse them.'),
                      points: [
                        _tr('Open Sell from the bottom navigation.'),
                        _tr('Add an accurate title, category and description.'),
                        _tr('Mention the correct quantity, condition and price.'),
                        _tr('Add your general location and pickup or delivery options.'),
                        _tr('Manage active and sold listings from My Listings.'),
                      ],
                    );
                  },
                ),
                _helpTopicCard(
                  icon: Icons.local_shipping_outlined,
                  title: _tr('Orders'),
                  subtitle: _tr('Pickup & delivery'),
                  onTap: () {
                    _showHelpTopic(
                      title: _tr('Orders & Delivery'),
                      icon: Icons.local_shipping_outlined,
                      description:
                          _tr('Keep track of buying and selling orders from one place.'),
                      points: [
                        _tr('Open Orders to see your Buying and Selling activity.'),
                        _tr('Check the current order status before arranging pickup.'),
                        _tr('Confirm pickup or delivery details with the other user.'),
                        _tr('Do not mark an order completed before the exchange is finished.'),
                      ],
                    );
                  },
                ),
                _helpTopicCard(
                  icon: Icons.account_balance_wallet_outlined,
                  title: _tr('Payments'),
                  subtitle: _tr('Wallet & methods'),
                  onTap: () {
                    _showHelpTopic(
                      title: _tr('Payments & Wallet'),
                      icon: Icons.account_balance_wallet_outlined,
                      description:
                          _tr('Manage your prototype wallet and payment preferences.'),
                      points: [
                        _tr('Wallet shows prototype balance and transaction history.'),
                        _tr('Payment Methods contains Cash, bKash, Nagad and bank options.'),
                        _tr('Never share your PIN, password or OTP with another user.'),
                        _tr('Real payment gateway integration will be added later.'),
                      ],
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 28),
            _sectionTitle(_tr('Frequently Asked Questions')),
            const SizedBox(height: 12),
            if (filteredFaqs.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 28,
                ),
                decoration: _floatingCard(radius: 18),
                child: Column(
                  children: [
                    Icon(
                      Icons.search_off_rounded,
                      size: 34,
                      color: _mutedText,
                    ),
                    SizedBox(height: 10),
                    Text(
                      _tr('No help results found'),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _deepOlive,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      _tr('Try searching with another keyword.'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        color: _mutedText,
                      ),
                    ),
                  ],
                ),
              )
            else
              Container(
                decoration: _floatingCard(radius: 22),
                child: Column(
                  children: List.generate(
                    filteredFaqs.length,
                    (index) {
                      final faq = filteredFaqs[index];

                      return Column(
                        children: [
                          Theme(
                            data: Theme.of(context).copyWith(
                              dividerColor: Colors.transparent,
                              splashColor: Colors.transparent,
                              highlightColor: Colors.transparent,
                            ),
                            child: ExpansionTile(
                              tilePadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 3,
                              ),
                              childrenPadding: const EdgeInsets.fromLTRB(
                                16,
                                0,
                                16,
                                16,
                              ),
                              iconColor: _olive,
                              collapsedIconColor: _mutedText,
                              title: Text(
                                _tr(faq.question),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: _deepOlive,
                                ),
                              ),
                              children: [
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    _tr(faq.answer),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      height: 1.55,
                                      color: _mutedText,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (index != filteredFaqs.length - 1)
                             Divider(
                              height: 1,
                              indent: 16,
                              endIndent: 16,
                              color: _border,
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            const SizedBox(height: 28),
            _sectionTitle(_tr('Need More Help?')),
            const SizedBox(height: 12),
            _actionCard(
              icon: Icons.support_agent_rounded,
              title: _tr('Contact Support'),
              subtitle: _tr('Support contact options (not connected yet)'),
              onTap: _showContactSupportSheet,
            ),
            const SizedBox(height: 10),
            _actionCard(
              icon: Icons.bug_report_outlined,
              title: _tr('Report a Problem'),
              subtitle: _tr('Prepare a sample report; it is not sent yet'),
              onTap: _showReportProblemSheet,
            ),
            const SizedBox(height: 10),
            _actionCard(
              icon: Icons.health_and_safety_outlined,
              title: _tr('Marketplace Safety'),
              subtitle: _tr('Learn how to trade more safely'),
              onTap: () {
                _showHelpTopic(
                  title: _tr('Marketplace Safety'),
                  icon: Icons.health_and_safety_outlined,
                  description:
                      _tr('Follow these precautions when buying, selling, lending or borrowing with fellow JnU students.'),
                  points: [
                    _tr('Keep important marketplace communication inside the app.'),
                    _tr('Inspect the item before confirming a purchase, handover or return.'),
                    _tr('Arrange pickup in a safe, public campus location and inspect the item before paying.'),
                    _tr('Do not share passwords, OTP codes or payment PINs.'),
                    _tr('Preserve evidence of suspicious activity and contact project operators through an available channel.'),
                  ],
                );
              },
            ),
            const SizedBox(height: 22),
            Container(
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
                    Icons.info_outline_rounded,
                    size: 20,
                    color: _olive,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _tr('This support center currently uses prototype data. Real support tickets and communication services will be connected with the backend later.'),
                      style: TextStyle(
                        fontSize: 10.5,
                        height: 1.5,
                        color: _text,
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

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: _deepOlive,
      ),
    );
  }

  Widget _helpTopicCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: _surface,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: _floatingCard(radius: 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: _softOlive,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  icon,
                  size: 21,
                  color: _olive,
                ),
              ),
              const Spacer(),
              Text(
                title,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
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
      ),
    );
  }

  Widget _actionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: _surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: _floatingCard(radius: 20),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: _softOlive,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: _olive,
                  size: 22,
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
                Icons.chevron_right_rounded,
                color: _olive,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _contactOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: _surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: _floatingCard(radius: 18),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _softOlive,
                  borderRadius: BorderRadius.circular(12),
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
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 13,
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
                Icons.chevron_right_rounded,
                color: _olive,
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: UiTranslations.translate(label),
      hintText: UiTranslations.translate(hint),
      prefixIcon: Icon(
        icon,
        color: _olive,
      ),
      alignLabelWithHint: true,
      filled: true,
      fillColor: _surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: _border),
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

  Widget _sheetHandle() {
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
}

class _FaqItem {
  final String question;
  final String answer;

  const _FaqItem({
    required this.question,
    required this.answer,
  });
}
