// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../../core/constants/app_appearance.dart';

import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';

class TermsConditionsScreen extends StatelessWidget {
  const TermsConditionsScreen({super.key});

  static Color get _background => AppAppearance.color(0xFFF3EBDD);
  static Color get _surface => AppAppearance.color(0xFFF8F2E8);
  static Color get _surfaceDark => AppAppearance.color(0xFFE7DCCB);
  static Color get _olive => AppAppearance.color(0xFF596047);
  static Color get _deepOlive => AppAppearance.color(0xFF343A2B);
  static Color get _softOlive => AppAppearance.color(0xFFD9D7C4);
  static Color get _paleOlive => AppAppearance.color(0xFFE8E4D5);
  static Color get _sand => AppAppearance.color(0xFFE5D4BC);
  static Color get _mutedText => AppAppearance.color(0xFF777468);
  static Color get _border => AppAppearance.color(0xFFDCD1C1);
  static Color get _danger => AppAppearance.color(0xFF9A5A50);

  static const Map<String, String> _bangla = {
    'Terms & Conditions': 'শর্তাবলি',
    'Acceptance of Terms': 'শর্তাবলি গ্রহণ',
    'By creating an account, browsing listings, posting materials, communicating with other users or otherwise using Wastealth, you agree to follow these Terms & Conditions.': 'অ্যাকাউন্ট তৈরি, পণ্যের তালিকা দেখা, উপকরণ প্রকাশ, অন্য ব্যবহারকারীদের সঙ্গে যোগাযোগ বা অন্য কোনোভাবে Wastealth ব্যবহার করার মাধ্যমে আপনি এই শর্তাবলি মেনে চলতে সম্মত হচ্ছেন।',

    'Wastealth is intended only for current Jagannath University students to list and buy pre-owned items. The platform connects students but does not inspect or guarantee listed products. Approved student verification and recent account authentication are required to publish listings or place orders.': 'Wastealth শুধুমাত্র জগন্নাথ বিশ্ববিদ্যালয়ের বর্তমান শিক্ষার্থীদের ব্যবহৃত পণ্য কেনাবেচার জন্য তৈরি। প্ল্যাটফর্ম পণ্যের মান যাচাই বা নিশ্চয়তা দেয় না। পণ্য প্রকাশ বা অর্ডার দিতে অনুমোদিত শিক্ষার্থী যাচাই এবং সাম্প্রতিক অ্যাকাউন্ট পরিচয় নিশ্চিতকরণ প্রয়োজন।',
    'User Accounts': 'ব্যবহারকারীর অ্যাকাউন্ট',
    'Only current students are eligible under these terms. Provide accurate account information, never impersonate another student and keep your account secure. You are responsible for activities through your account.': 'এই শর্ত অনুযায়ী শুধু বর্তমান শিক্ষার্থীরা যোগ্য। সঠিক তথ্য দিন, অন্য শিক্ষার্থীর পরিচয় ব্যবহার করবেন না এবং অ্যাকাউন্ট নিরাপদ রাখুন। অ্যাকাউন্টের কার্যকলাপের দায় আপনার।',
    'Provide accurate profile and contact information.': 'সঠিক প্রোফাইল ও যোগাযোগের তথ্য দিন।',
    'Do not create accounts for fraudulent or misleading purposes.': 'প্রতারণা বা বিভ্রান্তি সৃষ্টির উদ্দেশ্যে অ্যাকাউন্ট তৈরি করবেন না।',
    'Do not share passwords or sensitive login information.': 'পাসওয়ার্ড বা গোপন লগইন তথ্য অন্য কাউকে দেবেন না।',

    'Sellers are responsible for providing clear and accurate information about the materials they list on Wastealth.': 'Wastealth-এ তালিকাভুক্ত উপকরণ সম্পর্কে স্পষ্ট ও সঠিক তথ্য দেওয়ার দায়িত্ব বিক্রেতার।',
    'Choose the correct material category.': 'উপকরণের সঠিক ক্যাটাগরি নির্বাচন করুন।',
    'Describe the quantity and condition accurately.': 'পরিমাণ ও অবস্থা সঠিকভাবে উল্লেখ করুন।',
    'Use appropriate and truthful photos when available.': 'সম্ভব হলে উপকরণের সঠিক ও বাস্তব ছবি ব্যবহার করুন।',
    'Provide reasonable location, pickup and delivery information.': 'অবস্থান, সংগ্রহ ও সরবরাহ সম্পর্কে প্রয়োজনীয় তথ্য দিন।',
    'Do not intentionally misrepresent a material to potential buyers.': 'সম্ভাব্য ক্রেতাদের কাছে ইচ্ছাকৃতভাবে উপকরণ সম্পর্কে ভুল তথ্য দেবেন না।',

    'Buyers should review listing information carefully before confirming a transaction. Buyers and sellers are responsible for communicating clearly about price, quantity, condition, pickup or delivery arrangements.': 'লেনদেন নিশ্চিত করার আগে ক্রেতাদের তালিকার তথ্য ভালোভাবে যাচাই করা উচিত। মূল্য, পরিমাণ, অবস্থা, সংগ্রহ ও সরবরাহের ব্যবস্থা সম্পর্কে স্পষ্টভাবে যোগাযোগের দায়িত্ব ক্রেতা ও বিক্রেতা উভয়ের।',

    'Payment, wallet and transaction features shown during the prototype stage may use demonstration data. Future production versions may support approved payment providers and additional transaction rules.': 'প্রোটোটাইপ পর্যায়ে দেখানো পেমেন্ট, ওয়ালেট ও লেনদেনের সুবিধায় নমুনা তথ্য ব্যবহার করা হতে পারে। ভবিষ্যতের পূর্ণাঙ্গ সংস্করণে অনুমোদিত পেমেন্ট সেবা ও অতিরিক্ত লেনদেনের নিয়ম যুক্ত হতে পারে।',
    'Pickup & Delivery': 'সংগ্রহ ও সরবরাহ',
    'Users should confirm pickup or delivery arrangements before exchanging materials. Users are responsible for providing suitable information and handling materials safely during collection and transportation.': 'উপকরণ বিনিময়ের আগে সংগ্রহ বা সরবরাহের ব্যবস্থা নিশ্চিত করতে হবে। প্রয়োজনীয় তথ্য দেওয়া এবং সংগ্রহ ও পরিবহনের সময় উপকরণ নিরাপদে ব্যবস্থাপনার দায়িত্ব ব্যবহারকারীর।',

    'Wastealth should not be used for harmful, fraudulent or unlawful marketplace activity.': 'ক্ষতিকর, প্রতারণামূলক বা বেআইনি মার্কেটপ্লেস কার্যক্রমে Wastealth ব্যবহার করা যাবে না।',
    'Posting intentionally false or deceptive listings.': 'ইচ্ছাকৃতভাবে মিথ্যা বা বিভ্রান্তিকর পণ্যের তালিকা প্রকাশ করা।',
    'Harassing, threatening or abusing other users.': 'অন্য ব্যবহারকারীকে হয়রানি, হুমকি বা অপমান করা।',
    'Attempting to steal another user’s account or information.': 'অন্যের অ্যাকাউন্ট বা তথ্য চুরির চেষ্টা করা।',
    'Manipulating reviews, transactions or marketplace activity.': 'রিভিউ, লেনদেন বা মার্কেটপ্লেসের কার্যক্রমে কারসাজি করা।',
    'Using the platform for activities prohibited by applicable law.': 'প্রযোজ্য আইনে নিষিদ্ধ কার্যক্রমে প্ল্যাটফর্ম ব্যবহার করা।',
    'Uploading harmful, offensive or unrelated marketplace content.': 'ক্ষতিকর, আপত্তিকর বা অপ্রাসঙ্গিক কনটেন্ট আপলোড করা।',
    'Material Safety': 'উপকরণের নিরাপত্তা',
    'Users should take reasonable precautions when handling waste or reusable materials. Hazardous, contaminated, medical, chemical or otherwise specially regulated materials may require professional handling and should not be treated as ordinary marketplace waste.': 'বর্জ্য বা পুনর্ব্যবহারযোগ্য উপকরণ ব্যবহারের সময় যথাযথ সতর্কতা অবলম্বন করতে হবে। বিপজ্জনক, দূষিত, চিকিৎসাসংক্রান্ত, রাসায়নিক বা বিশেষ নিয়ন্ত্রণাধীন উপকরণ পেশাদার ব্যবস্থাপনার প্রয়োজন হতে পারে; এগুলোকে সাধারণ মার্কেটপ্লেসের বর্জ্য হিসেবে গণ্য করা উচিত নয়।',
    'Communication': 'যোগাযোগ',
    'Marketplace chat should be used respectfully for discussions related to listings and transactions. Users should avoid sharing unnecessary sensitive information through chat.': 'পণ্যের তালিকা ও লেনদেন নিয়ে আলোচনায় মার্কেটপ্লেসের চ্যাট সম্মানজনকভাবে ব্যবহার করতে হবে। চ্যাটে অপ্রয়োজনীয় গোপনীয় তথ্য দেওয়া থেকে বিরত থাকুন।',

    'When review features are available, users should provide feedback based on genuine marketplace experiences. Fraudulent, abusive or manipulated reviews may be removed.': 'রিভিউ দেওয়ার সুবিধা থাকলে বাস্তব মার্কেটপ্লেস অভিজ্ঞতার ভিত্তিতে মতামত দিন। প্রতারণামূলক, অপমানজনক বা কারসাজি করা রিভিউ সরিয়ে দেওয়া হতে পারে।',

    'Users may report suspicious listings, inappropriate communication or transaction problems. Wastealth may review reported activity and take appropriate platform-level action when necessary.': 'সন্দেহজনক পণ্যের তালিকা, অনুপযুক্ত যোগাযোগ বা লেনদেনের সমস্যা সম্পর্কে অভিযোগ করা যাবে। প্রয়োজন হলে Wastealth অভিযোগ যাচাই করে প্ল্যাটফর্ম পর্যায়ে উপযুক্ত ব্যবস্থা নিতে পারে।',

    'Accounts or listings may be restricted, suspended or removed when they are used for serious misuse, repeated violations, fraudulent activity or other behavior that threatens the safety or integrity of the marketplace.': 'গুরুতর অপব্যবহার, বারবার নিয়ম লঙ্ঘন, প্রতারণা বা মার্কেটপ্লেসের নিরাপত্তা ও বিশ্বাসযোগ্যতার জন্য ক্ষতিকর আচরণের ক্ষেত্রে অ্যাকাউন্ট বা পণ্যের তালিকা সীমিত, সাময়িক বন্ধ বা সরিয়ে দেওয়া হতে পারে।',

    'Wastealth may occasionally be unavailable because of maintenance, updates, technical problems or development changes. Continuous availability is not guaranteed.': 'রক্ষণাবেক্ষণ, আপডেট, প্রযুক্তিগত সমস্যা বা উন্নয়নজনিত পরিবর্তনের কারণে Wastealth কখনো কখনো ব্যবহার করা নাও যেতে পারে। নিরবচ্ছিন্ন সেবা নিশ্চিত করা হয় না।',
    'Limitation of Platform Role': 'প্ল্যাটফর্মের ভূমিকার সীমা',
    'Wastealth primarily provides technology for connecting marketplace participants. Users remain responsible for evaluating listings, communicating with each other and making appropriate decisions before completing an exchange.': 'Wastealth মূলত মার্কেটপ্লেসের অংশগ্রহণকারীদের সংযুক্ত করার প্রযুক্তিগত সুবিধা দেয়। পণ্যের তালিকা যাচাই, পারস্পরিক যোগাযোগ এবং বিনিময়ের আগে উপযুক্ত সিদ্ধান্ত নেওয়ার দায়িত্ব ব্যবহারকারীদের।',

    'These terms may be updated as Wastealth develops and new features are introduced. Updated terms may be presented within the application when appropriate.': 'Wastealth-এর উন্নয়ন ও নতুন সুবিধা যুক্ত হওয়ার সঙ্গে সঙ্গে এই শর্তাবলি হালনাগাদ হতে পারে। প্রয়োজন অনুযায়ী পরিবর্তিত শর্তাবলি অ্যাপের মধ্যে দেখানো হতে পারে।',

    'Prototype version • Version 1.0': 'প্রোটোটাইপ সংস্করণ • ১.০',

    'Academic Prototype': 'শিক্ষামূলক পরীক্ষামূলক সংস্করণ',
    'Wastealth is currently an academic application prototype. These terms are prototype content for demonstrating the intended marketplace experience and should be professionally reviewed before any public commercial launch.': 'Wastealth বর্তমানে একটি শিক্ষামূলক অ্যাপের পরীক্ষামূলক সংস্করণ। মার্কেটপ্লেসের সম্ভাব্য ব্যবহার দেখানোর জন্য এই শর্তাবলি তৈরি করা হয়েছে। জনসাধারণের জন্য বাণিজ্যিকভাবে চালুর আগে বিশেষজ্ঞের মাধ্যমে এগুলো পর্যালোচনা করা উচিত।',
    'Questions about these terms?': 'এই শর্তাবলি নিয়ে প্রশ্ন আছে?',

    'Where Waste Finds Value.': 'যেখানে বর্জ্য পায় নতুন মূল্য।',
    'Terms & Conditions • Version 1.0': 'শর্তাবলি • সংস্করণ ১.০',
    'Eligibility & Acceptance': 'যোগ্যতা ও শর্ত গ্রহণ',
    'Wastealth is designed for current Jagannath University students. Using the app means agreeing to these terms. Approved student verification and recent authentication are required for restricted marketplace activities.': 'Wastealth জগন্নাথ বিশ্ববিদ্যালয়ের বর্তমান শিক্ষার্থীদের জন্য তৈরি। অ্যাপ ব্যবহারের মাধ্যমে এই শর্তাবলি গ্রহণ করা হয়। নিয়ন্ত্রিত মার্কেটপ্লেস কার্যক্রমের জন্য অনুমোদিত শিক্ষার্থী যাচাই ও সাম্প্রতিক অ্যাকাউন্ট পরিচয় নিশ্চিতকরণ প্রয়োজন।',
    'About the Platform': 'প্ল্যাটফর্ম সম্পর্কে',
    'An independent campus marketplace for buying, selling and free lending or borrowing. Wastealth connects students but does not inspect or guarantee products. It is not an official university service.': 'কেনাবেচা ও বিনামূল্যে ধার দেওয়া-নেওয়ার জন্য একটি স্বতন্ত্র ক্যাম্পাস মার্কেটপ্লেস। Wastealth শিক্ষার্থীদের সংযুক্ত করে, তবে পণ্যের মান যাচাই বা নিশ্চয়তা দেয় না। এটি বিশ্ববিদ্যালয়ের আনুষ্ঠানিক সেবা নয়।',
    'Account Responsibility': 'অ্যাকাউন্টের দায়িত্ব',
    'Use accurate student information and protect your login credentials. Never use another student’s identity, ID card or account. You are responsible for activity through your account.': 'সঠিক শিক্ষার্থী তথ্য দিন এবং লগইন তথ্য নিরাপদ রাখুন। অন্য শিক্ষার্থীর পরিচয়, পরিচয়পত্র বা অ্যাকাউন্ট ব্যবহার করবেন না। নিজের অ্যাকাউন্টের কার্যক্রমের দায়িত্ব আপনার।',
    'Marketplace Listings': 'পণ্যের তালিকা',
    'Provide actual photographs, condition, price and descriptions. Do not list stolen, fraudulent, illegal, dangerous or unauthorized items.': 'পণ্যের প্রকৃত ছবি, অবস্থা, মূল্য ও বিবরণ দিন। চুরি করা, প্রতারণামূলক, অবৈধ, বিপজ্জনক বা অনুমতিহীন পণ্য প্রকাশ করবেন না।',
    'Buying & Selling': 'কেনাবেচার নিয়ম',
    'Students must agree on price and exchange arrangements, inspect items and mark an order complete only after the actual exchange.': 'শিক্ষার্থীরা পারস্পরিক সম্মতিতে মূল্য ও হস্তান্তরের ব্যবস্থা ঠিক করবেন। পণ্য যাচাই করে বাস্তব আদান-প্রদান শেষ হওয়ার পরই অর্ডার সম্পন্ন হিসেবে চিহ্নিত করুন।',
    'Payments & Wallet': 'পেমেন্ট ও ওয়ালেট',
    'Digital payment and wallet features are prototypes, not a guarantee of real money transfers. Never disclose banking credentials, OTPs or payment PINs. Free lending requires no payment or deposit.': 'ডিজিটাল পেমেন্ট ও ওয়ালেট পরীক্ষামূলক সুবিধা; বাস্তব অর্থ স্থানান্তরের নিশ্চয়তা নয়। ব্যাংকিং পাসওয়ার্ড, ওটিপি বা পেমেন্ট পিন প্রকাশ করবেন না। বিনামূল্যে ধার কার্যক্রমে কোনো অর্থ বা জামানত লাগে না।',
    'Campus Exchange': 'ক্যাম্পাসে নিরাপদ আদান-প্রদান',
    'Choose a safe, permitted public meeting location convenient to both students. Respect applicable Jagannath University rules and the rights and safety of others.': 'উভয় শিক্ষার্থীর সুবিধাজনক, নিরাপদ ও অনুমোদিত জনসমাগমপূর্ণ স্থান নির্বাচন করুন। জগন্নাথ বিশ্ববিদ্যালয়ের প্রযোজ্য নিয়ম এবং অন্যদের অধিকার ও নিরাপত্তার প্রতি সম্মান দেখান।',
    'Prohibited Activities': 'নিষিদ্ধ কার্যক্রম',
    'Do not use Wastealth to commit fraud, harass students, distribute illegal or hazardous items or misuse student information.': 'প্রতারণা, শিক্ষার্থীদের হয়রানি, অবৈধ বা বিপজ্জনক পণ্য বিতরণ কিংবা শিক্ষার্থীর তথ্যের অপব্যবহারে Wastealth ব্যবহার করা যাবে না।',
    'Item Safety & Care': 'পণ্যের নিরাপত্তা ও যত্ন',
    'Handle borrowed items responsibly. Promptly disclose loss or damage; do not lend or sell them to another person without permission. Hazardous, contaminated, medical or chemical waste is not suitable for ordinary campus exchanges.': 'ধার নেওয়া পণ্য যত্নের সঙ্গে ব্যবহার করুন। ক্ষতি বা হারিয়ে গেলে দ্রুত জানান; অনুমতি ছাড়া অন্যকে ধার দেবেন না বা বিক্রি করবেন না। বিপজ্জনক, দূষিত, চিকিৎসাসংক্রান্ত বা রাসায়নিক বর্জ্য সাধারণ ক্যাম্পাস বিনিময়ের উপযোগী নয়।',
    'Respectful Communication': 'সম্মানজনক যোগাযোগ',
    'Communicate politely with buyers, sellers, lenders and borrowers. Do not share unnecessary private information. Harassment, threats and discrimination are prohibited.': 'ক্রেতা, বিক্রেতা, ধারদাতা ও ধারগ্রহীতার সঙ্গে ভদ্র আচরণ করুন। অপ্রয়োজনীয় ব্যক্তিগত তথ্য প্রকাশ করবেন না। হয়রানি, হুমকি ও বৈষম্য নিষিদ্ধ।',
    'Reviews & Ratings': 'রিভিউ ও রেটিং',
    'Rate fellow students honestly after genuine transactions or loans. False, abusive and manipulated reviews are prohibited.': 'প্রকৃত কেনাবেচা বা ধার কার্যক্রমের পর সহপাঠীদের সৎভাবে মূল্যায়ন করুন। মিথ্যা, অপমানজনক ও কারসাজিপূর্ণ রিভিউ নিষিদ্ধ।',
    'Reports & Disputes': 'অভিযোগ ও বিরোধ',
    'Try to resolve disputes fairly, preserve relevant evidence and inform the project operators through an available channel. Seek appropriate university authorities for urgent safety concerns. In-app support is currently a prototype.': 'বিরোধ ন্যায্যভাবে সমাধানের চেষ্টা করুন, প্রয়োজনীয় প্রমাণ রাখুন এবং কার্যকর যোগাযোগের মাধ্যমে প্রকল্প পরিচালকদের জানান। জরুরি নিরাপত্তাজনিত ঘটনায় যথাযথ বিশ্ববিদ্যালয় কর্তৃপক্ষের সহায়তা নিন। অ্যাপের সহায়তা ব্যবস্থা বর্তমানে পরীক্ষামূলক।',
    'Account Restrictions': 'অ্যাকাউন্টের সীমাবদ্ধতা',
    'Failed, revoked or expired verification, fraud and rule violations may restrict access. The current lending system permits one unresolved borrowing request or loan per student.': 'পরিচয় যাচাই ব্যর্থ, বাতিল বা মেয়াদোত্তীর্ণ হলে, প্রতারণা বা নিয়ম লঙ্ঘনে ব্যবহার সীমিত হতে পারে। বর্তমান ধার ব্যবস্থায় একজন শিক্ষার্থীর একবারে একটি অসমাপ্ত ধার আবেদন বা ধার কার্যক্রম থাকতে পারে।',
    'Platform Availability': 'প্ল্যাটফর্মের প্রাপ্যতা',
    'Maintenance, updates or technical issues may interrupt the service. Continuous availability and automatic reminders outside the app are not guaranteed.': 'রক্ষণাবেক্ষণ, আপডেট বা প্রযুক্তিগত সমস্যায় সেবা ব্যাহত হতে পারে। নিরবচ্ছিন্ন সেবা ও অ্যাপের বাইরে স্বয়ংক্রিয় স্মরণবার্তার নিশ্চয়তা দেওয়া হয় না।',
    'Role of Wastealth': 'Wastealth-এর ভূমিকা',
    'Wastealth facilitates student exchanges. It is not the owner of listed items, a bank, insurer or official university dispute-resolution authority.': 'Wastealth শিক্ষার্থীদের মধ্যে পণ্য আদান-প্রদানের সুবিধা দেয়। এটি পণ্যের মালিক, ব্যাংক, বীমা প্রতিষ্ঠান বা বিশ্ববিদ্যালয়ের আনুষ্ঠানিক বিরোধ নিষ্পত্তিকারী সংস্থা নয়।',
    'Changes to These Terms': 'শর্তাবলির পরিবর্তন',
    'Terms may be updated as features, security measures and campus needs evolve.': 'নতুন সুবিধা, নিরাপত্তা ব্যবস্থা ও ক্যাম্পাসের প্রয়োজন অনুযায়ী শর্তাবলি হালনাগাদ হতে পারে।',
    'Free Lending & Borrowing': 'বিনামূল্যে ধার দেওয়া ও নেওয়া',
    'No fee, rent or deposit may be demanded. Both students must agree on a duration within the lender’s maximum limit.': 'কোনো মূল্য, ভাড়া বা জামানত দাবি করা যাবে না। ধারদাতার নির্ধারিত সর্বোচ্চ সীমার মধ্যে উভয় পক্ষ সময়সীমা ঠিক করবেন।',
    'Return & Extensions': 'পণ্য ফেরত ও সময়সীমা',
    'Return items on time. An extension requires lender approval; until approved, the original deadline applies. Overdue or unresolved borrowing restricts new borrowing.': 'নির্ধারিত সময়ে পণ্য ফেরত দিন। সময় বৃদ্ধিতে ধারদাতার অনুমোদন লাগবে; অনুমোদনের আগে আগের সময়সীমা বহাল থাকবে। মেয়াদোত্তীর্ণ বা অসমাপ্ত ধার থাকলে নতুন ধার সীমিত থাকবে।',
    'QR & PIN Confirmation': 'কিউআর ও পিন নিশ্চিতকরণ',
    'Use the one-time code only with the relevant student during physical handover or return. Never confirm before receiving the item.': 'পণ্য বাস্তবে হস্তান্তর বা ফেরতের সময় কেবল সংশ্লিষ্ট শিক্ষার্থীর সঙ্গে একবার ব্যবহারযোগ্য কোড ব্যবহার করুন। পণ্য হাতে পাওয়ার আগে নিশ্চিত করবেন না।',
    'Respect. Responsibility. Trust.': 'সম্মান, দায়িত্ব ও বিশ্বাস।',
    'Responsible campus marketplace rules for Jagannath University students.': 'জগন্নাথ বিশ্ববিদ্যালয়ের শিক্ষার্থীদের দায়িত্বশীল ক্যাম্পাস মার্কেটপ্লেস ব্যবহারের নিয়ম।',
    'Read these terms before buying, selling, lending or borrowing from fellow JnU students.': 'জগন্নাথ বিশ্ববিদ্যালয়ের সহপাঠীদের সঙ্গে কেনাবেচা ও ধার কার্যক্রমের আগে এই শর্তাবলি পড়ুন।',
    'Read Help & Support for guidance. Direct support and report submission are not yet operational; contact project operators through an available channel.': 'নির্দেশনার জন্য সাহায্য ও সহায়তা পড়ুন। সরাসরি সহায়তা ও অভিযোগ পাঠানো এখনো কার্যকর নয়; কার্যকর মাধ্যমে প্রকল্প পরিচালকদের সঙ্গে যোগাযোগ করুন।',
    'If your account is misused, protect your login and notify project operators through an available channel.': 'অ্যাকাউন্টের অপব্যবহার হলে লগইন নিরাপদ করুন এবং কার্যকর মাধ্যমে প্রকল্প পরিচালকদের জানান।',
  };

  String _tr(BuildContext context, String english) {
    if (Localizations.localeOf(context).languageCode == 'bn') {
      return _bangla[english] ?? english;
    }
    return english;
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
          _tr(context, 'Terms & Conditions'),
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
              _buildHero(context),

              const SizedBox(height: 22),

              _buildImportantNotice(context),

              const SizedBox(height: 25),

              _buildSection(
                context: context,
                number: '01',
                title: 'Eligibility & Acceptance',
                icon: Icons.check_circle_outline_rounded,
                content:
                    'Wastealth is designed for current Jagannath University students. Using the app means agreeing to these terms. Approved student verification and recent authentication are required for restricted marketplace activities.',
              ),

              _buildSection(
                context: context,
                number: '02',
                title: 'About the Platform',
                icon: Icons.storefront_outlined,
                content:
                    'An independent campus marketplace for buying, selling and free lending or borrowing. Wastealth connects students but does not inspect or guarantee products. It is not an official university service.',
              ),

              _buildSection(
                context: context,
                number: '03',
                title: 'Account Responsibility',
                icon: Icons.person_outline_rounded,
                content:
                    'Use accurate student information and protect your login credentials. Never use another student’s identity, ID card or account. You are responsible for activity through your account.',
                bullets: const [
                  'Provide accurate profile and contact information.',
                  'Do not create accounts for fraudulent or misleading purposes.',
                  'Do not share passwords or sensitive login information.',
                  'If your account is misused, protect your login and notify project operators through an available channel.',
                ],
              ),

              _buildSection(
                context: context,
                number: '04',
                title: 'Marketplace Listings',
                icon: Icons.inventory_2_outlined,
                content:
                    'Provide actual photographs, condition, price and descriptions. Do not list stolen, fraudulent, illegal, dangerous or unauthorized items.',
                bullets: const [
                  'Choose the correct material category.',
                  'Describe the quantity and condition accurately.',
                  'Use appropriate and truthful photos when available.',
                  'Provide reasonable location, pickup and delivery information.',
                  'Do not intentionally misrepresent a material to potential buyers.',
                ],
              ),

              _buildSection(
                context: context,
                number: '05',
                title: 'Buying & Selling',
                icon: Icons.handshake_outlined,
                content:
                    'Students must agree on price and exchange arrangements, inspect items and mark an order complete only after the actual exchange.',
              ),

              _buildSection(
                context: context,
                number: '06',
                title: 'Payments & Wallet',
                icon: Icons.account_balance_wallet_outlined,
                content:
                    'Digital payment and wallet features are prototypes, not a guarantee of real money transfers. Never disclose banking credentials, OTPs or payment PINs. Free lending requires no payment or deposit.',
                highlighted: true,
              ),

              _buildSection(
                context: context,
                number: '07',
                title: 'Campus Exchange',
                icon: Icons.local_shipping_outlined,
                content:
                    'Choose a safe, permitted public meeting location convenient to both students. Respect applicable Jagannath University rules and the rights and safety of others.',
              ),

              _buildSection(
                context: context,
                number: '08',
                title: 'Prohibited Activities',
                icon: Icons.block_rounded,
                content:
                    'Do not use Wastealth to commit fraud, harass students, distribute illegal or hazardous items or misuse student information.',
                bullets: const [
                  'Posting intentionally false or deceptive listings.',
                  'Harassing, threatening or abusing other users.',
                  'Attempting to steal another user’s account or information.',
                  'Manipulating reviews, transactions or marketplace activity.',
                  'Using the platform for activities prohibited by applicable law.',
                  'Uploading harmful, offensive or unrelated marketplace content.',
                ],
                warning: true,
              ),

              _buildSection(
                context: context,
                number: '09',
                title: 'Item Safety & Care',
                icon: Icons.health_and_safety_outlined,
                content:
                    'Handle borrowed items responsibly. Promptly disclose loss or damage; do not lend or sell them to another person without permission. Hazardous, contaminated, medical or chemical waste is not suitable for ordinary campus exchanges.',
                warning: true,
              ),

              _buildSection(
                context: context,
                number: '10',
                title: 'Respectful Communication',
                icon: Icons.chat_bubble_outline_rounded,
                content:
                    'Communicate politely with buyers, sellers, lenders and borrowers. Do not share unnecessary private information. Harassment, threats and discrimination are prohibited.',
              ),

              _buildSection(
                context: context,
                number: '11',
                title: 'Reviews & Ratings',
                icon: Icons.star_outline_rounded,
                content:
                    'Rate fellow students honestly after genuine transactions or loans. False, abusive and manipulated reviews are prohibited.',
              ),

              _buildSection(
                context: context,
                number: '12',
                title: 'Reports & Disputes',
                icon: Icons.flag_outlined,
                content:
                    'Try to resolve disputes fairly, preserve relevant evidence and inform the project operators through an available channel. Seek appropriate university authorities for urgent safety concerns. In-app support is currently a prototype.',
              ),

              _buildSection(
                context: context,
                number: '13',
                title: 'Account Restrictions',
                icon: Icons.manage_accounts_outlined,
                content:
                    'Failed, revoked or expired verification, fraud and rule violations may restrict access. The current lending system permits one unresolved borrowing request or loan per student.',
              ),

              _buildSection(
                context: context,
                number: '14',
                title: 'Platform Availability',
                icon: Icons.cloud_outlined,
                content:
                    'Maintenance, updates or technical issues may interrupt the service. Continuous availability and automatic reminders outside the app are not guaranteed.',
              ),

              _buildSection(
                context: context,
                number: '15',
                title: 'Role of Wastealth',
                icon: Icons.info_outline_rounded,
                content:
                    'Wastealth facilitates student exchanges. It is not the owner of listed items, a bank, insurer or official university dispute-resolution authority.',
              ),

              _buildSection(
                context: context,
                number: '16',
                title: 'Changes to These Terms',
                icon: Icons.update_rounded,
                content:
                    'Terms may be updated as features, security measures and campus needs evolve.',
              ),

              const SizedBox(height: 4),

              _buildSection(
                context: context,
                number: '17',
                title: 'Free Lending & Borrowing',
                icon: Icons.handshake_outlined,
                content: 'No fee, rent or deposit may be demanded. Both students must agree on a duration within the lender’s maximum limit.',
              ),

              _buildSection(
                context: context,
                number: '18',
                title: 'Return & Extensions',
                icon: Icons.schedule_rounded,
                content: 'Return items on time. An extension requires lender approval; until approved, the original deadline applies. Overdue or unresolved borrowing restricts new borrowing.',
              ),

              _buildSection(
                context: context,
                number: '19',
                title: 'QR & PIN Confirmation',
                icon: Icons.verified_user_outlined,
                content: 'Use the one-time code only with the relevant student during physical handover or return. Never confirm before receiving the item.',
              ),

              _buildAcademicNotice(context),

              const SizedBox(height: 25),

              _buildContactCard(context),

              const SizedBox(height: 28),

              _buildFooter(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHero(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: _cardDecoration(
        color: _surfaceDark,
        radius: 28,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _HeroIcon(),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _tr(context, 'Respect. Responsibility. Trust.'),
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: _deepOlive,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _tr(context, 'Responsible campus marketplace rules for Jagannath University students.'),
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.5,
                    color: _mutedText,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _tr(context, 'Prototype version • Version 1.0'),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: _olive,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImportantNotice(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: _cardDecoration(
        color: _paleOlive,
        radius: 20,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Icon(
            Icons.info_outline_rounded,
            size: 21,
            color: _olive,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _tr(context, 'Read these terms before buying, selling, lending or borrowing from fellow JnU students.'),
              style: TextStyle(
                fontSize: 10.5,
                height: 1.5,
                color: _mutedText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required BuildContext context,
    required String number,
    required String title,
    required IconData icon,
    required String content,
    List<String>? bullets,
    bool warning = false,
    bool highlighted = false,
  }) {
    Color backgroundColor = _surface;
    Color borderColor = _border;
    Color iconBackground = _softOlive;
    Color iconColor = _olive;

    if (warning) {
      backgroundColor = _sand;
      borderColor = _border;
      iconBackground = _surfaceDark;
      iconColor = _danger;
    } else if (highlighted) {
      backgroundColor = _paleOlive;
      borderColor = _border;
      iconBackground = _softOlive;
      iconColor = _olive;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: borderColor),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 22,
              offset: Offset(0, 9),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: iconBackground,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    icon,
                    size: 21,
                    color: iconColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          number,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: iconColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _tr(context, title),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _deepOlive,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 13),
            Text(
              _tr(context, content),
              style: TextStyle(
                fontSize: 11,
                height: 1.6,
                color: _mutedText,
              ),
            ),
            if (bullets != null && bullets.isNotEmpty) ...[
              const SizedBox(height: 13),
              ...bullets.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: iconColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          _tr(context, item),
                          style: TextStyle(
                            fontSize: 10.5,
                            height: 1.5,
                            color: _mutedText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAcademicNotice(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(
        color: _sand,
        radius: 20,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Icon(
            Icons.school_outlined,
            size: 22,
            color: _olive,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _tr(context, 'Academic Prototype'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _deepOlive,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _tr(context, 'Wastealth is currently an academic application prototype. These terms are prototype content for demonstrating the intended marketplace experience and should be professionally reviewed before any public commercial launch.'),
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

  Widget _buildContactCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(19),
      decoration: _cardDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Icon(
            Icons.support_agent_rounded,
            size: 28,
            color: _olive,
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _tr(context, 'Questions about these terms?'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _deepOlive,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _tr(context, 'Read Help & Support for guidance. Direct support and report submission are not yet operational; contact project operators through an available channel.'),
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

  Widget _buildFooter(BuildContext context) {
    return Center(
      child: Column(
        children: [
           Icon(
            Icons.recycling_rounded,
            size: 27,
            color: _olive,
          ),
          const SizedBox(height: 7),
           Text(
            'Wastealth',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _deepOlive,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            _tr(context, 'Where Waste Finds Value.'),
            style: TextStyle(
              fontSize: 10.5,
              color: _mutedText,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            _tr(context, 'Terms & Conditions • Version 1.0'),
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

class _HeroIcon extends StatelessWidget {
  const _HeroIcon();

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return Container(
      width: 57,
      height: 57,
      decoration: BoxDecoration(
        color: AppAppearance.color(0xFFD9D7C4),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Icon(
        Icons.description_outlined,
        size: 29,
        color: AppAppearance.color(0xFF596047),
      ),
    );
  }
}
