// Package imports:
import 'package:i18n/i18n.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

class BlacklistedTagTile extends StatelessWidget {
  const BlacklistedTagTile({
    required this.tag,
    required this.onEditTap,
    required this.onRemoveTag,
    super.key,
  });

  final String tag;
  final VoidCallback onEditTap;
  final void Function(String tag) onRemoveTag;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(tag),
      trailing: KurumiPopupMenuButton(
        items: [
          KurumiPopupMenuItem(
            icon: const Icon(Symbols.delete),
            title: Text(context.t.blacklisted_tags.remove),
            onTap: () => onRemoveTag.call(tag),
          ),
          KurumiPopupMenuItem(
            icon: const Icon(Symbols.edit),
            title: Text(context.t.blacklisted_tags.edit),
            onTap: () => onEditTap.call(),
          ),
        ],
      ),
    );
  }
}
