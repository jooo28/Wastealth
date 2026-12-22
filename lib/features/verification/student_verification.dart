// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../../core/constants/app_appearance.dart';
import '../../core/release/online_mutation.dart';
import '../../core/localization/localized_text.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../services/student_proof_storage.dart';
import 'package:flutter/material.dart' hide Text, Icon;
import '../../services/google_auth_service.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/localization/app_language.dart';

String _t(String en, String bn) => AppLanguage.isBangla ? bn : en;

class StudentVerificationScreen extends StatefulWidget {
  const StudentVerificationScreen({super.key});
  @override
  State<StudentVerificationScreen> createState() => _StudentVerificationScreenState();
}

class _StudentVerificationScreenState extends State<StudentVerificationScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _id = TextEditingController();
  final _department = TextEditingController();
  final _batch = TextEditingController();
  final _session = TextEditingController();
  XFile? _photo;
  bool _busy = false;
  bool _consent = false;
  @override
  void dispose() {
    for (final c in [_name, _id, _department, _batch, _session]) { c.dispose(); }
    super.dispose();
  }
  void _message(String s) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  }
  Future<void> _submit(User user) async {
    if (_busy || !(_form.currentState?.validate() ?? false)) return;
    if (_photo == null || !_consent) {
      _message(_t('Add your ID card and consent first.', 'পরিচয়পত্র ও সম্মতি দিন।')); return;
    }
    setState(() => _busy = true);
    try {
      final bytes = await _photo!.readAsBytes();
      if (!mounted) return;
      if (bytes.length > 5 * 1024 * 1024 || bytes.length < 3 || bytes[0] != 255 || bytes[1] != 216 || bytes[2] != 255) {
        throw StateError('JPEG required');
      }
      final db = FirebaseFirestore.instance;
      final ref = db.collection('student_verifications').doc(user.uid);
      final nonce = db.collection('student_verifications').doc().id;
      OnlineMutation.requireAccount(user.uid, FirebaseAuth.instance.currentUser?.uid);
      // Capture the fields before the asynchronous upload. Do not retain proof
      // bytes locally or queue a verification write for a later session.
      final fields = <String, dynamic>{
        'studentName': _name.text.trim().replaceAll(RegExp(r'\s+'), ' '),
        'studentId': _id.text.trim().toUpperCase(),
        'department': _department.text.trim(),
        'batch': _batch.text.trim(),
        'session': _session.text.trim(),
      };
      final before = await ref.get(const GetOptions(source: Source.server));
      if (before.metadata.hasPendingWrites) throw StateError('Verification not confirmed');
      final status = before.data()?['status'];
      final until = before.data()?['validUntil'];
      if (before.exists && status != 'rejected' && status != 'revoked' &&
          !(status == 'approved' && until is Timestamp && !until.toDate().isAfter(DateTime.now()))) {
        throw StateError('Verification not eligible for resubmission');
      }
      OnlineMutation.requireAccount(user.uid, FirebaseAuth.instance.currentUser?.uid);
      final path = await StudentProofStorage.upload(user, nonce, bytes);
      await OnlineMutation.run(user.uid, (tx) async {
        final current = await tx.get(ref);
        if (current.exists != before.exists ||
            current.data()?['submissionId'] != before.data()?['submissionId'] ||
            current.data()?['status'] != status ||
            current.data()?['validUntil'] != until) {
          throw StateError('Verification changed');
        }
        tx.set(ref, {
          ...fields,
          'proofPath': path, 'submissionId': nonce, 'status': 'pending',
          'submittedAt': FieldValue.serverTimestamp(),
        });
      });
      _message(_t('Submitted for review.', 'যাচাইয়ের জন্য জমা হয়েছে।'));
    } catch (_) {
      _message(_t('Submission failed. Check the private upload service, JPEG size (5 MB), or upload limit.', 'জমা হয়নি। ব্যক্তিগত আপলোড সেবা, JPEG ছবির আকার (৫ এমবি) অথবা আপলোড সীমা যাচাই করুন।'));
    } finally { if (mounted) setState(() => _busy = false); }
  }
  Widget _field(TextEditingController c, String label, int max) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(controller: c, enabled: !_busy, maxLength: max,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), counterText: ''),
      validator: (v) => (v == null || v.trim().isEmpty) ? _t('Required', 'আবশ্যক')
          : c == _name && v.trim().length < 2 ? _t('Enter your full name as on the ID card.', 'পরিচয়পত্রে লেখা পূর্ণ নাম লিখুন।')
          : c == _id && !RegExp(r'^[A-Za-z0-9-]{1,40}$').hasMatch(v.trim()) ? _t('Use English letters, digits or hyphens.', 'ইংরেজি অক্ষর, সংখ্যা অথবা হাইফেন ব্যবহার করুন।') : null),
  );
  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(backgroundColor: AppAppearance.color(0xFFF3EBDD),
      appBar: AppBar(title: Text(_t('Student verification', 'শিক্ষার্থী যাচাই'))),
      body: user == null ? Center(child: Text(_t('Please sign in.', 'লগইন করুন।'))) : StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
        stream: FirebaseFirestore.instance.collection('student_verifications').doc(user.uid).snapshots(),
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text(_t('Unable to load verification.', 'যাচাই তথ্য লোড হয়নি।')));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final data = snap.data!.data();
          final status = data?['status'];
          final validUntil = data?['validUntil'];
          final approved = status == 'approved' && validUntil is Timestamp && validUntil.toDate().isAfter(DateTime.now());
          final locked = status == 'pending' || approved;
          return ListView(padding: const EdgeInsets.all(20), children: [
             Icon(Icons.verified_user_outlined, size: 56, color: AppAppearance.color(0xFF596047)),
            const SizedBox(height: 12),
            Text(_t('Jagannath University students only', 'শুধু জগন্নাথ বিশ্ববিদ্যালয়ের শিক্ষার্থীদের জন্য'), style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            if (status != null) Card(child: Padding(padding: const EdgeInsets.all(16), child: Text(approved ? _t('Approved', 'অনুমোদিত') : status == 'pending' ? _t('Pending manual review', 'পর্যালোচনার অপেক্ষায়') : _t('Not approved. Submit updated evidence.', 'অনুমোদিত নয়। নতুন প্রমাণ জমা দিন।')))),
            if (!locked && (status == 'rejected' || status == 'revoked') && data?['rejectionReason'] is String
                && (data!['rejectionReason'] as String).trim().isNotEmpty)
              Card(child: Padding(padding: const EdgeInsets.all(16), child: Text.raw(
                '${_t('Reviewer note', 'পর্যালোচকের মন্তব্য')}: ${(data['rejectionReason'] as String).trim()}'))),
            if (locked) ...[
              if (data?['studentName'] is String) Text.raw('${_t('Name submitted', 'জমা দেওয়া নাম')}: ${data?['studentName']}'),
              if (approved && data?['verifiedName'] is String) Text.raw('${_t('Verified name', 'যাচাইকৃত নাম')}: ${data?['verifiedName']}'),
              if (approved && data?['verifiedName'] == null) Text(_t('Ask the administrator to confirm your academic name.', 'একাডেমিক নাম নিশ্চিত করতে অ্যাডমিনকে জানান।')),
              Text('${_t('Student ID', 'শিক্ষার্থী আইডি')}: ${data?['studentId'] ?? ''}'),
              Text('${_t('Department', 'বিভাগ')}: ${data?['department'] ?? ''}'),
              Text('${_t('Batch', 'ব্যাচ')}: ${data?['batch'] ?? ''}'),
              Text('${_t('Session', 'সেশন')}: ${data?['session'] ?? ''}'),
            ] else Form(key: _form, child: Column(children: [
              _field(_name, _t('Full name (as on ID card)', 'পূর্ণ নাম (পরিচয়পত্র অনুযায়ী)'), 120),
              _field(_id, _t('Student ID', 'শিক্ষার্থী আইডি'), 40),
              _field(_department, _t('Department', 'বিভাগ'), 120),
              _field(_batch, _t('Batch', 'ব্যাচ'), 40),
              _field(_session, _t('Session (e.g. 2022–23)', 'সেশন (যেমন ২০২২–২৩)'), 40),
              OutlinedButton.icon(onPressed: _busy ? null : () async {
                try {
                  final file = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 2000);
                  if (file != null && mounted) setState(() => _photo = file);
                } catch (_) { _message(_t('Unable to select image.', 'ছবি নির্বাচন করা যায়নি।')); }
              }, icon: const Icon(Icons.badge_outlined), label: Text(_photo == null ? _t('Select front of student ID card (JPEG)', 'পরিচয়পত্রের সামনের ছবি নির্বাচন করুন (JPEG)') : _t('ID card selected — change', 'ছবি নির্বাচিত — পরিবর্তন করুন'))),
              CheckboxListTile(value: _consent, onChanged: _busy ? null : (v) => setState(() => _consent = v == true), title: Text(_t('I consent to private review of my student ID for marketplace eligibility.', 'মার্কেটপ্লেস ব্যবহারের যোগ্যতা যাচাইয়ের জন্য ব্যক্তিগতভাবে পরিচয়পত্র পর্যালোচনায় সম্মতি দিচ্ছি।'))),
              FilledButton(onPressed: _busy ? null : () => _submit(user), child: Text(_busy ? _t('Submitting…', 'জমা হচ্ছে…') : _t('Submit for verification', 'যাচাইয়ের জন্য জমা দিন'))),
            ])),
            const SizedBox(height: 16), Text(_t('Your ID evidence is not shown to other students. Cover guardian contact details; keep name, photo, university and student ID visible. Approval requires an authorized reviewer.', 'পরিচয়পত্র অন্য শিক্ষার্থীদের দেখানো হয় না। অভিভাবকের ফোন নম্বর ঢেকে দিন; নাম, ছবি, বিশ্ববিদ্যালয় ও শিক্ষার্থী আইডি দৃশ্যমান রাখুন। অনুমোদিত পর্যালোচকের যাচাই প্রয়োজন।')),
          ]);
        }));
  }
}

class StudentGate {
  static bool _checking = false;
  static Future<bool> authorize(BuildContext context) async {
    if (_checking) return false;
    _checking = true;
    var stage = 'verification-read';
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return false;
      final snap = await FirebaseFirestore.instance.collection('student_verifications').doc(user.uid).get(const GetOptions(source: Source.server));
      if (!context.mounted) return false;
      final verification = snap.data();
      final expiry = verification?['validUntil'];
      if (verification?['status'] != 'approved' || expiry is! Timestamp || !expiry.toDate().isAfter(DateTime.now())) {
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const StudentVerificationScreen()));
        return false;
      }
      stage = 'provider-check';
      final providers = user.providerData.map((p) => p.providerId).toSet();
      final password = providers.contains('password');
      if (!password && !providers.contains('google.com')) throw StateError('Unsupported provider');
      String enteredPassword = '';
      stage = 'confirmation-dialog';
      final confirmation = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
          title: Text(_t('Confirm your identity', 'পরিচয় নিশ্চিত করুন')),
          content: password ? TextField(onChanged: (value) => enteredPassword = value, obscureText: true, decoration: InputDecoration(labelText: _t('Account password', 'অ্যাকাউন্টের পাসওয়ার্ড'))) : Text(_t('Continue with your original Google account.', 'আপনার মূল গুগল অ্যাকাউন্ট দিয়ে নিশ্চিত করুন।')),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(_t('Cancel', 'বাতিল'))), FilledButton(onPressed: () => Navigator.pop(ctx, password ? enteredPassword : 'google'), child: Text(_t('Verify', 'যাচাই করুন')))],
        ));
      if (confirmation == null || !context.mounted) return false;
      if (FirebaseAuth.instance.currentUser?.uid != user.uid) {
        throw FirebaseAuthException(code: 'user-mismatch');
      }
      if (password) {
        stage = 'password-reauth';
        await user.reauthenticateWithCredential(EmailAuthProvider.credential(email: user.email!, password: confirmation));
      } else {
        stage = 'google-reauth';
        await GoogleAuthService.instance.reauthenticate(user);
      }
      stage = 'token-refresh';
      await user.getIdToken(true);
      return context.mounted && FirebaseAuth.instance.currentUser?.uid == user.uid;
    } on GoogleSignInException catch (error) {
      if (context.mounted) {
        _failure(context, stage, 'google-${error.code.name}');
      }
      return false;
    } on FirebaseException catch (error) {
      final code = RegExp(r'^[a-zA-Z0-9_-]{1,64}$').hasMatch(error.code)
          ? error.code : 'unknown-code';
      if (context.mounted) {
        _failure(context, stage, code);
      }
      return false;
    } catch (_) {
      if (context.mounted) {
        _failure(context, stage, 'unclassified');
      }
      return false;
    } finally { _checking = false; }
  }
  static void _failure(BuildContext context, String stage, String code) {
    if (!context.mounted) return;
    final hint = code == 'user-mismatch'
        ? _t('Select the Google account originally used to sign in.', 'লগইনের সময় ব্যবহৃত মূল গুগল অ্যাকাউন্টটি নির্বাচন করুন।')
        : _t('Identity confirmation failed. Please try again.', 'পরিচয় নিশ্চিত করা যায়নি। আবার চেষ্টা করুন।');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('$hint [$stage / $code]'),
      duration: const Duration(seconds: 8),
    ));
  }
}
