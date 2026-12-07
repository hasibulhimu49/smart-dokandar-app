import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'basics.dart';
import 'inputs.dart';

/// Searchable list in a bottom sheet. Returns the chosen item, or the item
/// produced by [onCreate] when the user adds a new one.
Future<T?> showPickerSheet<T>(
  BuildContext context, {
  required String title,
  required String searchHint,
  required List<T> items,
  required String Function(T) nameOf,
  String Function(T)? subtitleOf,
  Widget Function(T)? trailingOf,
  String? createLabel,
  Future<T?> Function(BuildContext)? onCreate,
  String emptyMessage = 'কিছু পাওয়া যায়নি',
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _PickerSheet<T>(
      title: title,
      searchHint: searchHint,
      items: items,
      nameOf: nameOf,
      subtitleOf: subtitleOf,
      trailingOf: trailingOf,
      createLabel: createLabel,
      onCreate: onCreate,
      emptyMessage: emptyMessage,
    ),
  );
}

class _PickerSheet<T> extends StatefulWidget {
  const _PickerSheet({
    required this.title,
    required this.searchHint,
    required this.items,
    required this.nameOf,
    required this.emptyMessage,
    this.subtitleOf,
    this.trailingOf,
    this.createLabel,
    this.onCreate,
  });

  final String title;
  final String searchHint;
  final List<T> items;
  final String Function(T) nameOf;
  final String Function(T)? subtitleOf;
  final Widget Function(T)? trailingOf;
  final String? createLabel;
  final Future<T?> Function(BuildContext)? onCreate;
  final String emptyMessage;

  @override
  State<_PickerSheet<T>> createState() => _PickerSheetState<T>();
}

class _PickerSheetState<T> extends State<_PickerSheet<T>> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final shown = widget.items.where((e) {
      if (q.isEmpty) return true;
      final sub = widget.subtitleOf?.call(e) ?? '';
      return widget.nameOf(e).toLowerCase().contains(q) ||
          sub.toLowerCase().contains(q);
    }).toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.72,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 8, 6),
              child: Row(
                children: [
                  Expanded(child: Text(widget.title, style: AppText.title)),
                  IconButton(
                    tooltip: 'বন্ধ করুন',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: SearchField(
                hint: widget.searchHint,
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            if (widget.onCreate != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final created = await widget.onCreate!(context);
                    if (created != null && context.mounted) {
                      Navigator.pop(context, created);
                    }
                  },
                  icon: const Icon(Icons.add),
                  label: Text(widget.createLabel ?? 'নতুন যোগ করুন'),
                ),
              ),
            const Divider(),
            Expanded(
              child: shown.isEmpty
                  ? SingleChildScrollView(
                      child: EmptyState(
                        icon: Icons.search_off,
                        title: widget.emptyMessage,
                        message: widget.items.isEmpty
                            ? null
                            : 'অন্য নাম দিয়ে খুঁজুন',
                      ),
                    )
                  : ListView.separated(
                      itemCount: shown.length,
                      separatorBuilder: (_, _) =>
                          const Divider(indent: 16, endIndent: 16),
                      itemBuilder: (_, i) {
                        final e = shown[i];
                        final sub = widget.subtitleOf?.call(e);
                        return ListTile(
                          minTileHeight: 56,
                          leading: Avatar(widget.nameOf(e), size: 40),
                          title: Text(
                            widget.nameOf(e),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: (sub == null || sub.isEmpty)
                              ? null
                              : Text(sub),
                          trailing: widget.trailingOf == null
                              ? null
                              : ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 112,
                                  ),
                                  child: widget.trailingOf!(e),
                                ),
                          onTap: () => Navigator.pop(context, e),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
