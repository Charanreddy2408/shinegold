import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/network/action_key.dart';
import '../../core/network/api_exception.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/farmer_app.dart';
import '../../data/models/store.dart';
import '../../shared/providers/repository_providers.dart';
import '../../shared/providers/store_data.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/utils/money.dart';
import '../../shared/utils/number_input.dart';
import '../../shared/utils/photo_picker.dart';
import '../../shared/utils/sent_photos.dart';
import '../../shared/widgets/app_background.dart';
import '../../shared/widgets/choice_grid.dart';
import '../../shared/widgets/farm_row.dart';
import '../../shared/widgets/photo_grid.dart';
import '../../shared/widgets/product_photo.dart';
import '../../shared/widgets/shine_toast.dart';
import '../../shared/widgets/step_form.dart';
import '../../shared/widgets/ux_components.dart';
import 'products_screen.dart';

/// Adds a product or changes one. The pack on top is the one farmers will see,
/// and it changes with every letter.
class ProductFormScreen extends ConsumerStatefulWidget {
  const ProductFormScreen({super.key, this.id});

  /// Null for a new one.
  final String? id;

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> {
  late final Product? _old =
      (ref.read(staffProductsProvider).data ?? const <Product>[])
          .where((product) => product.id == widget.id)
          .firstOrNull;
  late final _name = TextEditingController(text: _old?.name);
  late final _pack = TextEditingController(text: _old?.pack);
  late final _price = TextEditingController(
    text: _old == null ? '' : rupees(_old.price).replaceAll(RegExp('[₹,]'), ''),
  );
  late final _about = TextEditingController(text: _old?.about);
  late final _howToUse = TextEditingController(text: _old?.howToUse);
  late ProductCategory _category = _old?.category ?? ProductCategory.fertilizer;
  late bool _available = _old?.available ?? true;
  final _photos = <XFile>[];
  final _sent = SentPhotos();
  final _actionKey = newActionKey();
  bool _checked = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.id == null || _old != null) return;
    // The phone closed the app behind this page. Without the product this
    // would add a second one, so go back to the list.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.pushReplacement(AppRoutes.storeProducts);
    });
  }

  @override
  void dispose() {
    for (final field in [_name, _pack, _price, _about, _howToUse]) {
      field.dispose();
    }
    super.dispose();
  }

  static String? _typed(TextEditingController field) =>
      field.text.trim().isEmpty ? null : field.text.trim();

  ProductDraft _draft({String? photoUrl}) => ProductDraft(
        name: _name.text.trim(),
        category: _category,
        pack: _pack.text.trim(),
        price: paiseFrom(_price.text) ?? 0,
        available: _available,
        about: _typed(_about),
        howToUse: _typed(_howToUse),
        photoUrl: photoUrl,
      );

  Future<void> _addPhoto() async {
    final photo = await PhotoPicker.pick(context);
    if (photo != null && mounted) setState(() => _photos.add(photo));
  }

  int get _missing {
    final draft = _draft();
    return [draft.name.isEmpty, draft.pack.isEmpty, draft.price <= 0]
        .where((isMissing) => isMissing)
        .length;
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _checked = true);
    if (_missing > 0) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final photo = await _sent.send(
        ref.read(uploadServiceProvider),
        _photos,
        'product_photo',
      );
      final draft = _draft(photoUrl: photo.firstOrNull);
      await ref
          .read(storeProvider)
          .saveProduct(draft, id: _old?.id, actionKey: _actionKey);
      if (!mounted) return;
      showShineToast(context, context.l10n.savedName(draft.name));
      context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = formatApiError(e);
      });
    }
  }

  /// Gone at once, with a way back. Old bills keep the product.
  Future<void> _takeOut(Product product) async {
    final store = ref.read(storeProvider);
    final l10n = context.l10n;
    final messenger = Navigator.of(context).context;
    try {
      context.pop();
      await store.setInShop(product, inShop: false);
      if (!messenger.mounted) return;
      showShineToast(
        messenger,
        l10n.outOfShop(product.name),
        onUndo: () => unawaited(store.setInShop(product, inShop: true)),
      );
    } catch (e) {
      if (!messenger.mounted) return;
      showShineToast(
        messenger,
        l10n.notSavedBecause(formatApiError(e)),
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final old = _old;
    final draft = _draft();
    final seen = Product.fromJson({
      ...draft.toJson(),
      'id': old?.id ?? 'new',
      'photo_url': old?.photoUrl,
      if (draft.name.isEmpty) 'name': l10n.productName,
    });
    return Scaffold(
      body: AppBackground(
        header: PageHeader(
          title: old == null ? l10n.addProduct : old.name,
          leading: const BackButton(),
        ),
        child: IgnorePointer(
          ignoring: _busy,
          child: StepPage(
            children: [
              _sides(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.lg,
                  children: [
                    SizedBox(
                      height: 184,
                      child: _photos.isEmpty
                          ? ProductPhoto(
                              product: seen,
                              radius: AppSpacing.radiusLg,
                            )
                          : PhonePhoto(
                              file: _photos.first,
                              label: l10n.photo,
                              onRemove: () => setState(_photos.clear),
                            ),
                    ),
                    TextButton.icon(
                      onPressed: () => unawaited(_addPhoto()),
                      icon: const Icon(Icons.photo_camera_rounded),
                      label: Text(
                        old?.photoUrl == null && _photos.isEmpty
                            ? l10n.addPhotoTitle
                            : l10n.changePhoto,
                      ),
                    ),
                    TextField(
                      controller: _name,
                      maxLength: 120,
                      textCapitalization: TextCapitalization.words,
                      style: text.titleMedium,
                      decoration: InputDecoration(
                        labelText: l10n.productName,
                        counterText: '',
                        errorText: _checked && draft.name.isEmpty
                            ? l10n.enterProductName
                            : null,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    ChoiceGrid<ProductCategory>(
                      values: ProductCategory.values,
                      selected: _category,
                      nameOf: (category) => categoryName(l10n, category),
                      onSelected: (category) =>
                          setState(() => _category = category),
                    ),
                    TextField(
                      controller: _pack,
                      maxLength: 60,
                      decoration: InputDecoration(
                        labelText: l10n.packInput,
                        hintText: l10n.packHint,
                        counterText: '',
                        errorText: _checked && draft.pack.isEmpty
                            ? l10n.enterPack
                            : null,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    TextField(
                      controller: _price,
                      keyboardType: numberPad,
                      inputFormatters: [amountLetters],
                      style: text.titleLarge,
                      decoration: InputDecoration(
                        labelText: l10n.priceInput,
                        prefixText: '₹ ',
                        errorText: _checked && draft.price <= 0
                            ? l10n.enterAmount
                            : null,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    for (final (field, label) in [
                      (_about, l10n.aboutProduct),
                      (_howToUse, l10n.howToUse),
                    ])
                      TextField(
                        controller: field,
                        minLines: 2,
                        maxLines: 6,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          labelText: l10n.optionalField(label),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              RowGroup(
                children: [
                  SwitchListTile(
                    value: _available,
                    onChanged: (available) =>
                        setState(() => _available = available),
                    title: Text(l10n.inStock),
                    subtitle: Text(
                      _available ? l10n.inStockHelp : l10n.notAvailableNow,
                    ),
                  ),
                ],
              ),
              if (_error != null)
                _sides(
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.lg),
                    child: FriendlyErrorBanner(
                      message: _error!,
                      icon: Icons.error_outline_rounded,
                    ),
                  ),
                ),
              if (old != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: TextButton(
                    style:
                        TextButton.styleFrom(foregroundColor: AppColors.error),
                    onPressed: () => unawaited(_takeOut(old)),
                    child: Text(l10n.takeOutOfShop),
                  ),
                ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: StepAction(
        label: old == null ? l10n.addProduct : l10n.save,
        busy: _busy,
        missing: _checked ? _missing : 0,
        onPressed: () => unawaited(_save()),
      ),
    );
  }

  Widget _sides(Widget child) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: child,
      );
}
