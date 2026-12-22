// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../inventory/shared_inventory.dart';
import '../../core/release/pending_operation.dart';
import '../spaces/workspace_ui.dart';
import '../../core/widgets/app_preference_actions.dart';
import '../../core/constants/app_appearance.dart';
import '../../services/public_item_upload.dart';
import '../verification/student_verification.dart';
import '../../core/localization/ui_translations.dart';
import 'dart:async';
import '../campus_tools/sell_draft_store.dart';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';
import '../../core/release/write_shapes.dart';
import 'package:image_picker/image_picker.dart';

class SellScreen extends StatefulWidget {
  final VoidCallback? onBack;
  const SellScreen({super.key, this.onBack});

  @override
  State<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends State<SellScreen>
    with TickerProviderStateMixin {
  // ───────────────────────────────────────────────────────────────────────────
  // WASTE2WEALTH — WARM EARTH / MOYA-INSPIRED THEME
  // ───────────────────────────────────────────────────────────────────────────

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

  // ───────────────────────────────────────────────────────────────────────────
  // CLOUDINARY
  // ───────────────────────────────────────────────────────────────────────────


  // ───────────────────────────────────────────────────────────────────────────
  // CONTROLLERS
  // ───────────────────────────────────────────────────────────────────────────

  final TextEditingController titleController = TextEditingController();

  final TextEditingController descriptionController =
      TextEditingController();

  final TextEditingController quantityController = TextEditingController();

  final TextEditingController priceController = TextEditingController();

  final TextEditingController locationController = TextEditingController();

  final ImagePicker _imagePicker = ImagePicker();

  final List<XFile> _selectedImages = [];
  int _wizardRevision = 0;

  late final AnimationController _entranceController;
  late final AnimationController _floatController;

  // ───────────────────────────────────────────────────────────────────────────
  // FORM DATA
  // ───────────────────────────────────────────────────────────────────────────

  final List<String> categories = [
    'Plastic',
    'Paper',
    'Metal',
    'Glass',
    'E-Waste',
    'Textile',
    'Organic',
    'Industrial',
  ];

  final List<String> units = [
    'kg',
    'piece',
    'bag',
    'box',
    'ton',
  ];

  final List<String> conditions = [
    'Clean & Sorted',
    'Mixed',
    'Used',
    'Damaged',
    'Reusable',
  ];

  String? selectedCategory;
  String selectedUnit = 'kg';
  String? selectedCondition;

  bool pickupAvailable = true;
  bool deliveryAvailable = false;
  bool negotiable = false;
  bool _isPublishing = false;
  SellDraftStore? _draftStore;
  Map<String,dynamic>? _savedDraft;
  Timer? _draftTimer;
  bool _autoDraft=false, _draftReady=false, _draftBusy=false, _draftDirty=false;
  String? _draftUid;

  bool get _sameDraftUser {
    try { return _draftUid!=null && FirebaseAuth.instance.currentUser?.uid==_draftUid; } catch (_) { return false; }
  }
  Map<String,dynamic> _draftFields()=>{
    'title':titleController.text,'description':descriptionController.text,
    'quantity':quantityController.text,'price':priceController.text,
    'category':selectedCategory??'','unit':selectedUnit,'condition':selectedCondition??'',
    'pickup':pickupAvailable,'delivery':deliveryAvailable,'negotiable':negotiable,
  };
  Future<void> _initDraft() async {
    try { _draftUid=FirebaseAuth.instance.currentUser?.uid; } catch (_) { return; }
    if(_draftUid==null)return;
    _draftStore=SellDraftStore(_draftUid!);
    final data=await _draftStore!.load();
    if(mounted&&_sameDraftUser)setState((){_savedDraft=data;_draftReady=true;});
  }
  void _scheduleDraft() {
    if(!_autoDraft||_isPublishing||!_sameDraftUser)return;
    _draftDirty=true;
    _draftTimer?.cancel();
    _draftTimer=Timer(const Duration(milliseconds:450),()=>unawaited(_flushDraft()));
  }
  Future<void> _flushDraft() async {
    if(!_autoDraft||!_draftDirty||!_sameDraftUser)return;
    _draftDirty=false;
    final snapshot=_draftFields();
    final store=_draftStore;
    final ok=store!=null && await store.save(snapshot);
    if(mounted&&_sameDraftUser&&_autoDraft){
      if (ok) {
        setState(() => _savedDraft = snapshot);
      } else {
        setState(() => _autoDraft = false);
        _showMessage(workspaceText(context, 'Local draft could not be saved.', 'ডিভাইসে খসড়া সংরক্ষণ হয়নি।'));
      }
    }
  }
  Future<void> _deleteDraft() async {
    _draftTimer?.cancel();_draftDirty=false;
    if(mounted)setState((){_autoDraft=false;_draftBusy=true;});
    final store=_draftStore;
    final ok=store!=null && await store.clear();
    if(mounted)setState((){if(ok)_savedDraft=null;_draftBusy=false;});
    if(!ok&&mounted)_showMessage(workspaceText(context,'Local draft could not be removed.','ডিভাইসের খসড়া মোছা যায়নি।'));
  }
  void _restoreDraft() {
    final d=_savedDraft;if(d==null||!_sameDraftUser)return;
    // Only restore when form is empty; never silently overwrite active edits.
    if([titleController,descriptionController,quantityController,priceController,locationController].any((c)=>c.text.isNotEmpty)||_selectedImages.isNotEmpty){
      _showMessage(workspaceText(context,'Clear or finish the current form before restoring.','খসড়া ফেরাতে বর্তমান ফর্ম শেষ বা খালি করুন।'));return;
    }
    titleController.text=d['title'] as String? ?? '';
    descriptionController.text=d['description'] as String? ?? '';
    quantityController.text=d['quantity'] as String? ?? '';
    priceController.text=d['price'] as String? ?? '';
    setState((){
      selectedCategory=categories.contains(d['category'])?d['category'] as String:null;
      selectedUnit=units.contains(d['unit'])?d['unit'] as String:'kg';
      selectedCondition=conditions.contains(d['condition'])?d['condition'] as String:null;
      pickupAvailable=d['pickup']!=false;deliveryAvailable=d['delivery']==true;negotiable=d['negotiable']==true;
      _wizardRevision++;
    });
  }
  Widget _draftPanel()=>Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text.raw(workspaceText(context,'Local text draft','ডিভাইসে লেখার খসড়া'),style:Theme.of(context).textTheme.titleMedium),
    Text.raw(workspaceText(context,'Optional, unencrypted on this device. Do not enter private information. Photos and location are not saved. Drafts expire after 7 days when opened.','ঐচ্ছিক, এই ডিভাইসে এনক্রিপ্ট করা নয়। ব্যক্তিগত তথ্য লিখবেন না। ছবি ও অবস্থান রাখা হয় না। খোলার সময় ৭ দিনের পুরোনো খসড়া বাতিল হয়।')),
    if(_savedDraft!=null)Wrap(spacing:8,runSpacing:4,children:[
      OutlinedButton.icon(onPressed:_isPublishing||_draftBusy?null:_restoreDraft,icon:const Icon(Icons.restore),label:Text.raw(workspaceText(context,'Restore text','লেখা ফেরান'))),
      OutlinedButton.icon(onPressed:_isPublishing||_draftBusy?null:_deleteDraft,icon:const Icon(Icons.delete_outline),label:Text.raw(workspaceText(context,'Delete draft','খসড়া মুছুন'))),
    ]),
    SwitchListTile(contentPadding:EdgeInsets.zero,value:_autoDraft,onChanged:_isPublishing||_draftBusy||(_savedDraft!=null&&!_autoDraft&&titleController.text.isEmpty)?null:(v){setState(()=>_autoDraft=v);if(v){_scheduleDraft();}else{_draftTimer?.cancel();_draftDirty=false;}},title:Text.raw(workspaceText(context,'Auto-save text in this session','এই সেশনে লেখা নিজে সংরক্ষণ'))),
  ])));

  // ───────────────────────────────────────────────────────────────────────────
  // LIFECYCLE
  // ───────────────────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1650),
    );

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2700),
    );

    _entranceController.forward();

    _floatController.repeat(
      reverse: true,
    );
    for(final c in [titleController,descriptionController,quantityController,priceController]){c.addListener(_scheduleDraft);}
    unawaited(_initDraft());
  }

  @override
  void dispose() {
    _draftTimer?.cancel();
    // Capture fields before controllers are disposed; no network requests.
    if(_autoDraft&&_draftDirty&&_sameDraftUser){final store=_draftStore;if(store!=null)unawaited(store.save(_draftFields()));}
    titleController.dispose();
    descriptionController.dispose();
    quantityController.dispose();
    priceController.dispose();
    locationController.dispose();

    _entranceController.dispose();
    _floatController.dispose();

    super.dispose();
  }

  // ───────────────────────────────────────────────────────────────────────────
  // MESSAGE
  // ───────────────────────────────────────────────────────────────────────────

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(UiTranslations.translate(message)),
          backgroundColor: _deepOlive,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // IMAGE PICKER
  // ───────────────────────────────────────────────────────────────────────────

  Future<void> _addPhoto() async {
    if (_selectedImages.length >= 5) {
      _showMessage('You can add up to 5 photos.');
      return;
    }

    try {
      final List<XFile> pickedImages =
          await _imagePicker.pickMultiImage(
        imageQuality: 82,
        maxWidth: 1600,
        maxHeight: 1600,
      );

      if (pickedImages.isEmpty || !mounted) {
        return;
      }

      final int remainingSlots = 5 - _selectedImages.length;

      final List<XFile> imagesToAdd =
          pickedImages.take(remainingSlots).toList();

      setState(() {
        _selectedImages.addAll(imagesToAdd);
      });

      if (pickedImages.length > remainingSlots) {
        _showMessage(
          'Only 5 photos can be added to one listing.',
        );
      }
    } catch (_) {
      _showMessage(
        'Unable to open your gallery. Please try again.',
      );
    }
  }

  void _removePhoto(int index) {
    if (_isPublishing) return;

    setState(() {
      _selectedImages.removeAt(index);
    });
  }

  // ───────────────────────────────────────────────────────────────────────────
  // CLOUDINARY
  // ───────────────────────────────────────────────────────────────────────────

  Future<List<String>> _uploadSelectedImages(String account) async {
    final List<String> imageUrls = [];

    // Reject oversized selections before starting any network uploads.
    for (final image in _selectedImages) {
      if (await image.length() > 8 * 1024 * 1024) {
        throw StateError('Photo exceeds 8 MB');
      }
    }
    for (final XFile image in _selectedImages) {
      final String imageUrl =
          await PublicItemUpload.upload(image, account);

      imageUrls.add(imageUrl);
    }

    return imageUrls;
  }

  // ───────────────────────────────────────────────────────────────────────────
  // PUBLISH
  // ───────────────────────────────────────────────────────────────────────────

  Future<void> _publishListing() async {
    FocusScope.of(context).unfocus();

    if (_isPublishing) return;

    final String title = titleController.text.trim();
    final String description = descriptionController.text.trim();
    final String quantityText = quantityController.text.trim();
    final String priceText = priceController.text.trim();
    final String location = locationController.text.trim();

    if (title.isEmpty ||
        selectedCategory == null ||
        description.isEmpty ||
        quantityText.isEmpty ||
        priceText.isEmpty ||
        selectedCondition == null ||
        location.isEmpty) {
      _showMessage(
        'Please complete all required fields.',
      );
      return;
    }

    final double? quantity = double.tryParse(quantityText);
    final double? price = double.tryParse(priceText);

    if (quantity == null || !quantity.isFinite || quantity <= 0) {
      _showMessage(
        'Please enter a valid quantity.',
      );
      return;
    }

    if (price == null || !price.isFinite || price <= 0 || price != price.roundToDouble()) {
      _showMessage(
        'Please enter a valid price.',
      );
      return;
    }

    if (!pickupAvailable && !deliveryAvailable) {
      _showMessage(
        'Please select at least one collection option.',
      );
      return;
    }

    if (_selectedImages.isEmpty) {
      _showMessage(
        'Please add at least one material photo.',
      );
      return;
    }

    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage(
        'You must be logged in to publish a listing.',
      );
      return;
    }

    if (!await StudentGate.authorize(context) || !mounted) return;
    setState(() {
      _isPublishing = true;
    });

    try {
      final inventoryId = await SharedInventory.pick(context, 'listings');
      if (inventoryId == null || !mounted) {
        if (mounted) { setState(() => _isPublishing = false); }
        return;
      }
      String sellerName = user.displayName?.trim() ?? '';

      try {
        final DocumentSnapshot<Map<String, dynamic>> userDocument =
            await FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .get();

        final Map<String, dynamic>? userData = userDocument.data();

        if (userData != null) {
          final String firestoreName =
              (userData['fullName'] ?? '').toString().trim();

          if (firestoreName.isNotEmpty) {
            sellerName = firestoreName;
          }
        }
      } catch (_) {
        // Listing can still be created with Firebase Auth information.
      }

      if (sellerName.isEmpty) {
        sellerName = 'Wastealth User';
      }

      final List<String> imageUrls =
          await _uploadSelectedImages(user.uid);

      final DocumentReference<Map<String, dynamic>>
          listingReference =
          FirebaseFirestore.instance.collection('listings').doc(inventoryId);

      await SharedInventory.create(listingReference, WriteShapes.listingCreate(
        listingId: listingReference.id,
        sellerId: user.uid,
        sellerName: sellerName,
        title: title,
        category: selectedCategory ?? '',
        description: description,
        quantity: quantity,
        unit: selectedUnit,
        price: price,
        condition: selectedCondition ?? '',
        location: location,
        negotiable: negotiable,
        pickupAvailable: pickupAvailable,
        deliveryAvailable: deliveryAvailable,
        imageUrls: imageUrls,
        timestamp: FieldValue.serverTimestamp(),
      ));

      _draftTimer?.cancel(); _draftDirty=false; _autoDraft=false;
      if (_draftStore != null) {final cleared=await _draftStore!.clear();if(cleared)_savedDraft=null;}
      if (!mounted) return;

      setState(() {
        _isPublishing = false;
      });

      await _showSuccessDialog();

      if (!mounted) return;

      _clearForm();
    } on PreviousOperationCommitted {
      if (!mounted) return;
      setState(() => _isPublishing = false);
      _showMessage('An earlier listing was confirmed. Review My listings before publishing again.');
    } on PublicUploadException catch (e) {
      if (!mounted) return;
      setState(() => _isPublishing = false);
      _showMessage(e.message);
    } on FirebaseException catch (e) {
      if (!mounted) return;

      setState(() {
        _isPublishing = false;
      });

      if (e.code == 'permission-denied') {
        _showMessage(
          'This action is not permitted. Make sure your student verification is approved, then try again.',
        );
      } else if (e.code == 'unavailable') {
        _showMessage(
          'Firebase is temporarily unavailable. Check your internet connection.',
        );
      } else {
        _showMessage(
          'Unable to publish the listing.',
        );
      }
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isPublishing = false;
      });

      _showMessage(
        'Unable to publish the listing. Please try again.',
      );
    }
  }

  // ───────────────────────────────────────────────────────────────────────────
  // SUCCESS
  // ───────────────────────────────────────────────────────────────────────────

  Future<void> _showSuccessDialog() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 28,
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(
              24,
              30,
              24,
              24,
            ),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: _border,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x28000000),
                  blurRadius: 35,
                  offset: Offset(0, 16),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    color: _paleOlive,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    size: 39,
                    color: _olive,
                  ),
                ),
                const SizedBox(height: 20),
                 Text(
                  'Listing published',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                    color: _deepOlive,
                  ),
                ),
                const SizedBox(height: 9),
                 Text(
                  'Your item is now listed on the marketplace.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: _mutedText,
                  ),
                ),
                const SizedBox(height: 23),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _deepOlive,
                      foregroundColor: AppAppearance.color(0xFFF8F1E5),
                      elevation: 5,
                      shadowColor: Colors.black.withValues(
                        alpha: 0.18,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(17),
                      ),
                    ),
                    child: const Text(
                      'Done',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _clearForm() {
    titleController.clear();
    descriptionController.clear();
    quantityController.clear();
    priceController.clear();
    locationController.clear();

    setState(() {
      selectedCategory = null;
      selectedUnit = 'kg';
      selectedCondition = null;
      pickupAvailable = true;
      deliveryAvailable = false;
      negotiable = false;
      _selectedImages.clear();
      _wizardRevision++;
    });
  }

  // ───────────────────────────────────────────────────────────────────────────
  // ANIMATION HELPERS
  // ───────────────────────────────────────────────────────────────────────────

  Widget _reveal({
    required Widget child,
    required double begin,
    required double end,
    double offsetY = 24,
    double offsetX = 0,
  }) {
    final Animation<double> animation = CurvedAnimation(
      parent: _entranceController,
      curve: Interval(
        begin,
        end,
        curve: Curves.easeOutCubic,
      ),
    );

    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        return Opacity(
          opacity: animation.value,
          child: Transform.translate(
            offset: Offset(
              offsetX * (1 - animation.value),
              offsetY * (1 - animation.value),
            ),
            child: child,
          ),
        );
      },
    );
  }

  Widget _floating({
    required Widget child,
    double distance = 3,
  }) {
    return AnimatedBuilder(
      animation: _floatController,
      child: child,
      builder: (context, child) {
        final double movement =
            (_floatController.value - 0.5) * distance * 2;

        return Transform.translate(
          offset: Offset(0, movement),
          child: child,
        );
      },
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // BUILD
  // ───────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(title:Text.raw(workspaceText(context,'Create listing','পণ্য যোগ করুন')),actions:const [AppPreferenceActions()]),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            22,
            18,
            22,
            135,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _reveal(
                begin: 0.00,
                end: 0.18,
                offsetY: -14,
                child: _buildHeader(),
              ),
              const SizedBox(height: 22),

              _reveal(
                begin: 0.07,
                end: 0.27,
                offsetY: 28,
                child: _floating(
                  distance: 3,
                  child: _buildIntroCard(),
                ),
              ),

              const SizedBox(height: 30),

              if(_draftReady&&_sameDraftUser) _draftPanel(),
              WorkspaceForm(
                key: ValueKey('sell-flow-$_wizardRevision'), busy: _isPublishing,
                canAdvance: (step) {
                  final quantity=double.tryParse(quantityController.text.trim());
                  final price=double.tryParse(priceController.text.trim());
                  return switch(step) {
                    0 => _selectedImages.isNotEmpty,
                    1 => titleController.text.trim().isNotEmpty && selectedCategory != null && descriptionController.text.trim().isNotEmpty,
                    2 => quantity != null && quantity.isFinite && quantity > 0 && price != null && price.isFinite && price > 0 && price == price.roundToDouble(),
                    3 => selectedCondition != null,
                    4 => locationController.text.trim().isNotEmpty && (pickupAvailable || deliveryAvailable),
                    _ => true,
                  };
                },
                sections: [
                  (('Show the item','পণ্যের ছবি'),Icons.camera_alt_outlined,[_buildPhotoSection()]),
                  (('Item details','পণ্যের বিস্তারিত'),Icons.description_outlined,[

                    _buildLabel('Item title *'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: titleController,
                      enabled: !_isPublishing,
                      maxLength: 150,
                      textCapitalization:
                          TextCapitalization.sentences,
                      decoration: _inputDecoration(
                        hintText: UiTranslations.translate('e.g. Clean PET Plastic Bottles'),
                        icon: Icons.inventory_2_outlined,
                      ),
                    ),
                    const SizedBox(height: 19),
                    _buildLabel('Category *'),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      key: ValueKey(
                        'category-${selectedCategory ?? 'empty'}',
                      ),
                      initialValue: selectedCategory,
                      isExpanded: true,
                      decoration: _inputDecoration(
                        hintText: UiTranslations.translate('Select material category'),
                        icon: Icons.grid_view_rounded,
                      ),
                      icon: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: _mutedText,
                      ),
                      dropdownColor: _surface,
                      items: categories.map(
                        (category) {
                          return DropdownMenuItem<String>(
                            value: category,
                            child: Text(UiTranslations.translate(category)),
                          );
                        },
                      ).toList(),
                      onChanged: _isPublishing
                          ? null
                          : (value) {
                              setState(() {
                                selectedCategory = value; _scheduleDraft();
                              });
                            },
                    ),
                    const SizedBox(height: 19),
                    _buildLabel('Description *'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: descriptionController,
                      enabled: !_isPublishing,
                      maxLines: 5,
                      maxLength: 300,
                      textCapitalization:
                          TextCapitalization.sentences,
                      decoration: _inputDecoration(
                        hintText:
                            UiTranslations.translate('Describe the item, condition, defects and useful details...'),
                        icon: Icons.notes_rounded,
                        alignIconTop: true,
                      ),
                    ),
                  ]),
                  (('Quantity and value','পরিমাণ ও মূল্য'),Icons.payments_outlined,[


                    _buildLabel('Quantity *'),
                    const SizedBox(height: 8),
                    TextField(controller: quantityController,enabled: !_isPublishing,keyboardType: const TextInputType.numberWithOptions(decimal:true),decoration:_inputDecoration(hintText:UiTranslations.digits('0'),icon:Icons.scale_outlined)),
                    const SizedBox(height: 12),
                    _buildLabel('Unit'),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(key:ValueKey('unit-$selectedUnit'),initialValue:selectedUnit,isExpanded:true,decoration:_simpleInputDecoration(),dropdownColor:_surface,items:units.map((unit)=>DropdownMenuItem<String>(value:unit,child:Text(UiTranslations.translate(unit)))).toList(),onChanged:_isPublishing?null:(value){if(value!=null){setState(()=>selectedUnit=value);_scheduleDraft();}}),
                    const SizedBox(height: 19),
                    _buildLabel('Price per unit *'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: priceController,
                      enabled: !_isPublishing,
                      keyboardType:
                          const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: _inputDecoration(
                        hintText: UiTranslations.translate('Enter price for 1 unit'),
                        icon: Icons.payments_outlined,
                        prefixText: '৳ ',
                      ),
                    ),
                    const SizedBox(height: 13),
                    _buildOptionTile(
                      icon: Icons.handshake_outlined,
                      title: 'Price negotiable',
                      subtitle:
                          'Let buyers discuss the listed price.',
                      value: negotiable,
                      onChanged: _isPublishing
                          ? (_) {}
                          : (value) {
                              setState(() {
                                negotiable = value; _scheduleDraft();
                              });
                            },
                    ),
                  ]),
                  (('Condition','পণ্যের অবস্থা'),Icons.fact_check_outlined,[_buildConditionSelector()]),
                  (('Exchange details','হস্তান্তরের তথ্য'),Icons.place_outlined,[

                    _buildLabel('Location *'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: locationController,
                      enabled: !_isPublishing,
                      maxLength: 200,
                      textCapitalization: TextCapitalization.words,
                      decoration: _inputDecoration(
                        hintText: UiTranslations.translate('e.g. Dhanmondi, Dhaka'),
                        icon: Icons.location_on_outlined,
                      ),
                    ),
                    const SizedBox(height: 19),
                    _buildLabel('Collection options'),
                    const SizedBox(height: 10),
                    _buildOptionTile(
                      icon: Icons.storefront_outlined,
                      title: 'Buyer pickup',
                      subtitle:
                          'Buyer collects from your location.',
                      value: pickupAvailable,
                      onChanged: _isPublishing
                          ? (_) {}
                          : (value) {
                              setState(() {
                                pickupAvailable = value; _scheduleDraft();
                              });
                            },
                    ),
                    const SizedBox(height: 10),
                    _buildOptionTile(
                      icon: Icons.local_shipping_outlined,
                      title: 'Delivery available',
                      subtitle:
                          'You can arrange delivery to the buyer.',
                      value: deliveryAvailable,
                      onChanged: _isPublishing
                          ? (_) {}
                          : (value) {
                              setState(() {
                                deliveryAvailable = value; _scheduleDraft();
                              });
                            },
                    ),
                  ]),
                  (('Review and publish','যাচাই ও প্রকাশ'),Icons.check_circle_outline,[
                    WorkspaceReview(fields:[(('Item title','পণ্যের নাম'),titleController),(('Description','বিবরণ'),descriptionController),(('Quantity','পরিমাণ'),quantityController),(('Price per unit','প্রতি ইউনিটের মূল্য'),priceController),(('Location','অবস্থান'),locationController)]),
                    WorkspaceFact(label:workspaceText(context,'Category','ক্যাটাগরি'),value:UiTranslations.translate(selectedCategory??'')),
                    WorkspaceFact(label:workspaceText(context,'Unit','একক'),value:UiTranslations.translate(selectedUnit)),
                    WorkspaceFact(label:workspaceText(context,'Condition','অবস্থা'),value:UiTranslations.translate(selectedCondition??'')),
                    WorkspaceFact(label:workspaceText(context,'Photos','ছবি'),value:'${_selectedImages.length}'),
                    WorkspaceFact(label:workspaceText(context,'Collection','হস্তান্তর'),value:[if(pickupAvailable)workspaceText(context,'Pickup','সরাসরি সংগ্রহ'),if(deliveryAvailable)workspaceText(context,'Delivery','ডেলিভারি')].join(' / ')),
                    _buildTipCard(), const SizedBox(height:12), _buildPublishButton(),
                  ]),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // HEADER
  // ───────────────────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
          if (widget.onBack != null || Navigator.of(context).canPop())
            BackButton(color: _deepOlive, onPressed: widget.onBack),
         Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CREATE LISTING',
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 2.2,
                  fontWeight: FontWeight.w700,
                  color: _olive,
                ),
              ),
              SizedBox(height: 7),
              Text(
                'Sell your item',
                style: TextStyle(
                  fontSize: 29,
                  height: 1.05,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.6,
                  color: _deepOlive,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Turn unused resources into new value.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: _mutedText,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        _floating(
          distance: 2.5,
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: _paleOlive,
              borderRadius: BorderRadius.circular(19),
              border: Border.all(
                color: _border,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x16000000),
                  blurRadius: 17,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Icon(
              Icons.add_business_rounded,
              color: _deepOlive,
              size: 27,
            ),
          ),
        ),
      ],
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // INTRO CARD
  // ───────────────────────────────────────────────────────────────────────────

  Widget _buildIntroCard() {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(
        minHeight: 145,
      ),
      decoration: BoxDecoration(
        color: _deepOlive,
        borderRadius: BorderRadius.circular(29),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 27,
            offset: Offset(0, 13),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -35,
            top: -50,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                color: _softOlive.withValues(
                  alpha: 0.11,
                ),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: 12,
            bottom: -31,
            child: Transform.rotate(
              angle: -0.18,
              child: Icon(
                Icons.energy_savings_leaf_outlined,
                size: 115,
                color: _sand.withValues(
                  alpha: 0.10,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(21),
            child: Row(
              children: [
                Container(
                  width: 57,
                  height: 57,
                  decoration: BoxDecoration(
                    color: _sand,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.recycling_rounded,
                    color: _deepOlive,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 16),
                 Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Give your items a second life',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w600,
                          color: AppAppearance.color(0xFFF5EEDF),
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Add clear details so the right buyer can discover your material.',
                        style: TextStyle(
                          fontSize: 11.5,
                          height: 1.5,
                          color: AppAppearance.color(0xFFCEC8B8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // SECTION HEADING
  // ───────────────────────────────────────────────────────────────────────────

  Widget _buildPhotoSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(
          color: _border,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x15000000),
            blurRadius: 21,
            offset: Offset(0, 9),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: MediaQuery.textScalerOf(context).scale(12)>15?180:130,
            child: ListView.separated(
              physics: const BouncingScrollPhysics(),
              scrollDirection: Axis.horizontal,
              itemCount: _selectedImages.length + 1,
              separatorBuilder: (_, _) {
                return const SizedBox(width: 11);
              },
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _buildAddPhotoButton();
                }

                final XFile image =
                    _selectedImages[index - 1];

                return TweenAnimationBuilder<double>(
                  key: ValueKey(image.path),
                  tween: Tween<double>(
                    begin: 0,
                    end: 1,
                  ),
                  duration: const Duration(
                    milliseconds: 360,
                  ),
                  curve: Curves.easeOutBack,
                  builder: (context, value, child) {
                    final double safeValue =
                        value.clamp(0.0, 1.0);

                    return Opacity(
                      opacity: safeValue,
                      child: Transform.scale(
                        scale: 0.90 + (0.10 * safeValue),
                        child: child,
                      ),
                    );
                  },
                  child: Stack(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x1D000000),
                              blurRadius: 13,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          // On the web image_picker returns a blob: URL path;
                          // dart:io File/Image.file are unavailable there.
                          child: kIsWeb
                              ? Image.network(
                                  image.path,
                                  width: 122,
                                  height: 128,
                                  fit: BoxFit.cover,
                                )
                              : Image.file(
                                  File(image.path),
                                  width: 122,
                                  height: 128,
                                  fit: BoxFit.cover,
                                ),
                        ),
                      ),
                      Positioned(
                        left: 7,
                        bottom: 7,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _deepOlive.withValues(
                              alpha: 0.83,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            index == 1 ? 'Cover' : '$index',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: AppAppearance.color(0xFFF8F1E5),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 7,
                        right: 7,
                        child: Material(
                          color: _deepOlive.withValues(
                            alpha: 0.84,
                          ),
                          shape: const CircleBorder(),
                          child: InkWell(
                            onTap: _isPublishing
                                ? null
                                : () {
                                    _removePhoto(index - 1);
                                  },
                            customBorder: const CircleBorder(),
                            child: SizedBox(
                              width: 29,
                              height: 29,
                              child: Icon(
                                Icons.close_rounded,
                                size: 17,
                                color: AppAppearance.color(0xFFF8F1E5),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
               Icon(
                Icons.info_outline_rounded,
                size: 15,
                color: _mutedText,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _selectedImages.isEmpty
                      ? 'At least one photo is required. Add up to 5.'
                      : "${UiTranslations.translate('Photos ready to upload:')} ${_selectedImages.length}",
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.35,
                    color: _mutedText,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAddPhotoButton() {
    return Material(
      color: _paleOlive,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: _isPublishing ? null : _addPhoto,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: 122,
          height: 128,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _border,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _floating(
                distance: 2,
                child: Container(
                  width: 47,
                  height: 47,
                  decoration: BoxDecoration(
                    color: _deepOlive,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x22000000),
                        blurRadius: 10,
                        offset: Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.add_photo_alternate_outlined,
                    color: AppAppearance.color(0xFFF5EEDF),
                    size: 23,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _selectedImages.isEmpty
                    ? 'Add photos'
                    : 'Add more',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _deepOlive,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${_selectedImages.length}/5',
                style: TextStyle(
                  fontSize: 10,
                  color: _mutedText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // CONDITION
  // ───────────────────────────────────────────────────────────────────────────

  Widget _buildConditionSelector() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(
          color: _border,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x15000000),
            blurRadius: 21,
            offset: Offset(0, 9),
          ),
        ],
      ),
      child: Wrap(
        spacing: 9,
        runSpacing: 9,
        children: conditions.map(
          (condition) {
            final bool selected =
                selectedCondition == condition;

            return ChoiceChip(
              label: Text(UiTranslations.translate(condition)),
              selected: selected,
              onSelected: _isPublishing
                  ? null
                  : (_) {
                      setState(() {
                        selectedCondition = condition; _scheduleDraft();
                      });
                    },
              showCheckmark: true,
              checkmarkColor: AppAppearance.color(0xFFF8F1E5),
              selectedColor: _deepOlive,
              backgroundColor: _background,
              side: BorderSide(
                color: selected ? _deepOlive : _border,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
              labelStyle: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: selected
                    ? AppAppearance.color(0xFFF8F1E5)
                    : _deepOlive,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 7,
                vertical: 7,
              ),
            );
          },
        ).toList(),
      ),
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // OPTION TILE
  // ───────────────────────────────────────────────────────────────────────────

  Widget _buildOptionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.fromLTRB(
        13,
        10,
        7,
        10,
      ),
      decoration: BoxDecoration(
        color: value ? _paleOlive : _background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: value ? _softOlive : _border,
        ),
      ),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: value ? _deepOlive : _surface,
              borderRadius: BorderRadius.circular(13),
              boxShadow: value
                  ? const [
                      BoxShadow(
                        color: Color(0x1C000000),
                        blurRadius: 9,
                        offset: Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Icon(
              icon,
              size: 20,
              color: value
                  ? AppAppearance.color(0xFFF5EEDF)
                  : _olive,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  UiTranslations.translate(title),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _deepOlive,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  UiTranslations.translate(subtitle),
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.35,
                    color: _mutedText,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppAppearance.color(0xFFF8F1E5),
            activeTrackColor: _olive,
            inactiveThumbColor: _surface,
            inactiveTrackColor: _surfaceDark,
          ),
        ],
      ),
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // TIP
  // ───────────────────────────────────────────────────────────────────────────

  Widget _buildTipCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: _sand,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(
          color: AppAppearance.color(0xFFD9C7AA),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 16,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.lightbulb_outline_rounded,
            color: AppAppearance.color(0xFF79623A),
            size: 25,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Use clear photos, disclose defects and set a fair student-friendly price.',
              style: TextStyle(
                fontSize: 11.5,
                height: 1.5,
                color: AppAppearance.color(0xFF655D4C),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // PUBLISH BUTTON
  // ───────────────────────────────────────────────────────────────────────────

  Widget _buildPublishButton() => FilledButton.icon(
    onPressed:_isPublishing?null:_publishListing,
    icon:_isPublishing?const SizedBox(width:20,height:20,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.arrow_upward_rounded),
    label:Text.raw(workspaceText(context,_isPublishing?'Publishing…':'Publish to Marketplace',_isPublishing?'প্রকাশ হচ্ছে…':'মার্কেটপ্লেসে প্রকাশ করুন')),
  );

  Widget _buildLabel(String label) {
    return Text(
      UiTranslations.translate(label),
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: _deepOlive,
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hintText,
    required IconData icon,
    Widget? suffixIcon,
    String? prefixText,
    bool alignIconTop = false,
  }) {
    return InputDecoration(
      hintText: UiTranslations.translate(hintText),
      prefixText: prefixText,
      prefixStyle: TextStyle(
        color: _deepOlive,
        fontWeight: FontWeight.w700,
      ),
      hintStyle: TextStyle(
        color: AppAppearance.color(0xFF9B978C),
        fontSize: 12.5,
      ),
      prefixIcon: Padding(
        padding: EdgeInsets.only(
          bottom: alignIconTop ? 70 : 0,
        ),
        child: Icon(
          icon,
          color: _mutedText,
          size: 21,
        ),
      ),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: _background,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 17,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: BorderSide(
          color: _border,
        ),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: BorderSide(
          color: _border,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: BorderSide(
          color: _olive,
          width: 1.3,
        ),
      ),
    );
  }

  InputDecoration _simpleInputDecoration() {
    return InputDecoration(
      filled: true,
      fillColor: _background,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 17,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: BorderSide(
          color: _border,
        ),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: BorderSide(
          color: _border,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: BorderSide(
          color: _olive,
          width: 1.3,
        ),
      ),
    );
  }
}