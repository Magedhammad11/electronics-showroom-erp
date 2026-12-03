import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../constants/app_constants.dart';
import '../../constants/permissions.dart';
import '../../localization/l10n.dart';
import '../../models/category.dart';
import '../../network/api_client.dart';
import '../../network/api_exception.dart';
import '../../providers/auth_provider.dart';
import '../../providers/lookup_providers.dart';
import '../../providers/repository_providers.dart';
import '../../shared/utils/image_pick.dart';
import '../../shared/widgets/app_page.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/dialogs.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/inputs.dart';
import '../../shared/widgets/paged_list_view.dart';
import '../../shared/widgets/status_chip.dart';

/// Categories: list / create / edit / delete / image upload.
class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  final _controller = PagedListController();
  String _search = '';
  String? _status;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _changed() {
    _controller.refresh();
    ref.invalidate(categoriesLookupProvider);
    ref.invalidate(allCategoriesProvider);
  }

  Future<void> _edit([Category? category]) async {
    final saved = await showDialog<bool>(context: context, builder: (_) => _CategoryDialog(category: category));
    if (saved == true) _changed();
  }

  Future<void> _delete(Category c) async {
    final l = context.l10n;
    final ok = await showConfirmDialog(
      context,
      title: l.deleteCategory,
      message: l.confirmDeleteNamed(c.name),
      destructive: true,
      confirmLabel: l.delete,
    );
    if (!ok) return;
    try {
      await ref.read(categoryRepositoryProvider).delete(c.id);
      if (mounted) showSuccessSnack(context, l.deletedSuccessfully);
      _changed();
    } catch (e) {
      if (mounted) await showApiError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final canManage = ref.watch(currentUserProvider)?.can(Permissions.categoriesManage) ?? false;
    final repo = ref.read(categoryRepositoryProvider);
    return AppPage(
      title: l.navCategories,
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: () => _edit(),
              icon: const Icon(Icons.add),
              label: Text(l.addCategory),
            )
          : null,
      body: Column(
        children: [
          FilterBar(
            children: [
              SizedBox(width: 320, child: SearchField(onChanged: (v) => setState(() => _search = v))),
              FilterDropdown<String>(
                label: l.status,
                value: _status,
                width: 160,
                items: {for (final s in RecordStatus.all) s: l.recordStatusLabel(s)},
                onChanged: (v) => setState(() => _status = v),
              ),
            ],
          ),
          Expanded(
            child: PagedListView<Category>(
              controller: _controller,
              filterKey: Object.hash(_search, _status),
              fetch: (page) => repo.list(page: page, search: _search, status: _status),
              itemBuilder: (context, c) => ContentWidth(
                maxWidth: 900,
                child: Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    leading: NetImage(url: c.imageUrl, size: 52, icon: Icons.category_outlined),
                    title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(l.productsCount(c.productsCount)),
                    onTap: canManage ? () => _edit(c) : null,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RecordStatusChip(status: c.status),
                        if (canManage)
                          IconButton(
                            tooltip: l.delete,
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _delete(c),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryDialog extends ConsumerStatefulWidget {
  const _CategoryDialog({this.category});

  final Category? category;

  @override
  ConsumerState<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends ConsumerState<_CategoryDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.category?.name);
  late bool _active = widget.category?.isActive ?? true;
  UploadFile? _image;
  bool _busy = false;
  ApiException? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !(_form.currentState?.validate() ?? false)) return;
    final l = context.l10n;
    setState(() {
      _busy = true;
      _error = null;
    });
    final repo = ref.read(categoryRepositoryProvider);
    final status = _active ? RecordStatus.active : RecordStatus.inactive;
    try {
      final saved = widget.category == null
          ? await repo.create(name: _name.text.trim(), status: status)
          : await repo.update(widget.category!.id, name: _name.text.trim(), status: status);
      if (_image != null) await repo.uploadImage(saved.id, _image!);
      if (!mounted) return;
      showSuccessSnack(context, l.savedSuccessfully);
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(widget.category == null ? l.addCategory : l.editCategory),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _image != null
                        ? Image.memory(_image!.bytes, width: 72, height: 72, fit: BoxFit.cover)
                        : NetImage(url: widget.category?.imageUrl, size: 72, icon: Icons.category_outlined),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final img = await pickImageFile(context);
                      if (img != null) setState(() => _image = img);
                    },
                    icon: const Icon(Icons.upload_outlined),
                    label: Text(l.chooseImage),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                autofocus: true,
                decoration: InputDecoration(labelText: l.name, errorText: _error?.fieldError('name')),
                validator: (v) => requiredValidator(context, v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.statusActive),
                value: _active,
                onChanged: (v) => setState(() => _active = v),
              ),
              if (_error != null && _error!.errors.isEmpty)
                Text(l.errorMessage(_error), style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancel)),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(l.save),
        ),
      ],
    );
  }
}
