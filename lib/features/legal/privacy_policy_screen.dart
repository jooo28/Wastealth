// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../../core/constants/app_appearance.dart';

import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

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


  // UI-only translations. Original English policy remains available in English mode.
  static const Map<String, String> _bangla = {
    'Privacy Policy': 'গোপনীয়তা নীতি',
    'Information We May Collect': 'যেসব তথ্য সংগ্রহ করা হতে পারে',
    'Wastealth collects student ID, department, batch, session and ID card evidence for private eligibility review. Do not upload ID cards in listings or chat. ID card images are stored in private Supabase Storage; verification details are stored in Firebase. Only authorized reviewers may inspect the evidence. Contact support for correction or removal requests.': 'যোগ্যতা যাচাইয়ের জন্য Wastealth শিক্ষার্থী আইডি, বিভাগ, ব্যাচ, সেশন ও পরিচয়পত্রের প্রমাণ সংগ্রহ করে। তালিকা বা চ্যাটে পরিচয়পত্র দেবেন না। পরিচয়পত্রের ছবি Supabase-এর ব্যক্তিগত স্টোরেজে এবং যাচাইয়ের তথ্য Firebase-এ রাখা হয়। শুধু অনুমোদিত পর্যালোচক প্রমাণ দেখতে পারবেন। সংশোধন বা অপসারণের অনুরোধের জন্য সহায়তায় যোগাযোগ করুন।',
    'Name and basic profile information.': 'নাম ও প্রোফাইলের মৌলিক তথ্য।',
    'Email address and phone number.': 'ইমেইল ঠিকানা ও ফোন নম্বর।',
    'General marketplace location.': 'মার্কেটপ্লেসে ব্যবহৃত সাধারণ অবস্থান।',
    'Profile photo when a user chooses to add one.': 'ব্যবহারকারী চাইলে প্রোফাইলের ছবি।',
    'Listings, material descriptions and listing photos.': 'পণ্যের তালিকা, উপকরণের বিবরণ ও ছবি।',

    'Messages exchanged through marketplace chat.': 'মার্কেটপ্লেস চ্যাটে আদান-প্রদান করা বার্তা।',

    'Account information helps Wastealth identify users and provide personalized marketplace features. Users should provide accurate information and avoid sharing account passwords with other people.': 'অ্যাকাউন্টের তথ্য দিয়ে Wastealth ব্যবহারকারী শনাক্ত করে এবং ব্যক্তিগত প্রয়োজন অনুযায়ী মার্কেটপ্লেসের সুবিধা দেয়। সঠিক তথ্য দিন এবং অন্য কারও সঙ্গে পাসওয়ার্ড শেয়ার করবেন না।',

    'Information included in a marketplace listing may be visible to other Wastealth users. This can include the material title, category, description, quantity, price, photos, condition and general location.': 'মার্কেটপ্লেসে প্রকাশিত উপকরণের তথ্য অন্য ব্যবহারকারীরা দেখতে পারেন। এর মধ্যে উপকরণের নাম, ক্যাটাগরি, বিবরণ, পরিমাণ, মূল্য, ছবি, অবস্থা ও সাধারণ অবস্থান থাকতে পারে।',

    'Wastealth may use general location information to show relevant materials, sellers, buyers, pickup options or nearby marketplace opportunities.': 'প্রাসঙ্গিক উপকরণ, বিক্রেতা, ক্রেতা, সংগ্রহের বিকল্প ও কাছাকাছি সুযোগ দেখাতে Wastealth সাধারণ অবস্থানের তথ্য ব্যবহার করতে পারে।',
    'Only provide location information needed for the marketplace.': 'মার্কেটপ্লেসের জন্য প্রয়োজনীয় অবস্থানের তথ্যই দিন।',
    'Exact addresses should not be publicly displayed unnecessarily.': 'প্রয়োজন ছাড়া সুনির্দিষ্ট ঠিকানা প্রকাশ করবেন না।',
    'Delivery or pickup details may be shared when required for an order.': 'অর্ডারের প্রয়োজনে ডেলিভারি বা সংগ্রহের তথ্য শেয়ার করা হতে পারে।',
    'Marketplace Messages': 'মার্কেটপ্লেসের মেসেজ',
    'Messages may be stored so buyers and sellers can communicate about listings, prices, quantities, pickup, delivery and orders.': 'পণ্যের তালিকা, মূল্য, পরিমাণ, সংগ্রহ, ডেলিভারি ও অর্ডার নিয়ে ক্রেতা-বিক্রেতার যোগাযোগের জন্য বার্তা সংরক্ষিত হতে পারে।',
    'Do not send passwords through marketplace chat.': 'মার্কেটপ্লেস চ্যাটে পাসওয়ার্ড পাঠাবেন না।',
    'Do not send PINs, OTP codes or banking credentials.': 'পিন, ওটিপি বা ব্যাংকিং তথ্য পাঠাবেন না।',
    'Avoid sharing unnecessary sensitive personal information.': 'অপ্রয়োজনীয় সংবেদনশীল ব্যক্তিগত তথ্য শেয়ার করবেন না।',
    'Report suspicious or abusive conversations when necessary.': 'প্রয়োজনে সন্দেহজনক বা আপত্তিকর কথোপকথন রিপোর্ট করুন।',
    'Orders & Transactions': 'অর্ডার ও লেনদেন',
    'Wastealth may store order-related information such as the selected material, buyer and seller references, quantity, price, order status, pickup or delivery method and transaction history.': 'Wastealth নির্বাচিত উপকরণ, ক্রেতা-বিক্রেতার তথ্য, পরিমাণ, মূল্য, অর্ডারের অবস্থা, সংগ্রহ বা ডেলিভারির পদ্ধতি এবং লেনদেনের ইতিহাস সংরক্ষণ করতে পারে।',

    'The current Wastealth academic prototype uses demonstration payment and wallet information. A future production version may connect to approved payment providers.': 'বর্তমান শিক্ষামূলক Wastealth প্রোটোটাইপে পরীক্ষামূলক পেমেন্ট ও ওয়ালেটের তথ্য ব্যবহৃত হয়। ভবিষ্যতে অনুমোদিত পেমেন্ট সেবার সঙ্গে সংযোগ করা হতে পারে।',
    'Wastealth should never ask users to publish payment PINs.': 'Wastealth কখনো পেমেন্ট পিন প্রকাশ করতে বলবে না।',
    'OTP codes should never be shared through marketplace chat.': 'মার্কেটপ্লেস চ্যাটে কখনো ওটিপি শেয়ার করবেন না।',
    'Sensitive payment credentials should be handled by approved payment services.': 'সংবেদনশীল পেমেন্ট তথ্য অনুমোদিত পেমেন্ট সেবার মাধ্যমে পরিচালিত হওয়া উচিত।',
    'Only necessary transaction references should be stored by the application.': 'অ্যাপে শুধু প্রয়োজনীয় লেনদেনের তথ্য সংরক্ষণ করা উচিত।',
    'How Information May Be Used': 'তথ্য যেভাবে ব্যবহার করা হতে পারে',
    'Information may be used to provide and maintain Wastealth features and support marketplace interactions.': 'Wastealth-এর সুবিধা চালু রাখা ও মার্কেটপ্লেসের কার্যক্রম পরিচালনায় তথ্য ব্যবহার করা হতে পারে।',
    'Create and manage user accounts.': 'ব্যবহারকারীর অ্যাকাউন্ট তৈরি ও পরিচালনা করা।',
    'Publish and display marketplace listings.': 'মার্কেটপ্লেসে পণ্যের তালিকা প্রকাশ ও প্রদর্শন করা।',

    'Provide chat and notification features.': 'চ্যাট ও নোটিফিকেশনের সুবিধা দেওয়া।',
    'Manage favorites and marketplace preferences.': 'পছন্দের তালিকা ও মার্কেটপ্লেসের সেটিংস পরিচালনা করা।',
    'Respond to support requests and reports.': 'সহায়তার অনুরোধ ও রিপোর্টের জবাব দেওয়া।',
    'Improve platform reliability and user experience.': 'প্ল্যাটফর্মের নির্ভরযোগ্যতা ও ব্যবহার অভিজ্ঞতা উন্নত করা।',

    'Wastealth may send notifications related to messages, listings, orders, payments and important account activity. Users may be able to control supported notification preferences through Settings.': 'মেসেজ, পণ্যের তালিকা, অর্ডার, পেমেন্ট ও অ্যাকাউন্টের গুরুত্বপূর্ণ কার্যক্রম নিয়ে Wastealth নোটিফিকেশন পাঠাতে পারে। সেটিংস থেকে সমর্থিত নোটিফিকেশনের পছন্দ নিয়ন্ত্রণ করা যেতে পারে।',
    'Firebase & Cloud Services': 'ফায়ারবেস ও ক্লাউড সেবা',
    'The planned production architecture may use Firebase services for authentication, database storage, file storage and notifications. Information required for these features may therefore be processed using configured cloud services.': 'পরিকল্পিত পূর্ণাঙ্গ সংস্করণে লগইন যাচাই, ডেটাবেস, ফাইল সংরক্ষণ ও নোটিফিকেশনের জন্য ফায়ারবেস ব্যবহার করা হতে পারে। তাই এসব সুবিধার প্রয়োজনীয় তথ্য নির্ধারিত ক্লাউড সেবায় প্রক্রিয়াজাত হতে পারে।',

    'Wastealth should only share information when it is necessary for marketplace functionality, user-authorized services, security, support or applicable legal requirements.': 'মার্কেটপ্লেস পরিচালনা, ব্যবহারকারীর অনুমোদিত সেবা, নিরাপত্তা, সহায়তা বা আইনগত প্রয়োজনে প্রয়োজনীয় তথ্যই Wastealth শেয়ার করবে।',
    'Public listing information may be visible to marketplace users.': 'প্রকাশিত পণ্যের তথ্য মার্কেটপ্লেসের ব্যবহারকারীরা দেখতে পারেন।',
    'Order participants may receive information necessary to complete an exchange.': 'অর্ডার সম্পন্ন করতে প্রয়োজনীয় তথ্য সংশ্লিষ্ট ব্যক্তিরা পেতে পারেন।',
    'Service providers may process information required to operate technical features.': 'প্রযুক্তিগত সুবিধা পরিচালনায় সেবাদাতারা প্রয়োজনীয় তথ্য প্রক্রিয়াজাত করতে পারেন।',
    'Personal information should not be sold as part of the academic prototype.': 'এই শিক্ষামূলক প্রোটোটাইপে ব্যক্তিগত তথ্য বিক্রি করা উচিত নয়।',
    'Public Information': 'সর্বসাধারণের জন্য প্রকাশিত তথ্য',
    'Users should understand that information intentionally included in public listings or public marketplace profiles may be visible to other users. Avoid placing private or sensitive information in public descriptions.': 'প্রকাশ্য পণ্যের তালিকা বা প্রোফাইলে ইচ্ছাকৃতভাবে দেওয়া তথ্য অন্যরা দেখতে পারেন। প্রকাশ্য বিবরণে ব্যক্তিগত বা সংবেদনশীল তথ্য দেবেন না।',

    'Wastealth is designed to use reasonable technical and organizational measures to protect user information. However, no digital system can guarantee absolute security.': 'ব্যবহারকারীর তথ্য সুরক্ষায় Wastealth যথাযথ প্রযুক্তিগত ও প্রাতিষ্ঠানিক ব্যবস্থা নেওয়ার জন্য তৈরি। তবে কোনো ডিজিটাল ব্যবস্থাই শতভাগ নিরাপত্তার নিশ্চয়তা দিতে পারে না।',
    'Keep account credentials private.': 'অ্যাকাউন্টের গোপন তথ্য নিজের কাছে রাখুন।',
    'Use strong passwords.': 'শক্তিশালী পাসওয়ার্ড ব্যবহার করুন।',

    'Report suspicious account activity.': 'অ্যাকাউন্টের সন্দেহজনক কার্যক্রম রিপোর্ট করুন।',
    'Use trusted devices and networks when possible.': 'সম্ভব হলে বিশ্বস্ত ডিভাইস ও নেটওয়ার্ক ব্যবহার করুন।',
    'User Privacy Controls': 'ব্যবহারকারীর গোপনীয়তা নিয়ন্ত্রণ',
    'Wastealth is designed to give users reasonable control over account information and supported application preferences.': 'অ্যাকাউন্টের তথ্য ও অ্যাপের সমর্থিত পছন্দগুলো নিয়ন্ত্রণের সুযোগ দেওয়ার জন্য Wastealth তৈরি করা হয়েছে।',
    'Edit profile information.': 'প্রোফাইলের তথ্য সম্পাদনা করা।',
    'Manage notification preferences.': 'নোটিফিকেশনের পছন্দ পরিচালনা করা।',
    'Manage marketplace listings.': 'মার্কেটপ্লেসের পণ্যের তালিকা পরিচালনা করা।',
    'Remove saved favorites.': 'সংরক্ষিত পছন্দের উপকরণ সরিয়ে দেওয়া।',
    'Control supported application settings.': 'অ্যাপের সমর্থিত সেটিংস নিয়ন্ত্রণ করা।',
    'Request account-related support.': 'অ্যাকাউন্ট-সংক্রান্ত সহায়তা চাওয়া।',

    'Information may be retained while it is needed to operate an account, maintain marketplace records, provide support, resolve disputes or satisfy appropriate technical and legal requirements. Retention rules should be finalized before public deployment.': 'অ্যাকাউন্ট পরিচালনা, মার্কেটপ্লেসের রেকর্ড রাখা, সহায়তা দেওয়া, বিরোধ নিষ্পত্তি এবং প্রযুক্তিগত বা আইনগত প্রয়োজন মেটাতে যত দিন প্রয়োজন, তত দিন তথ্য সংরক্ষিত হতে পারে। সর্বসাধারণের জন্য চালুর আগে সংরক্ষণনীতি চূড়ান্ত করা উচিত।',
    'Account Deletion': 'অ্যাকাউন্ট মুছে ফেলা',
    'A future production version may allow users to request deletion of their Wastealth account. Some limited transaction or security records may need to be retained when required for legitimate operational or legal purposes.': 'ভবিষ্যতের পূর্ণাঙ্গ সংস্করণে ব্যবহারকারীরা Wastealth অ্যাকাউন্ট মুছে ফেলার অনুরোধ করতে পারবেন। বৈধ পরিচালনাগত বা আইনগত প্রয়োজনে কিছু লেনদেন ও নিরাপত্তার তথ্য সীমিত সময় সংরক্ষণ করতে হতে পারে।',
    'Children & Sensitive Information': 'শিশুদের ও সংবেদনশীল তথ্য',
    'Wastealth is not designed for collecting unnecessary sensitive personal information. Users should avoid submitting information that is not required for normal marketplace activity.': 'অপ্রয়োজনীয় সংবেদনশীল ব্যক্তিগত তথ্য সংগ্রহের জন্য Wastealth তৈরি হয়নি। সাধারণ মার্কেটপ্লেস কার্যক্রমে প্রয়োজন নেই এমন তথ্য দেওয়া থেকে বিরত থাকুন।',

    'Future versions of Wastealth may integrate third-party services such as payment gateways, maps, authentication providers or cloud infrastructure. Those services may have their own privacy practices.': 'Wastealth-এর ভবিষ্যৎ সংস্করণে পেমেন্ট গেটওয়ে, মানচিত্র, লগইন যাচাইকারী সেবা বা ক্লাউড অবকাঠামোর মতো তৃতীয় পক্ষের সেবা যুক্ত হতে পারে। এসব সেবার নিজস্ব গোপনীয়তা নীতি থাকতে পারে।',

    'This Privacy Policy may be updated as Wastealth develops, introduces new features or changes the way information is processed. Important updates may be communicated through the application.': 'Wastealth-এর উন্নয়ন, নতুন সুবিধা চালু বা তথ্য ব্যবহারের পদ্ধতি বদলালে এই গোপনীয়তা নীতি হালনাগাদ হতে পারে। গুরুত্বপূর্ণ পরিবর্তন অ্যাপের মাধ্যমে জানানো হতে পারে।',

    'Prototype policy • Version 1.0': 'প্রোটোটাইপ নীতিমালা • সংস্করণ ১.০',
    'Privacy at a Glance': 'এক নজরে গোপনীয়তা',

    'Academic Prototype': 'শিক্ষামূলক পরীক্ষামূলক সংস্করণ',
    'Wastealth is an academic student marketplace prototype using Firebase and cloud services. Payment features may be demonstrations. This policy should be reviewed before public launch.': 'Wastealth ফায়ারবেস ও ক্লাউড সেবা ব্যবহারকারী একটি শিক্ষামূলক মার্কেটপ্লেস প্রোটোটাইপ। পেমেন্ট সুবিধা ডেমো হতে পারে। জনসাধারণের জন্য চালুর আগে নীতিমালা পর্যালোচনা প্রয়োজন।',
    'Never Share Sensitive Credentials': 'গোপনীয় তথ্য কখনো শেয়ার করবেন না',
    'Never send your password, payment PIN, OTP, verification code or banking password through a listing, profile or marketplace chat.': 'পণ্যের তালিকা, প্রোফাইল বা মার্কেটপ্লেস চ্যাটে কখনো পাসওয়ার্ড, পেমেন্ট পিন, ওটিপি, যাচাইকরণ কোড বা ব্যাংকিং পাসওয়ার্ড পাঠাবেন না।',
    'Have a privacy concern?': 'গোপনীয়তা নিয়ে কোনো উদ্বেগ আছে?',

    'Where Waste Finds Value.': 'যেখানে বর্জ্য পায় নতুন মূল্য।',
    'Privacy Policy • Version 1.0': 'গোপনীয়তা নীতি • সংস্করণ ১.০',
    'Information We Collect': 'সংগৃহীত তথ্য',
    'Wastealth collects student ID, department, batch, session and student ID card evidence to review Jagannath University eligibility. Verification records are not intended for public listings or profiles.': 'জগন্নাথ বিশ্ববিদ্যালয়ের শিক্ষার্থী হিসেবে যোগ্যতা যাচাই করতে Wastealth শিক্ষার্থী আইডি, বিভাগ, ব্যাচ, সেশন ও পরিচয়পত্রের ছবি সংগ্রহ করে। যাচাইয়ের তথ্য প্রকাশ্য পণ্য তালিকা বা প্রোফাইলের জন্য নয়।',
    'Account Information': 'অ্যাকাউন্টের তথ্য',
    'Name, email, phone number and optional profile information support account operations. Keep your login details confidential and submit accurate information.': 'নাম, ইমেইল, ফোন নম্বর ও ঐচ্ছিক প্রোফাইল তথ্য অ্যাকাউন্ট পরিচালনায় ব্যবহৃত হয়। লগইন তথ্য গোপন রাখুন এবং সঠিক তথ্য জমা দিন।',
    'Marketplace Listings': 'মার্কেটপ্লেসের তালিকা',
    'Listing photographs, titles, descriptions, condition, prices, quantities and general pickup locations may be visible to other signed-in students. Never include your ID card or private information in a listing.': 'পণ্যের ছবি, নাম, বিবরণ, অবস্থা, মূল্য, পরিমাণ ও সাধারণ সংগ্রহের স্থান অন্য লগইন করা শিক্ষার্থীরা দেখতে পারেন। তালিকায় পরিচয়পত্র বা ব্যক্তিগত তথ্য দেবেন না।',
    'Location Information': 'অবস্থানের তথ্য',
    'General campus location and pickup details help students arrange exchanges. Share only what is necessary; avoid publishing your exact residence or private address.': 'ক্যাম্পাসের সাধারণ অবস্থান ও সংগ্রহের তথ্য শিক্ষার্থীদের বিনিময়ের ব্যবস্থা করতে সাহায্য করে। শুধু প্রয়োজনীয় তথ্য দিন; বাসার সঠিক ঠিকানা প্রকাশ করবেন না।',
    'Private Messages': 'ব্যক্তিগত বার্তা',
    'Buyer–seller and lender–borrower messages are stored to support transactions and relevant participants. Never share passwords, ID documents, banking details or other sensitive information in chat.': 'ক্রেতা-বিক্রেতা ও ধারদাতা-ধারগ্রহীতার বার্তা সংশ্লিষ্ট কার্যক্রমে সহায়তার জন্য সংরক্ষিত হয়। চ্যাটে পাসওয়ার্ড, পরিচয়পত্র, ব্যাংকিং বা সংবেদনশীল তথ্য দেবেন না।',
    'Order & Loan Records': 'অর্ডার ও ধারের তথ্য',
    'Wastealth may store participants, item details, orders, loan requests, agreed durations, handover and return status, and reviews to manage exchanges and safety.': 'পণ্য বিনিময় ও নিরাপত্তার জন্য Wastealth সংশ্লিষ্ট শিক্ষার্থীর তথ্য, পণ্যের বিবরণ, অর্ডার, ধার আবেদন, সম্মত সময়সীমা, হস্তান্তর ও ফেরতের অবস্থা এবং মূল্যায়ন সংরক্ষণ করতে পারে।',
    'Payments & Wallet': 'পেমেন্ট ও ওয়ালেট',
    'The wallet and payment features use prototype information and are not a real payment gateway. Free lending does not involve any payment or deposit.': 'ওয়ালেট ও পেমেন্টে পরীক্ষামূলক তথ্য ব্যবহৃত হয়; এগুলো বাস্তব পেমেন্ট গেটওয়ে নয়। বিনামূল্যে ধার কার্যক্রমে কোনো অর্থ বা জামানত লাগে না।',
    'How Information Is Used': 'তথ্য ব্যবহারের উদ্দেশ্য',
    'Information supports accounts, student verification, buying, selling, lending, communication, orders, safety and app improvements.': 'অ্যাকাউন্ট পরিচালনা, শিক্ষার্থী যাচাই, কেনাবেচা, ধার কার্যক্রম, যোগাযোগ, অর্ডার, নিরাপত্তা ও অ্যাপ উন্নয়নে তথ্য ব্যবহৃত হয়।',
    'Notifications': 'বিজ্ঞপ্তি',
    'Notifications may relate to messages, listings, orders, lending and account activity. Lending reminders are currently in-app; scheduled background delivery is not guaranteed.': 'বার্তা, পণ্যের তালিকা, অর্ডার, ধার ও অ্যাকাউন্ট কার্যক্রমের বিজ্ঞপ্তি থাকতে পারে। ধারের স্মরণবার্তা বর্তমানে অ্যাপের ভেতরে; অ্যাপ বন্ধ থাকলে নির্ধারিত বিজ্ঞপ্তির নিশ্চয়তা নেই।',
    'Firebase, Supabase & Cloudinary': 'ফায়ারবেস, সুপাবেজ ও ক্লাউডিনারি',
    'Firebase supports authentication and marketplace records. Private Supabase storage is intended for student ID evidence. Cloudinary hosts public item photos. Do not upload ID cards through public photo fields.': 'ফায়ারবেস পরিচয় নিশ্চিতকরণ ও মার্কেটপ্লেসের তথ্য পরিচালনা করে। শিক্ষার্থী পরিচয়পত্রের জন্য ব্যক্তিগত সুপাবেজ সংরক্ষণের ব্যবস্থা আছে। ক্লাউডিনারি প্রকাশ্য পণ্যের ছবি রাখে। সাধারণ ছবি আপলোডের স্থানে পরিচয়পত্র দেবেন না।',
    'Data Sharing': 'তথ্য ভাগাভাগি',
    'Information may be shared as needed for marketplace functionality, verification, security, authorized services or applicable legal requirements. ID evidence is intended only for authorized review, not ordinary students.': 'মার্কেটপ্লেস কার্যক্রম, যাচাই, নিরাপত্তা, অনুমোদিত সেবা বা প্রযোজ্য আইনি প্রয়োজনে তথ্য ভাগাভাগি করা হতে পারে। পরিচয়পত্রের প্রমাণ শুধু অনুমোদিত পর্যালোচনার জন্য, সাধারণ শিক্ষার্থীদের জন্য নয়।',
    'Public Profile Information': 'প্রকাশ্য প্রোফাইল তথ্য',
    'Signed-in users may see public display names, general locations, bios, listings and visible reviews. With the student’s opt-in, currently verified students can also view the verified full name, full student ID, department, batch and session. Consent can be withdrawn in Profile. Private contact details and ID card images are never included in the academic profile. Sharing does not prevent someone from copying information already viewed.': 'লগইন করা শিক্ষার্থীরা প্রদর্শিত নাম, সাধারণ অবস্থান, পরিচিতি, তালিকা ও দৃশ্যমান রিভিউ দেখতে পারেন। সংশ্লিষ্ট শিক্ষার্থীর সম্মতিতে বর্তমানে যাচাইকৃত শিক্ষার্থীরা যাচাইকৃত পূর্ণ নাম, সম্পূর্ণ শিক্ষার্থী আইডি, বিভাগ, ব্যাচ ও সেশন দেখতে পারবেন। প্রোফাইল থেকে সম্মতি প্রত্যাহার করা যাবে। একাডেমিক প্রোফাইলে ব্যক্তিগত যোগাযোগের তথ্য বা পরিচয়পত্রের ছবি থাকে না। আগে দেখা তথ্য অন্য কেউ কপি করে রাখতে পারেন।',
    'Data Security': 'তথ্যের নিরাপত্তা',
    'Authentication, Firestore rules and private storage are designed to protect information. Private identity storage and real-device workflows require final testing. No digital system guarantees absolute security.': 'পরিচয় নিশ্চিতকরণ, ফায়ারস্টোর নিয়ম ও ব্যক্তিগত সংরক্ষণ তথ্য সুরক্ষার জন্য ব্যবহৃত হয়। ব্যক্তিগত পরিচয়পত্র সংরক্ষণ ও বাস্তব ডিভাইসের কার্যক্রমের চূড়ান্ত পরীক্ষা বাকি। কোনো ডিজিটাল ব্যবস্থা শতভাগ নিরাপত্তা নিশ্চিত করে না।',
    'Your Privacy Controls': 'আপনার গোপনীয়তা নিয়ন্ত্রণ',
    'Students can edit supported public profile fields, manage listings, favorites and available settings. Avoid adding unnecessary personal information.': 'শিক্ষার্থীরা প্রোফাইলের সংশোধনযোগ্য প্রকাশ্য তথ্য, পণ্যের তালিকা, পছন্দের তালিকা ও বিদ্যমান সেটিংস পরিচালনা করতে পারেন। অপ্রয়োজনীয় ব্যক্তিগত তথ্য যোগ করবেন না।',
    'Data Retention': 'তথ্য সংরক্ষণের সময়সীমা',
    'Records may be retained for accounts, verification, transactions, safety and disputes. Specific retention and automated deletion periods remain to be established.': 'অ্যাকাউন্ট, যাচাই, লেনদেন, নিরাপত্তা ও বিরোধের প্রয়োজনে তথ্য সংরক্ষিত থাকতে পারে। নির্দিষ্ট সংরক্ষণ ও স্বয়ংক্রিয় অপসারণের সময়সীমা চূড়ান্ত করা বাকি।',
    'Account & Data Deletion': 'অ্যাকাউন্ট ও তথ্য অপসারণ',
    'Secure deletion of the entire account and associated records is still under development. Contact project operators through an available channel for correction or removal requests.': 'সম্পূর্ণ অ্যাকাউন্ট ও সংশ্লিষ্ট তথ্য নিরাপদে অপসারণের সুবিধা উন্নয়নাধীন। তথ্য সংশোধন বা অপসারণের অনুরোধে কার্যকর মাধ্যমে প্রকল্প পরিচালকদের সঙ্গে যোগাযোগ করুন।',
    'Camera & Photographs': 'ক্যামেরা ও ছবি',
    'The app may request relevant device permissions for item photos, identity evidence and QR scanning. Submit only necessary photos and documents in their designated screens.': 'পণ্যের ছবি, পরিচয়পত্রের প্রমাণ ও কিউআর স্ক্যানের জন্য অ্যাপ প্রয়োজনীয় ডিভাইস অনুমতি চাইতে পারে। শুধু প্রয়োজনীয় ছবি ও নথি নির্ধারিত পেজে দিন।',
    'Third-Party Services': 'তৃতীয় পক্ষের সেবা',
    'Configured cloud services may process data under their own privacy practices. The app is an independent project for Jagannath University students, not an official university administrative service.': 'ব্যবহৃত ক্লাউড সেবাগুলো নিজস্ব গোপনীয়তা নীতি অনুযায়ী তথ্য পরিচালনা করতে পারে। অ্যাপটি জগন্নাথ বিশ্ববিদ্যালয়ের শিক্ষার্থীদের জন্য স্বতন্ত্র প্রকল্প, বিশ্ববিদ্যালয়ের আনুষ্ঠানিক প্রশাসনিক সেবা নয়।',
    'Changes to This Policy': 'নীতিমালার পরিবর্তন',
    'This policy may change as features, security or information practices change. Review the updated policy before using new features.': 'নতুন সুবিধা, নিরাপত্তা বা তথ্য ব্যবস্থাপনা পরিবর্তিত হলে নীতিমালা হালনাগাদ হতে পারে। নতুন সুবিধা ব্যবহারের আগে হালনাগাদ নীতি পড়ুন।',
    'Your Identity. Your Privacy.': 'আপনার পরিচয়, আপনার গোপনীয়তা।',
    'Respecting the personal information of Jagannath University students.': 'জগন্নাথ বিশ্ববিদ্যালয়ের শিক্ষার্থীদের ব্যক্তিগত তথ্যের প্রতি সম্মান ও দায়িত্বশীলতা।',
    'We aim to collect only information needed for account operations, student verification and safe campus exchanges.': 'অ্যাকাউন্ট পরিচালনা, শিক্ষার্থী যাচাই ও নিরাপদ ক্যাম্পাস বিনিময়ের জন্য প্রয়োজনীয় তথ্যই সংগ্রহ করা আমাদের লক্ষ্য।',
    'Read Help & Support for guidance. Direct support is still a prototype; use an available channel to contact project operators.': 'নির্দেশনার জন্য সাহায্য ও সহায়তা পড়ুন। সরাসরি সহায়তা এখনো পরীক্ষামূলক; কার্যকর মাধ্যমে প্রকল্প পরিচালকদের সঙ্গে যোগাযোগ করুন।',
    'Connect buyers, sellers, lenders and borrowers.': 'ক্রেতা, বিক্রেতা, ধারদাতা ও ধারগ্রহীতাকে সংযুক্ত করা।',
    'Manage orders, borrowing requests and returns.': 'অর্ডার, ধার আবেদন ও ফেরত পরিচালনা করা।',
    'Orders, lending records, reviews and marketplace activity.': 'অর্ডার, ধারের তথ্য, মূল্যায়ন ও মার্কেটপ্লেস কার্যক্রম।',
    'Keep account verification codes private; use lending PINs only for the intended handover or return.': 'অ্যাকাউন্ট যাচাই কোড গোপন রাখুন; ধারের পিন শুধু নির্ধারিত হস্তান্তর বা ফেরতে ব্যবহার করুন।',
  };

  String _localize(BuildContext context, String english) {
    if (Localizations.localeOf(context).languageCode != 'bn') return english;
    return _bangla[english] ?? english;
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
                  _localize(context, 'Privacy Policy'),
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
              _buildPrivacySummary(context),
              const SizedBox(height: 25),

              _buildSection(
                context,
                number: '01',
                title: 'Information We Collect',
                icon: Icons.folder_open_outlined,
                content:
                    'Wastealth collects student ID, department, batch, session and student ID card evidence to review Jagannath University eligibility. Verification records are not intended for public listings or profiles.',
                bullets: const [
                  'Name and basic profile information.',
                  'Email address and phone number.',
                  'General marketplace location.',
                  'Profile photo when a user chooses to add one.',
                  'Listings, material descriptions and listing photos.',
                  'Orders, lending records, reviews and marketplace activity.',
                  'Messages exchanged through marketplace chat.',
                ],
              ),

              _buildSection(
                context,
                number: '02',
                title: 'Account Information',
                icon: Icons.person_outline_rounded,
                content:
                    'Name, email, phone number and optional profile information support account operations. Keep your login details confidential and submit accurate information.',
              ),

              _buildSection(
                context,
                number: '03',
                title: 'Marketplace Listings',
                icon: Icons.inventory_2_outlined,
                content:
                    'Listing photographs, titles, descriptions, condition, prices, quantities and general pickup locations may be visible to other signed-in students. Never include your ID card or private information in a listing.',
                highlighted: true,
              ),

              _buildSection(
                context,
                number: '04',
                title: 'Location Information',
                icon: Icons.location_on_outlined,
                content:
                    'General campus location and pickup details help students arrange exchanges. Share only what is necessary; avoid publishing your exact residence or private address.',
                bullets: const [
                  'Only provide location information needed for the marketplace.',
                  'Exact addresses should not be publicly displayed unnecessarily.',
                  'Delivery or pickup details may be shared when required for an order.',
                ],
              ),

              _buildSection(
                context,
                number: '05',
                title: 'Private Messages',
                icon: Icons.chat_bubble_outline_rounded,
                content:
                    'Buyer–seller and lender–borrower messages are stored to support transactions and relevant participants. Never share passwords, ID documents, banking details or other sensitive information in chat.',
                bullets: const [
                  'Do not send passwords through marketplace chat.',
                  'Do not send PINs, OTP codes or banking credentials.',
                  'Avoid sharing unnecessary sensitive personal information.',
                  'Report suspicious or abusive conversations when necessary.',
                ],
                warning: true,
              ),

              _buildSection(
                context,
                number: '06',
                title: 'Order & Loan Records',
                icon: Icons.receipt_long_outlined,
                content:
                    'Wastealth may store participants, item details, orders, loan requests, agreed durations, handover and return status, and reviews to manage exchanges and safety.',
              ),

              _buildSection(
                context,
                number: '07',
                title: 'Payments & Wallet',
                icon: Icons.account_balance_wallet_outlined,
                content:
                    'The wallet and payment features use prototype information and are not a real payment gateway. Free lending does not involve any payment or deposit.',
                bullets: const [
                  'Wastealth should never ask users to publish payment PINs.',
                  'OTP codes should never be shared through marketplace chat.',
                  'Sensitive payment credentials should be handled by approved payment services.',
                  'Only necessary transaction references should be stored by the application.',
                ],
                highlighted: true,
              ),

              _buildSection(
                context,
                number: '08',
                title: 'How Information Is Used',
                icon: Icons.settings_suggest_outlined,
                content:
                    'Information supports accounts, student verification, buying, selling, lending, communication, orders, safety and app improvements.',
                bullets: const [
                  'Create and manage user accounts.',
                  'Publish and display marketplace listings.',
                  'Connect buyers, sellers, lenders and borrowers.',
                  'Manage orders, borrowing requests and returns.',
                  'Provide chat and notification features.',
                  'Manage favorites and marketplace preferences.',
                  'Respond to support requests and reports.',
                  'Improve platform reliability and user experience.',
                ],
              ),

              _buildSection(
                context,
                number: '09',
                title: 'Notifications',
                icon: Icons.notifications_none_rounded,
                content:
                    'Notifications may relate to messages, listings, orders, lending and account activity. Lending reminders are currently in-app; scheduled background delivery is not guaranteed.',
              ),

              _buildSection(
                context,
                number: '10',
                title: 'Firebase, Supabase & Cloudinary',
                icon: Icons.cloud_outlined,
                content:
                    'Firebase supports authentication and marketplace records. Private Supabase storage is intended for student ID evidence. Cloudinary hosts public item photos. Do not upload ID cards through public photo fields.',
                highlighted: true,
              ),

              _buildSection(
                context,
                number: '11',
                title: 'Data Sharing',
                icon: Icons.people_outline_rounded,
                content:
                    'Information may be shared as needed for marketplace functionality, verification, security, authorized services or applicable legal requirements. ID evidence is intended only for authorized review, not ordinary students.',
                bullets: const [
                  'Public listing information may be visible to marketplace users.',
                  'Order participants may receive information necessary to complete an exchange.',
                  'Service providers may process information required to operate technical features.',
                  'Personal information should not be sold as part of the academic prototype.',
                ],
              ),

              _buildSection(
                context,
                number: '12',
                title: 'Public Profile Information',
                icon: Icons.public_rounded,
                content:
                    'Signed-in users may see public display names, general locations, bios, listings and visible reviews. With the student’s opt-in, currently verified students can also view the verified full name, full student ID, department, batch and session. Consent can be withdrawn in Profile. Private contact details and ID card images are never included in the academic profile. Sharing does not prevent someone from copying information already viewed.',
                warning: true,
              ),

              _buildSection(
                context,
                number: '13',
                title: 'Data Security',
                icon: Icons.security_rounded,
                content:
                    'Authentication, Firestore rules and private storage are designed to protect information. Private identity storage and real-device workflows require final testing. No digital system guarantees absolute security.',
                bullets: const [
                  'Keep account credentials private.',
                  'Use strong passwords.',
                  'Keep account verification codes private; use lending PINs only for the intended handover or return.',
                  'Report suspicious account activity.',
                  'Use trusted devices and networks when possible.',
                ],
              ),

              _buildSection(
                context,
                number: '14',
                title: 'Your Privacy Controls',
                icon: Icons.tune_rounded,
                content:
                    'Students can edit supported public profile fields, manage listings, favorites and available settings. Avoid adding unnecessary personal information.',
                bullets: const [
                  'Edit profile information.',
                  'Manage notification preferences.',
                  'Manage marketplace listings.',
                  'Remove saved favorites.',
                  'Control supported application settings.',
                  'Request account-related support.',
                ],
              ),

              _buildSection(
                context,
                number: '15',
                title: 'Data Retention',
                icon: Icons.schedule_rounded,
                content:
                    'Records may be retained for accounts, verification, transactions, safety and disputes. Specific retention and automated deletion periods remain to be established.',
              ),

              _buildSection(
                context,
                number: '16',
                title: 'Account & Data Deletion',
                icon: Icons.person_remove_outlined,
                content:
                    'Secure deletion of the entire account and associated records is still under development. Contact project operators through an available channel for correction or removal requests.',
              ),

              _buildSection(
                context,
                number: '17',
                title: 'Camera & Photographs',
                icon: Icons.family_restroom_outlined,
                content:
                    'The app may request relevant device permissions for item photos, identity evidence and QR scanning. Submit only necessary photos and documents in their designated screens.',
              ),

              _buildSection(
                context,
                number: '18',
                title: 'Third-Party Services',
                icon: Icons.link_rounded,
                content:
                    'Configured cloud services may process data under their own privacy practices. The app is an independent project for Jagannath University students, not an official university administrative service.',
              ),

              _buildSection(
                context,
                number: '19',
                title: 'Changes to This Policy',
                icon: Icons.update_rounded,
                content:
                    'This policy may change as features, security or information practices change. Review the updated policy before using new features.',
              ),

              const SizedBox(height: 4),
              _buildAcademicNotice(context),
              const SizedBox(height: 22),
              _buildSafetyCard(context),
              const SizedBox(height: 22),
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
          _PrivacyHeroIcon(),
          SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _localize(context, 'Your Identity. Your Privacy.'),
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: _deepOlive,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  _localize(context, 'Respecting the personal information of Jagannath University students.'),
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.5,
                    color: _mutedText,
                  ),
                ),
                SizedBox(height: 12),
                Text(
                  _localize(context, 'Prototype policy • Version 1.0'),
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

  Widget _buildPrivacySummary(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(
        color: _paleOlive,
        radius: 20,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.verified_user_outlined,
            size: 23,
            color: _olive,
          ),
          SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _localize(context, 'Privacy at a Glance'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _deepOlive,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  _localize(context, 'We aim to collect only information needed for account operations, student verification and safe campus exchanges.'),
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

  Widget _buildSection(BuildContext context, {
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
                          _localize(context, title),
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
              _localize(context, content),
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
                          _localize(context, item),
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
          SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _localize(context, 'Academic Prototype'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _deepOlive,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  _localize(context, 'Wastealth is an academic student marketplace prototype using Firebase and cloud services. Payment features may be demonstrations. This policy should be reviewed before public launch.'),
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

  Widget _buildSafetyCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: _cardDecoration(
        color: _sand,
        radius: 20,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.lock_outline_rounded,
            size: 23,
            color: _danger,
          ),
          SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _localize(context, 'Never Share Sensitive Credentials'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _danger,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  _localize(context, 'Never send your password, payment PIN, OTP, verification code or banking password through a listing, profile or marketplace chat.'),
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
          SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _localize(context, 'Have a privacy concern?'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _deepOlive,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  _localize(context, 'Read Help & Support for guidance. Direct support is still a prototype; use an available channel to contact project operators.'),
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
            Icons.shield_outlined,
            size: 27,
            color: _olive,
          ),
          SizedBox(height: 7),
          Text(
            'Wastealth',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _deepOlive,
            ),
          ),
          SizedBox(height: 3),
          Text(
            _localize(context, 'Where Waste Finds Value.'),
            style: TextStyle(
              fontSize: 10.5,
              color: _mutedText,
            ),
          ),
          SizedBox(height: 7),
          Text(
            _localize(context, 'Privacy Policy • Version 1.0'),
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

class _PrivacyHeroIcon extends StatelessWidget {
  const _PrivacyHeroIcon();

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
        Icons.privacy_tip_outlined,
        size: 29,
        color: AppAppearance.color(0xFF596047),
      ),
    );
  }
}
