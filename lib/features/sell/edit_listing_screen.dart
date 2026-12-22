// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../../core/constants/app_appearance.dart';
import '../../core/release/listing_edit_merge.dart';
import '../../core/release/online_mutation.dart';
import '../../core/localization/localized_text.dart';
import '../verification/student_verification.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/app_language.dart';

/// Editing preserves listing identity, seller ownership and order history.
class EditListingScreen extends StatefulWidget {
  final String listingId;
  const EditListingScreen({super.key, required this.listingId});
  @override
  State<EditListingScreen> createState() => _EditListingScreenState();
}

class _EditListingScreenState extends State<EditListingScreen> {
  String _text(String english, String bangla) => AppLanguage.isBangla ? bangla : english;

  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _quantity = TextEditingController();
  final _location = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  String? _error;
  Map<String, dynamic>? _original;
  late final String? _account;
  @override
  void initState() { super.initState(); _account = FirebaseAuth.instance.currentUser?.uid; _load(); }
  @override
  void dispose() {
    for (final c in [_title, _description, _price, _quantity, _location]) { c.dispose(); }
    super.dispose();
  }
  Future<void> _load() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('listings').doc(widget.listingId).get(const GetOptions(source: Source.server));
      if (!mounted) return;
      if (_account == null || FirebaseAuth.instance.currentUser?.uid != _account ||
          doc.metadata.hasPendingWrites || doc.metadata.isFromCache) {
        throw StateError('Account or listing is not confirmed.');
      }
      final data = doc.data();
      if (data == null) throw StateError('Listing not found.');
      if (data['sellerId'] != _account) {
        throw StateError('Only the seller can edit this listing.');
      }
      _original = Map<String, dynamic>.of(data);
      _title.text = (data['title'] ?? '').toString();
      _description.text = (data['description'] ?? '').toString();
      _price.text = ListingEditMerge.unitPrice(data).toString();
      _quantity.text = ListingEditMerge.stock(data).available.toString();
      _location.text = (data['location'] ?? '').toString();
    } catch (e) { _error = e is StateError ? e.message : 'Unable to load your listing.'; }
    if (mounted) setState(() => _loading = false);
  }
  Future<void> _save() async {
    if (!_form.currentState!.validate() || _saving) return;
    final price = double.parse(_price.text.trim());
    if (!price.isFinite || price <= 0 || price != price.roundToDouble()) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_text('Enter a whole-Taka unit price.', 'প্রতি এককের দাম পূর্ণ টাকায় লিখুন।'))));
      return;
    }
    final available = double.parse(_quantity.text.trim());
    if (available <= 0) return;
    final original = _original;
    final account = _account;
    if (original == null || account == null || !price.isFinite || !available.isFinite) return;
    final title = _title.text.trim(), description = _description.text.trim(), location = _location.text.trim();
    setState(() => _saving = true);
    try {
      if (!await StudentGate.authorize(context) || !mounted) return;
      await OnlineMutation.run(account, (transaction) async {
        final ref = FirebaseFirestore.instance.collection('listings').doc(widget.listingId);
        final data = await OnlineMutation.read(transaction, ref);
        if (data['sellerId'] != account) throw StateError('Listing unavailable or permission denied.');
        final merged = ListingEditMerge.merge(original: original, current: data,
          title: title, description: description, location: location, price: price, available: available);
        transaction.update(ref, {...merged, 'updatedAt': FieldValue.serverTimestamp()});
      });
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text( _text(e is StateError ? 'Could not save: ${e.message}' : 'Could not save your changes. Please try again.', 'পরিবর্তনগুলো সংরক্ষণ করা যায়নি।'))));
    } finally { if (mounted) setState(() => _saving = false); }
  }
  // Limits mirror the listing rules in firestore.rules.
  static const _maxTitle = 150, _maxDescription = 2000, _maxLocation = 200;
  Widget _field(TextEditingController controller, String label, {bool number = false, bool multiline = false}) {
    final max = controller == _title ? _maxTitle : controller == _description ? _maxDescription
        : controller == _location ? _maxLocation : null;
    return Padding(padding: const EdgeInsets.only(bottom: 14), child: TextFormField(
      controller: controller, enabled: !_saving, maxLines: multiline ? 3 : 1, maxLength: max,
      keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      validator: (value) {
        if (value == null || value.trim().isEmpty) return _text('$label is required', '${label.replaceFirst(" (৳)", "")} লিখুন।');
        if (number && (double.tryParse(value.trim()) == null || !double.parse(value.trim()).isFinite || double.parse(value.trim()) <= 0)) {
          return _text('$label must be greater than zero',
              controller == _price ? 'শূন্যের চেয়ে বেশি দাম লিখুন।' : 'শূন্যের চেয়ে বেশি পরিমাণ লিখুন।');
        }
        return null;
      },
    ));
  }
  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return Scaffold(
    backgroundColor: AppAppearance.color(0xFFF3EBDD),
    appBar: AppBar(title: Text(_text('Edit Listing', 'পণ্যের তথ্য সম্পাদনা করুন'))),
    body: _loading ? const Center(child: CircularProgressIndicator()) :
      _error != null ? Center(child: Text(_error!)) :
      Form(key: _form, child: ListView(padding: const EdgeInsets.all(20), children: [
        _field(_title, _text('Product name', 'পণ্যের নাম')), _field(_description, _text('Description', 'পণ্যের বিবরণ'), multiline: true),
        _field(_price, _text('Price per unit (৳)', 'প্রতি এককের দাম (৳)'), number: true),
        _field(_quantity, _text('Available quantity', 'অবশিষ্ট মজুতের পরিমাণ'), number: true),
        _field(_location, _text('Location', 'অবস্থান')),
        Text(_text('Quantity is the remaining stock. Previous orders are preserved.', 'এখন যতটুকু মজুত আছে, সেই পরিমাণ লিখুন। আগের অর্ডারগুলো সংরক্ষিত থাকবে।')),
        const SizedBox(height: 16),
        FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? _text('Saving…', 'সংরক্ষণ করা হচ্ছে…') : _text('Save changes', 'পরিবর্তন সংরক্ষণ করুন'))),
      ])),
  );
  }
}
