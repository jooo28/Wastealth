// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../../core/constants/app_appearance.dart';
import '../../core/localization/ui_translations.dart';

import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';

class RecycleTipsScreen extends StatefulWidget {
  const RecycleTipsScreen({super.key});

  @override
  State<RecycleTipsScreen> createState() => _RecycleTipsScreenState();
}

class _RecycleTipsScreenState extends State<RecycleTipsScreen> {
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

  // Screen-specific translations; English source values remain unchanged.
  static const Map<String, String> _bangla = {
    'All': 'সব',
    'Plastic': 'প্লাস্টিক',
    'Paper': 'কাগজ',
    'Metal': 'ধাতু',
    'Glass': 'কাচ',
    'E-Waste': 'ইলেকট্রনিক বর্জ্য',
    'Textile': 'বস্ত্র',
    'Organic': 'জৈব বর্জ্য',
    'Marketplace': 'মার্কেটপ্লেস',
    'Prepare Plastic for Recycling': 'প্লাস্টিক পুনর্ব্যবহারের জন্য প্রস্তুত করুন',
    'Clean and separate plastic materials before listing or recycling.': 'তালিকাভুক্ত বা পুনর্ব্যবহারের আগে প্লাস্টিক পরিষ্কার ও আলাদা করুন।',
    'Remove leftover food, liquid or other waste.': 'অবশিষ্ট খাবার, তরল বা অন্য বর্জ্য সরিয়ে ফেলুন।',
    'Rinse bottles, containers and packaging when possible.': 'সম্ভব হলে বোতল, পাত্র ও মোড়ক ধুয়ে নিন।',
    'Let the materials dry before storing them.': 'সংরক্ষণের আগে উপকরণগুলো শুকিয়ে নিন।',
    'Separate different types of plastic when you can identify them.': 'শনাক্ত করতে পারলে বিভিন্ন ধরনের প্লাস্টিক আলাদা করুন।',
    'Compress empty bottles to reduce storage space when appropriate.': 'প্রয়োজনে জায়গা বাঁচাতে খালি বোতল চেপে ছোট করুন।',
    'Do not mix heavily contaminated plastic with clean recyclable material.': 'অতিরিক্ত নোংরা প্লাস্টিক পরিষ্কার পুনর্ব্যবহারযোগ্য উপকরণের সঙ্গে মেশাবেন না।',
    'Keep Paper and Cardboard Dry': 'কাগজ ও কার্ডবোর্ড শুকনো রাখুন',
    'Dry and clean paper has better reuse and recycling potential.': 'শুকনো ও পরিষ্কার কাগজ পুনরায় ব্যবহার ও পুনর্ব্যবহারের জন্য বেশি উপযোগী।',
    'Keep newspapers, books, paper and cardboard away from water.': 'সংবাদপত্র, বই, কাগজ ও কার্ডবোর্ড পানি থেকে দূরে রাখুন।',
    'Flatten cardboard boxes to save storage space.': 'সংরক্ষণের জায়গা বাঁচাতে কার্ডবোর্ডের বাক্স সমতল করুন।',
    'Remove food residue and other contaminants.': 'খাবারের অবশিষ্টাংশ ও অন্যান্য ময়লা সরিয়ে ফেলুন।',
    'Separate reusable boxes from damaged paper waste.': 'ব্যবহারযোগ্য বাক্স ক্ষতিগ্রস্ত কাগজের বর্জ্য থেকে আলাদা রাখুন।',
    'Bundle similar paper materials together when possible.': 'সম্ভব হলে একই ধরনের কাগজ একসঙ্গে বেঁধে রাখুন।',
    'Avoid storing wet or food-contaminated paper with clean paper.': 'ভেজা বা খাবারে নোংরা কাগজ পরিষ্কার কাগজের সঙ্গে রাখবেন না।',
    'Sort Metal Materials': 'ধাতব উপকরণ বাছাই করুন',
    'Separate reusable metal items and keep them safe for handling.': 'পুনর্ব্যবহারযোগ্য ধাতব উপকরণ আলাদা করুন এবং নিরাপদে রাখুন।',
    'Separate aluminium cans, iron, steel and other metal when possible.': 'সম্ভব হলে অ্যালুমিনিয়ামের ক্যান, লোহা, ইস্পাত ও অন্য ধাতু আলাদা করুন।',
    'Empty and clean metal containers before storage.': 'সংরক্ষণের আগে ধাতব পাত্র খালি ও পরিষ্কার করুন।',
    'Keep sharp metal edges covered or safely contained.': 'ধাতুর ধারালো প্রান্ত ঢেকে বা নিরাপদ পাত্রে রাখুন।',
    'Store metal in a dry location to reduce unnecessary corrosion.': 'মরিচা কমাতে ধাতু শুকনো জায়গায় সংরক্ষণ করুন।',
    'Mention the material type and approximate weight in your listing.': 'তালিকায় উপকরণের ধরন ও আনুমানিক ওজন উল্লেখ করুন।',
    'Do not leave exposed sharp metal where it can cause injury.': 'আঘাত লাগতে পারে এমন স্থানে ধারালো ধাতু খোলা অবস্থায় রাখবেন না।',
    'Handle Glass Safely': 'কাচ নিরাপদে সামলান',
    'Glass can often be reused or recycled, but safe handling is important.': 'কাচ অনেক সময় পুনরায় ব্যবহার বা পুনর্ব্যবহার করা যায়, তবে নিরাপদে সামলানো জরুরি।',
    'Empty and rinse bottles and jars.': 'বোতল ও জার খালি করে ধুয়ে নিন।',
    'Separate intact reusable glass from broken glass.': 'অক্ষত ব্যবহারযোগ্য কাচ ভাঙা কাচ থেকে আলাদা করুন।',
    'Store glass in a strong box or container.': 'কাচ মজবুত বাক্স বা পাত্রে রাখুন।',
    'Wrap broken pieces carefully before handling.': 'ভাঙা টুকরো ধরার আগে সাবধানে মুড়িয়ে নিন।',
    'Clearly mention broken glass when creating a marketplace listing.': 'মার্কেটপ্লেসে তালিকা তৈরির সময় ভাঙা কাচের বিষয়টি স্পষ্টভাবে লিখুন।',
    'Never place loose broken glass where buyers, sellers or collectors may be injured.': 'ক্রেতা, বিক্রেতা বা সংগ্রহকারীর আঘাত লাগতে পারে এমন স্থানে খোলা ভাঙা কাচ রাখবেন না।',
    'Prepare E-Waste Responsibly': 'ই-বর্জ্য দায়িত্বশীলভাবে প্রস্তুত করুন',
    'Electronic waste needs careful handling because some components require specialized processing.': 'ইলেকট্রনিক বর্জ্যের কিছু অংশ বিশেষ প্রক্রিয়াজাতকরণের প্রয়োজন হওয়ায় এগুলো সাবধানে সামলাতে হয়।',
    'Keep phones, cables, chargers and electronics separate from household waste.': 'ফোন, তার, চার্জার ও ইলেকট্রনিক সামগ্রী গৃহস্থালির বর্জ্য থেকে আলাদা রাখুন।',
    'Remove personal information from devices before selling or recycling them.': 'বিক্রি বা পুনর্ব্যবহারের আগে ডিভাইস থেকে ব্যক্তিগত তথ্য মুছে ফেলুন।',
    'Keep electronic items dry and protected from physical damage.': 'ইলেকট্রনিক সামগ্রী শুকনো রাখুন এবং ভাঙচুর থেকে রক্ষা করুন।',
    'Separate batteries when safe and appropriate.': 'নিরাপদ ও উপযুক্ত হলে ব্যাটারি আলাদা করুন।',
    'Describe whether the device is working, damaged or only useful for parts.': 'ডিভাইস সচল, নষ্ট নাকি শুধু যন্ত্রাংশের জন্য উপযোগী—তা উল্লেখ করুন।',
    'Do not burn, crush or dismantle batteries or electronic components unless you are properly equipped and trained.': 'প্রয়োজনীয় সরঞ্জাম ও প্রশিক্ষণ ছাড়া ব্যাটারি বা ইলেকট্রনিক যন্ত্রাংশ পোড়াবেন, চূর্ণ করবেন বা খুলবেন না।',
    'Reuse Textile Waste': 'কাপড়ের বর্জ্য পুনরায় ব্যবহার করুন',
    'Fabric scraps and old textiles may have value for reuse, recycling or industrial processing.': 'কাপড়ের টুকরো ও পুরোনো বস্ত্র পুনরায় ব্যবহার, পুনর্ব্যবহার বা শিল্পে প্রক্রিয়াজাত করার কাজে লাগতে পারে।',
    'Keep fabric scraps clean and dry.': 'কাপড়ের টুকরো পরিষ্কার ও শুকনো রাখুন।',
    'Separate cotton, synthetic and mixed materials when known.': 'শনাক্ত করতে পারলে সুতি, কৃত্রিম ও মিশ্র কাপড় আলাদা করুন।',
    'Remove unrelated waste from textile bundles.': 'কাপড়ের গুচ্ছ থেকে অন্যান্য বর্জ্য সরিয়ে ফেলুন।',
    'Fold or bundle large quantities for easier storage.': 'সহজে সংরক্ষণের জন্য বেশি পরিমাণ কাপড় ভাঁজ বা গুচ্ছ করে রাখুন।',
    'Mention fabric type, condition and approximate quantity in your listing.': 'তালিকায় কাপড়ের ধরন, অবস্থা ও আনুমানিক পরিমাণ উল্লেখ করুন।',
    'Avoid mixing wet, oily or heavily contaminated fabric with clean textile waste.': 'ভেজা, তেলযুক্ত বা অতিরিক্ত নোংরা কাপড় পরিষ্কার কাপড়ের বর্জ্যের সঙ্গে মেশাবেন না।',
    'Manage Organic Waste': 'জৈব বর্জ্য ব্যবস্থাপনা করুন',
    'Some food and agricultural waste can be useful for composting or material recovery.': 'কিছু খাদ্য ও কৃষিবর্জ্য কম্পোস্ট তৈরি বা উপকরণ পুনরুদ্ধারে কাজে লাগতে পারে।',
    'Separate organic waste from plastic, glass and metal.': 'জৈব বর্জ্য প্লাস্টিক, কাচ ও ধাতু থেকে আলাদা করুন।',
    'Identify the material clearly, such as fruit peel, husk or plant residue.': 'ফলের খোসা, তুষ বা উদ্ভিদের অবশিষ্টাংশের মতো উপকরণের ধরন স্পষ্ট করুন।',
    'Keep reusable agricultural by-products separate from general garbage.': 'পুনর্ব্যবহারযোগ্য কৃষিজ উপজাত সাধারণ আবর্জনা থেকে আলাদা রাখুন।',
    'Use suitable containers for temporary storage.': 'সাময়িক সংরক্ষণের জন্য উপযুক্ত পাত্র ব্যবহার করুন।',
    'List the approximate quantity and freshness or condition accurately.': 'আনুমানিক পরিমাণ ও সতেজতা বা অবস্থা সঠিকভাবে উল্লেখ করুন।',
    'Do not mix hazardous chemicals or non-organic waste with organic material.': 'জৈব উপকরণের সঙ্গে বিপজ্জনক রাসায়নিক বা অজৈব বর্জ্য মেশাবেন না।',
    'Create Better Listings': 'আরও ভালো পণ্যের তালিকা তৈরি করুন',
    'A clear listing helps students assess the condition of an item and value.': 'স্পষ্ট তালিকা শিক্ষার্থীদের পণ্যের অবস্থা ও মূল্য বুঝতে সাহায্য করে।',
    'Use a simple and accurate material title.': 'উপকরণের সহজ ও সঠিক শিরোনাম দিন।',
    'Choose the correct product category.': 'পণ্যের সঠিক ক্যাটাগরি বেছে নিন।',
    'Mention the approximate weight or quantity.': 'আনুমানিক ওজন বা পরিমাণ উল্লেখ করুন।',
    'Describe whether the material is clean, sorted, mixed or damaged.': 'উপকরণ পরিষ্কার, বাছাই করা, মিশ্র নাকি ক্ষতিগ্রস্ত—তা লিখুন।',
    'Add clear photos when image upload is available.': 'ছবি আপলোডের সুবিধা থাকলে পরিষ্কার ছবি যুক্ত করুন।',
    'Choose pickup and delivery options accurately.': 'সংগ্রহ ও সরবরাহের বিকল্প সঠিকভাবে নির্বাচন করুন।',
    'Do not provide misleading information about material type, quantity or condition.': 'উপকরণের ধরন, পরিমাণ বা অবস্থা সম্পর্কে বিভ্রান্তিকর তথ্য দেবেন না।',
    'How to prepare': 'যেভাবে প্রস্তুত করবেন',
    'Avoid': 'এড়িয়ে চলুন',

    'Clean materials are easier to inspect and handle.': 'পরিষ্কার উপকরণ পরীক্ষা ও সামলানো সহজ।',
    'Correct sorting helps buyers identify useful materials.': 'সঠিকভাবে বাছাই করলে ক্রেতারা প্রয়োজনীয় উপকরণ সহজে শনাক্ত করতে পারেন।',
    'Reuse and recycling can reduce materials entering general waste.': 'পুনরায় ব্যবহার ও পুনর্ব্যবহার সাধারণ আবর্জনার পরিমাণ কমাতে পারে।',
    'Accurate listings can create better marketplace exchanges.': 'সঠিক তথ্যসমৃদ্ধ তালিকা মার্কেটপ্লেসে ভালো লেনদেনে সহায়তা করে।',
    'Recycle Tips': 'পুনর্ব্যবহারের পরামর্শ',

    'Search recycling tips...': 'পুনর্ব্যবহারের পরামর্শ খুঁজুন...',

    'No tips found': 'কোনো পরামর্শ পাওয়া যায়নি',
    'Try another search or category.': 'অন্য শব্দ বা ক্যাটাগরি দিয়ে খুঁজুন।',
    'Why does it matter?': 'এটি কেন গুরুত্বপূর্ণ?',

    'Reduce Single-Use Plastic': 'একবার ব্যবহারযোগ্য প্লাস্টিক কমান',
    'Choose reusable bottles, food containers and bags at Jagannath University.': 'জগন্নাথ বিশ্ববিদ্যালয়ে পুনর্ব্যবহারযোগ্য পানির বোতল, খাবারের পাত্র ও ব্যাগ ব্যবহার করুন।',
    'Carry a refillable water bottle to class.': 'ক্লাসে পুনরায় ভরা যায় এমন পানির বোতল নিন।',
    'Avoid disposable cups, cutlery and bags where possible.': 'সম্ভব হলে একবার ব্যবহারযোগ্য কাপ, চামচ ও ব্যাগ এড়িয়ে চলুন।',
    'Clean and separate recyclable bottles and wrappers.': 'পুনর্ব্যবহারযোগ্য বোতল ও মোড়ক পরিষ্কার করে আলাদা রাখুন।',
    'Keep classrooms and corridors free from plastic litter.': 'শ্রেণিকক্ষ ও করিডর প্লাস্টিক বর্জ্যমুক্ত রাখুন।',
    'Do not mix heavily contaminated plastics with clean recyclables.': 'অতিরিক্ত নোংরা প্লাস্টিক পরিষ্কার পুনর্ব্যবহারযোগ্য বর্জ্যের সঙ্গে মেশাবেন না।',
    'Reuse Paper and Cardboard': 'কাগজ ও কার্ডবোর্ড পুনর্ব্যবহার',
    'Keep recyclable paper and cardboard clean and dry to reduce campus waste.': 'ক্যাম্পাসের বর্জ্য কমাতে পুনর্ব্যবহারযোগ্য কাগজ ও কার্ডবোর্ড পরিষ্কার ও শুকনো রাখুন।',
    'Use digital notes and assignments when appropriate.': 'উপযুক্ত হলে ডিজিটাল নোট ও অ্যাসাইনমেন্ট ব্যবহার করুন।',
    'Print on both sides when possible.': 'সম্ভব হলে কাগজের উভয় পাশে প্রিন্ট করুন।',
    'Reuse blank notebook pages and clean boxes.': 'খাতার খালি পৃষ্ঠা ও পরিষ্কার বাক্স পুনরায় ব্যবহার করুন।',
    'Bundle clean paper separately from food waste.': 'পরিষ্কার কাগজ খাবারের বর্জ্য থেকে আলাদা করে রাখুন।',
    'Dispose of documents containing private information securely.': 'ব্যক্তিগত তথ্যসংবলিত কাগজ নিরাপদে ধ্বংস করুন।',
    'Separate Metal Safely': 'ধাতব বর্জ্য নিরাপদে আলাদা করুন',
    'Protect classmates and cleaning staff by sorting metal carefully.': 'ধাতব বর্জ্য সাবধানে আলাদা করে সহপাঠী ও পরিচ্ছন্নতাকর্মীদের সুরক্ষিত রাখুন।',
    'Separate aluminium, iron and steel if identifiable.': 'শনাক্ত করতে পারলে অ্যালুমিনিয়াম, লোহা ও ইস্পাত আলাদা করুন।',
    'Empty and clean metal containers.': 'ধাতব পাত্র খালি করে পরিষ্কার করুন।',
    'Cover sharp edges and store items safely.': 'ধারালো প্রান্ত ঢেকে নিরাপদে সংরক্ষণ করুন।',
    'Keep reusable items separate from damaged metal.': 'ব্যবহারযোগ্য পণ্য ক্ষতিগ্রস্ত ধাতু থেকে আলাদা রাখুন।',
    'Never leave exposed sharp metal in a classroom or walkway.': 'শ্রেণিকক্ষ বা চলাচলের পথে ধারালো ধাতু খোলা রাখবেন না।',
    'Handle Glass Responsibly': 'কাচ দায়িত্বশীলভাবে সামলান',
    'Reuse intact glass containers and protect fellow students from broken glass.': 'অক্ষত কাচের পাত্র পুনরায় ব্যবহার করুন এবং সহপাঠীদের ভাঙা কাচ থেকে সুরক্ষিত রাখুন।',
    'Empty and rinse reusable bottles and jars.': 'ব্যবহারযোগ্য বোতল ও জার খালি করে ধুয়ে নিন।',
    'Separate intact glass from broken pieces.': 'অক্ষত কাচ ভাঙা টুকরো থেকে আলাদা করুন।',
    'Use a sturdy container for safe disposal.': 'নিরাপদ নিষ্পত্তির জন্য মজবুত পাত্র ব্যবহার করুন।',
    'Inform cleaning staff of hazardous broken glass when needed.': 'প্রয়োজনে বিপজ্জনক ভাঙা কাচের বিষয়ে পরিচ্ছন্নতাকর্মীদের জানান।',
    'Never leave loose broken glass where someone may be injured.': 'আঘাত লাগতে পারে এমন স্থানে ভাঙা কাচ খোলা রাখবেন না।',
    'Manage Electronic Waste': 'ইলেকট্রনিক বর্জ্য ব্যবস্থাপনা',
    'Share working devices and accessories with fellow students; recycle damaged electronics responsibly.': 'সচল যন্ত্র ও আনুষঙ্গিক সামগ্রী সহপাঠীদের সঙ্গে ভাগ করুন; নষ্ট ইলেকট্রনিক সামগ্রী দায়িত্বশীলভাবে নিষ্পত্তি করুন।',
    'Reuse working chargers, calculators and headphones.': 'সচল চার্জার, ক্যালকুলেটর ও হেডফোন পুনরায় ব্যবহার করুন।',
    'Remove personal data before transferring a device.': 'অন্যকে দেওয়ার আগে ডিভাইসের ব্যক্তিগত তথ্য মুছে ফেলুন।',
    'Keep damaged batteries and electronics separate from ordinary waste.': 'নষ্ট ব্যাটারি ও ইলেকট্রনিক সামগ্রী সাধারণ বর্জ্য থেকে আলাদা রাখুন।',
    'Use an appropriate e-waste handler for damaged items.': 'ক্ষতিগ্রস্ত সামগ্রীর জন্য উপযুক্ত ই-বর্জ্য সংগ্রহকারী ব্যবহার করুন।',
    'Do not burn, crush or dismantle batteries.': 'ব্যাটারি পোড়াবেন, চূর্ণ করবেন বা খুলবেন না।',
    'Give Clothes and Bags a Second Life': 'পোশাক ও ব্যাগকে নতুন জীবন দিন',
    'Clean usable clothing, bags, shoes and accessories before passing them to fellow JnU students.': 'ব্যবহারযোগ্য পোশাক, ব্যাগ, জুতা ও অন্যান্য সামগ্রী জগন্নাথ বিশ্ববিদ্যালয়ের সহপাঠীদের দেওয়ার আগে পরিষ্কার করুন।',
    'Wash and dry items before sharing.': 'ভাগাভাগির আগে পণ্য ধুয়ে শুকিয়ে নিন।',
    'Repair minor damage when possible.': 'সম্ভব হলে ছোটখাটো ক্ষতি মেরামত করুন।',
    'Describe the actual condition in Wastealth.': 'Wastealth-এ পণ্যের প্রকৃত অবস্থা উল্লেখ করুন।',
    'Sell or lend usable items instead of discarding them.': 'ব্যবহারযোগ্য পণ্য ফেলে না দিয়ে বিক্রি বা ধার দিন।',
    'Do not offer contaminated or unsafe items.': 'দূষিত বা অনিরাপদ পণ্য দেবেন না।',
    'Reduce Food and Organic Waste': 'খাবার ও জৈব বর্জ্য কমান',
    'Take only the food you need and keep the JnU campus clean.': 'প্রয়োজন অনুযায়ী খাবার নিন এবং জগন্নাথ বিশ্ববিদ্যালয়ের ক্যাম্পাস পরিচ্ছন্ন রাখুন।',
    'Avoid unnecessary food waste.': 'অপ্রয়োজনীয় খাবারের অপচয় এড়িয়ে চলুন।',
    'Separate organic waste from plastic, metal and glass.': 'জৈব বর্জ্য প্লাস্টিক, ধাতু ও কাচ থেকে আলাদা রাখুন।',
    'Use appropriate waste containers.': 'উপযুক্ত বর্জ্য পাত্র ব্যবহার করুন।',
    'Compost only where suitable facilities exist.': 'উপযুক্ত ব্যবস্থা থাকলেই কম্পোস্ট তৈরি করুন।',
    'Never mix hazardous chemicals with organic waste.': 'জৈব বর্জ্যের সঙ্গে বিপজ্জনক রাসায়নিক মেশাবেন না।',
    'Create Honest Campus Listings': 'সঠিক তথ্যসহ ক্যাম্পাস তালিকা তৈরি করুন',
    'Accurate listings help fellow students find safe and useful products.': 'সঠিক তথ্যসহ তালিকা সহপাঠীদের নিরাপদ ও ব্যবহারযোগ্য পণ্য খুঁজতে সাহায্য করে।',
    'Use a clear title, actual photograph and correct category.': 'স্পষ্ট নাম, প্রকৃত ছবি ও সঠিক ক্যাটাগরি ব্যবহার করুন।',
    'Describe the actual condition, quantity and price.': 'প্রকৃত অবস্থা, পরিমাণ ও মূল্য লিখুন।',
    'Mention a safe and convenient pickup location.': 'নিরাপদ ও সুবিধাজনক সংগ্রহের স্থান লিখুন।',
    'For lending, specify a realistic maximum duration.': 'ধার দেওয়ার ক্ষেত্রে বাস্তবসম্মত সর্বোচ্চ সময়সীমা লিখুন।',
    'Never publish identity documents or misleading item details.': 'পরিচয়পত্র বা বিভ্রান্তিকর পণ্যের তথ্য প্রকাশ করবেন না।',
    'Share Books and Academic Supplies': 'বই ও শিক্ষা উপকরণ ভাগ করুন',
    'At the end of a semester, pass useful educational resources to junior students.': 'সেমিস্টার শেষে ব্যবহারযোগ্য শিক্ষা উপকরণ জুনিয়র শিক্ষার্থীদের কাছে পৌঁছে দিন।',
    'Sell or lend textbooks you no longer need.': 'অপ্রয়োজনীয় পাঠ্যবই বিক্রি বা ধার দিন।',
    'Share useful notes and academic supplies with permission.': 'অনুমতি সাপেক্ষে নোট ও শিক্ষা উপকরণ ভাগ করুন।',
    'Reuse unused notebook pages.': 'খাতার অব্যবহৃত পৃষ্ঠা পুনরায় ব্যবহার করুন।',
    'List calculators and drawing tools that classmates can use.': 'সহপাঠীদের কাজে লাগতে পারে এমন ক্যালকুলেটর ও ড্রয়িং সামগ্রী তালিকাভুক্ত করুন।',
    'Remove private information from papers before sharing.': 'ভাগ করার আগে কাগজ থেকে ব্যক্তিগত তথ্য সরিয়ে ফেলুন।',
    'Borrow Before Buying': 'কেনার আগে ধার নেওয়ার কথা ভাবুন',
    'For temporary needs, borrow from fellow JnU students through Lend/Borrow without payment or deposit.': 'সাময়িক প্রয়োজনের জন্য অর্থ বা জামানত ছাড়াই জগন্নাথ বিশ্ববিদ্যালয়ের সহপাঠীদের কাছ থেকে ধার নিন।',
    'Borrow textbooks, calculators, umbrellas or other useful items.': 'বই, ক্যালকুলেটর, ছাতা বা অন্যান্য প্রয়োজনীয় পণ্য ধার নিন।',
    'Agree on a suitable borrowing duration.': 'উপযুক্ত ধার নেওয়ার সময়সীমায় সম্মত হোন।',
    'Take care of borrowed items and return them on time.': 'ধার নেওয়া পণ্যের যত্ন নিন এবং সময়মতো ফেরত দিন।',
    'Confirm actual handover and return using the designated code.': 'নির্ধারিত কোড দিয়ে বাস্তব হস্তান্তর ও ফেরত নিশ্চিত করুন।',
    'Do not confirm receipt before physically receiving the item.': 'পণ্য হাতে পাওয়ার আগে গ্রহণ নিশ্চিত করবেন না।',
    'Green Campus, Greener Future.': 'পরিচ্ছন্ন ক্যাম্পাস, সবুজ ভবিষ্যৎ।',
    'Small habits by Jagannath University students can reduce waste and create a greener campus.': 'জগন্নাথ বিশ্ববিদ্যালয়ের শিক্ষার্থীদের ছোট ছোট অভ্যাস বর্জ্য কমিয়ে সবুজ ক্যাম্পাস গড়ে তুলতে পারে।',
    'Campus Recycling & Reuse Guides': 'ক্যাম্পাসে পুনর্ব্যবহারের নির্দেশিকা',
    'Our Campus. Our Responsibility.': 'আমাদের ক্যাম্পাস, আমাদের দায়িত্ব।',
    'Reuse, share and recycle responsibly to make Jagannath University cleaner and student life more affordable.': 'দায়িত্বশীল পুনর্ব্যবহার ও ভাগাভাগির মাধ্যমে জগন্নাথ বিশ্ববিদ্যালয় পরিচ্ছন্ন করুন এবং শিক্ষাজীবন সাশ্রয়ী করুন।',
    'Small habits help fellow students reuse useful resources safely and reduce unnecessary waste.': 'ছোট ছোট অভ্যাস সহপাঠীদের নিরাপদে সম্পদ পুনরায় ব্যবহার ও অপ্রয়োজনীয় বর্জ্য কমাতে সাহায্য করে।',
    'See how responsible reuse and sharing help the JnU student community.': 'দায়িত্বশীল পুনর্ব্যবহার ও ভাগাভাগি কীভাবে জগন্নাথ বিশ্ববিদ্যালয়ের শিক্ষার্থীদের সহায়তা করে জানুন।',
    'These are general tips for Jagannath University students, not official university disposal instructions. Use appropriate collection services for hazardous, chemical or electronic waste.': 'এগুলো জগন্নাথ বিশ্ববিদ্যালয়ের শিক্ষার্থীদের সাধারণ পরামর্শ; বিশ্ববিদ্যালয়ের আনুষ্ঠানিক বর্জ্য নিষ্পত্তির নির্দেশনা নয়। বিপজ্জনক, রাসায়নিক বা ই-বর্জ্যের জন্য উপযুক্ত সংগ্রহসেবা ব্যবহার করুন।',
  };

  static String _bnDigits(int number) => number.toString().replaceAllMapped(
      RegExp(r'[0-9]'), (match) => '০১২৩৪৫৬৭৮৯'[int.parse(match.group(0)!)],
    );

  static bool get _isBangla =>
      UiTranslations.translate('Recycle Tips') != 'Recycle Tips';

  static String _tr(String value) =>
      _isBangla ? (_bangla[value] ?? UiTranslations.translate(value)) : value;

  final TextEditingController _searchController = TextEditingController();

  String _selectedCategory = 'All';
  String _searchQuery = '';

  final List<String> _categories = const [
    'All',
    'Plastic',
    'Paper',
    'Metal',
    'Glass',
    'E-Waste',
    'Textile',
    'Organic',
  ];

  final List<_RecycleTip> _tips = const [
    _RecycleTip(
      title: 'Reduce Single-Use Plastic',
      category: 'Plastic',
      icon: Icons.local_drink_outlined,
      summary: 'Choose reusable bottles, food containers and bags at Jagannath University.',
      steps: [
        'Carry a refillable water bottle to class.',
        'Avoid disposable cups, cutlery and bags where possible.',
        'Clean and separate recyclable bottles and wrappers.',
        'Keep classrooms and corridors free from plastic litter.',
      ],
      avoid: 'Do not mix heavily contaminated plastics with clean recyclables.',
    ),
    _RecycleTip(
      title: 'Reuse Paper and Cardboard',
      category: 'Paper',
      icon: Icons.article_outlined,
      summary: 'Keep recyclable paper and cardboard clean and dry to reduce campus waste.',
      steps: [
        'Use digital notes and assignments when appropriate.',
        'Print on both sides when possible.',
        'Reuse blank notebook pages and clean boxes.',
        'Bundle clean paper separately from food waste.',
      ],
      avoid: 'Dispose of documents containing private information securely.',
    ),
    _RecycleTip(
      title: 'Separate Metal Safely',
      category: 'Metal',
      icon: Icons.build_outlined,
      summary: 'Protect classmates and cleaning staff by sorting metal carefully.',
      steps: [
        'Separate aluminium, iron and steel if identifiable.',
        'Empty and clean metal containers.',
        'Cover sharp edges and store items safely.',
        'Keep reusable items separate from damaged metal.',
      ],
      avoid: 'Never leave exposed sharp metal in a classroom or walkway.',
    ),
    _RecycleTip(
      title: 'Handle Glass Responsibly',
      category: 'Glass',
      icon: Icons.wine_bar_outlined,
      summary: 'Reuse intact glass containers and protect fellow students from broken glass.',
      steps: [
        'Empty and rinse reusable bottles and jars.',
        'Separate intact glass from broken pieces.',
        'Use a sturdy container for safe disposal.',
        'Inform cleaning staff of hazardous broken glass when needed.',
      ],
      avoid: 'Never leave loose broken glass where someone may be injured.',
    ),
    _RecycleTip(
      title: 'Manage Electronic Waste',
      category: 'E-Waste',
      icon: Icons.devices_other_outlined,
      summary: 'Share working devices and accessories with fellow students; recycle damaged electronics responsibly.',
      steps: [
        'Reuse working chargers, calculators and headphones.',
        'Remove personal data before transferring a device.',
        'Keep damaged batteries and electronics separate from ordinary waste.',
        'Use an appropriate e-waste handler for damaged items.',
      ],
      avoid: 'Do not burn, crush or dismantle batteries.',
    ),
    _RecycleTip(
      title: 'Give Clothes and Bags a Second Life',
      category: 'Textile',
      icon: Icons.checkroom_outlined,
      summary: 'Clean usable clothing, bags, shoes and accessories before passing them to fellow JnU students.',
      steps: [
        'Wash and dry items before sharing.',
        'Repair minor damage when possible.',
        'Describe the actual condition in Wastealth.',
        'Sell or lend usable items instead of discarding them.',
      ],
      avoid: 'Do not offer contaminated or unsafe items.',
    ),
    _RecycleTip(
      title: 'Reduce Food and Organic Waste',
      category: 'Organic',
      icon: Icons.eco_outlined,
      summary: 'Take only the food you need and keep the JnU campus clean.',
      steps: [
        'Avoid unnecessary food waste.',
        'Separate organic waste from plastic, metal and glass.',
        'Use appropriate waste containers.',
        'Compost only where suitable facilities exist.',
      ],
      avoid: 'Never mix hazardous chemicals with organic waste.',
    ),
    _RecycleTip(
      title: 'Create Honest Campus Listings',
      category: 'All',
      icon: Icons.storefront_outlined,
      summary: 'Accurate listings help fellow students find safe and useful products.',
      steps: [
        'Use a clear title, actual photograph and correct category.',
        'Describe the actual condition, quantity and price.',
        'Mention a safe and convenient pickup location.',
        'For lending, specify a realistic maximum duration.',
      ],
      avoid: 'Never publish identity documents or misleading item details.',
    ),
    _RecycleTip(
      title: 'Share Books and Academic Supplies',
      category: 'Paper',
      icon: Icons.article_outlined,
      summary: 'At the end of a semester, pass useful educational resources to junior students.',
      steps: [
        'Sell or lend textbooks you no longer need.',
        'Share useful notes and academic supplies with permission.',
        'Reuse unused notebook pages.',
        'List calculators and drawing tools that classmates can use.',
      ],
      avoid: 'Remove private information from papers before sharing.',
    ),
    _RecycleTip(
      title: 'Borrow Before Buying',
      category: 'All',
      icon: Icons.handshake_outlined,
      summary: 'For temporary needs, borrow from fellow JnU students through Lend/Borrow without payment or deposit.',
      steps: [
        'Borrow textbooks, calculators, umbrellas or other useful items.',
        'Agree on a suitable borrowing duration.',
        'Take care of borrowed items and return them on time.',
        'Confirm actual handover and return using the designated code.',
      ],
      avoid: 'Do not confirm receipt before physically receiving the item.',
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<_RecycleTip> get _filteredTips {
    return _tips.where((tip) {
      final matchesCategory = _selectedCategory == 'All'
          ? true
          : tip.category == _selectedCategory;

      final query = _searchQuery.trim().toLowerCase();

      final matchesSearch = query.isEmpty ||
          (tip.title.toLowerCase().contains(query) || _tr(tip.title).toLowerCase().contains(query)) ||
          (tip.category.toLowerCase().contains(query) || _tr(tip.category).toLowerCase().contains(query)) ||
          (tip.summary.toLowerCase().contains(query) || _tr(tip.summary).toLowerCase().contains(query));

      return matchesCategory && matchesSearch;
    }).toList();
  }

  BoxDecoration _floatingDecoration({
    Color? color,
    double radius = 22,
    bool shadow = true,
  }) {
    color ??= _surface;
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: _border),
      boxShadow: shadow
          ? const [
              BoxShadow(
                color: Color(0x18000000),
                blurRadius: 22,
                offset: Offset(0, 9),
              ),
            ]
          : null,
    );
  }

  void _openTip(_RecycleTip tip) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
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
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: _border,
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: _paleOlive,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: _border),
                    ),
                    child: Icon(
                      tip.icon,
                      size: 28,
                      color: _olive,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: _sand,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      tip.category == 'All'
                          ? _tr('Marketplace')
                          : _tr(tip.category),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: _deepOlive,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _tr(tip.title),
                    style: TextStyle(
                      fontSize: 22,
                      height: 1.25,
                      fontWeight: FontWeight.w700,
                      color: _deepOlive,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _tr(tip.summary),
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.55,
                      color: _mutedText,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    _tr('How to prepare'),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: _deepOlive,
                    ),
                  ),
                  const SizedBox(height: 13),
                  ...List.generate(tip.steps.length, (index) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 13),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _softOlive,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${index + 1}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: _deepOlive,
                              ),
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                _tr(tip.steps[index]),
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
                    );
                  }),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(15),
                    decoration: _floatingDecoration(
                      color: AppAppearance.color(0xFFF2DFD8),
                      radius: 19,
                      shadow: false,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                         Icon(
                          Icons.warning_amber_rounded,
                          size: 20,
                          color: AppAppearance.color(0xFF9A5A50),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _tr('Avoid'),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppAppearance.color(0xFF9A5A50),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _tr(tip.avoid),
                                style: TextStyle(
                                  fontSize: 11,
                                  height: 1.5,
                                  color: AppAppearance.color(0xFF805148),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: _floatingDecoration(
                      color: _paleOlive,
                      radius: 19,
                      shadow: false,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.lightbulb_outline_rounded,
                          size: 20,
                          color: _olive,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _tr('Small habits help fellow students reuse useful resources safely and reduce unnecessary waste.'),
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
          ),
        );
      },
    );
  }

  void _showWhyItMatters() {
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
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: _border,
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                   Icon(
                    Icons.public_rounded,
                    size: 36,
                    color: _olive,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _tr('Our Campus. Our Responsibility.'),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: _deepOlive,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _tr('Reuse, share and recycle responsibly to make Jagannath University cleaner and student life more affordable.'),
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.55,
                      color: _mutedText,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _impactRow(
                    Icons.cleaning_services_outlined,
                    'Clean materials are easier to inspect and handle.',
                  ),
                  _impactRow(
                    Icons.category_outlined,
                    'Correct sorting helps buyers identify useful materials.',
                  ),
                  _impactRow(
                    Icons.recycling_rounded,
                    'Reuse and recycling can reduce materials entering general waste.',
                  ),
                  _impactRow(
                    Icons.handshake_outlined,
                    'Accurate listings can create better marketplace exchanges.',
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    final tips = _filteredTips;

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(
            Icons.arrow_back_rounded,
            color: _deepOlive,
          ),
        ),
        title: Text(
          _tr('Recycle Tips'),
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
                borderRadius: BorderRadius.circular(30),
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
              child: Row(
                children: [
                  Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      color: _softOlive,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Icon(
                      Icons.recycling_rounded,
                      size: 34,
                      color: _olive,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _tr('Green Campus, Greener Future.'),
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: _deepOlive,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          _tr('Small habits by Jagannath University students can reduce waste and create a greener campus.'),
                          style: TextStyle(
                            fontSize: 11.5,
                            height: 1.5,
                            color: _mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              decoration: _floatingDecoration(radius: 18),
              child: TextField(
                controller: _searchController,
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
                decoration: InputDecoration(
                  hintText: _tr('Search recycling tips...'),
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
                          icon: Icon(
                            Icons.close_rounded,
                            size: 19,
                            color: _mutedText,
                          ),
                        )
                      : null,
                  filled: true,
                  fillColor: _surface,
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
            const SizedBox(height: 18),
            SizedBox(
              height: 39,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _categories.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final category = _categories[index];
                  final selected = _selectedCategory == category;

                  return ChoiceChip(
                    label: Text(_tr(category)),
                    selected: selected,
                    showCheckmark: false,
                    onSelected: (_) {
                      setState(() {
                        _selectedCategory = category;
                      });
                    },
                    backgroundColor: _surface,
                    selectedColor: _deepOlive,
                    side: BorderSide(
                      color: selected ? _deepOlive : _border,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                    ),
                    labelStyle: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: selected ? _surface : _mutedText,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 27),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _tr('Campus Recycling & Reuse Guides'),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: _deepOlive,
                    ),
                  ),
                ),
                Text(
                  _isBangla ? '${_bnDigits(tips.length)}টি পরামর্শ' : '${tips.length} tips',
                  style: TextStyle(
                    fontSize: 11,
                    color: _mutedText,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (tips.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 38,
                  horizontal: 20,
                ),
                decoration: _floatingDecoration(),
                child: Column(
                  children: [
                    Icon(
                      Icons.search_off_rounded,
                      size: 38,
                      color: _mutedText,
                    ),
                    SizedBox(height: 11),
                    Text(
                      _tr('No tips found'),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _deepOlive,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      _tr('Try another search or category.'),
                      style: TextStyle(
                        fontSize: 11,
                        color: _mutedText,
                      ),
                    ),
                  ],
                ),
              )
            else
              ...tips.map(
                (tip) => Padding(
                  padding: const EdgeInsets.only(bottom: 13),
                  child: _tipCard(tip),
                ),
              ),
            const SizedBox(height: 15),
            Material(
              color: _sand,
              borderRadius: BorderRadius.circular(23),
              child: InkWell(
                onTap: _showWhyItMatters,
                borderRadius: BorderRadius.circular(23),
                child: Container(
                  padding: const EdgeInsets.all(17),
                  decoration: _floatingDecoration(
                    color: _sand,
                    radius: 23,
                  ),
                  child: Row(
                    children: [
                      ContainerIcon(
                        icon: Icons.public_rounded,
                      ),
                      SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _tr('Why does it matter?'),
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: _deepOlive,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              _tr('See how responsible reuse and sharing help the JnU student community.'),
                              style: TextStyle(
                                fontSize: 10.5,
                                height: 1.4,
                                color: _mutedText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 19,
                        color: _olive,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 17),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(15),
              decoration: _floatingDecoration(
                color: _paleOlive,
                radius: 20,
                shadow: false,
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
                      _tr('These are general tips for Jagannath University students, not official university disposal instructions. Use appropriate collection services for hazardous, chemical or electronic waste.'),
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

  Widget _tipCard(_RecycleTip tip) {
    return Material(
      color: _surface,
      borderRadius: BorderRadius.circular(23),
      child: InkWell(
        onTap: () => _openTip(tip),
        borderRadius: BorderRadius.circular(23),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: _floatingDecoration(radius: 23),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: _softOlive,
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Icon(
                  tip.icon,
                  size: 24,
                  color: _olive,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _sand,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        tip.category == 'All'
                            ? _tr('Marketplace')
                            : _tr(tip.category),
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: _deepOlive,
                        ),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      _tr(tip.title),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: _deepOlive,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _tr(tip.summary),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        height: 1.45,
                        color: _mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 5),
              Padding(
                padding: EdgeInsets.only(top: 13),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: _olive,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _impactRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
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
          const SizedBox(width: 11),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Text(
                _tr(text),
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.45,
                  color: _text,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecycleTip {
  final String title;
  final String category;
  final IconData icon;
  final String summary;
  final List<String> steps;
  final String avoid;

  const _RecycleTip({
    required this.title,
    required this.category,
    required this.icon,
    required this.summary,
    required this.steps,
    required this.avoid,
  });
}

class ContainerIcon extends StatelessWidget {
  final IconData icon;

  const ContainerIcon({
    super.key,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return Container(
      width: 45,
      height: 45,
      decoration: BoxDecoration(
        color: AppAppearance.color(0xFFF8F2E8).withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Icon(
        icon,
        size: 22,
        color: AppAppearance.color(0xFF596047),
      ),
    );
  }
}
