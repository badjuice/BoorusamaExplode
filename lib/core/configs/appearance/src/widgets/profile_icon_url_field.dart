// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../config_widgets/website_logo.dart';
import '../../../config/types.dart';
import '../../../create/providers.dart';

class ProfileIconUrlField extends ConsumerStatefulWidget {
  const ProfileIconUrlField({super.key});

  @override
  ConsumerState<ProfileIconUrlField> createState() =>
      _ProfileIconUrlFieldState();
}

class _ProfileIconUrlFieldState extends ConsumerState<ProfileIconUrlField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    final id = ref.read(editBooruConfigIdProvider);
    final currentUrl = ref.read(
      editBooruConfigProvider(id).select(
        (value) => value.profileIconTyped?.url,
      ),
    );
    _controller = TextEditingController(text: currentUrl);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(initialBooruConfigProvider);
    final id = ref.watch(editBooruConfigIdProvider);
    final customUrl = ref.watch(
      editBooruConfigProvider(id).select(
        (value) => value.profileIconTyped?.url,
      ),
    );

    // Next to the name field when creating or editing a profile. The preview
    // keeps its place whether the icon is custom or the site's own.
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Kurumi.themeOf(context).colorScheme.outlineVariant,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 48,
                height: 48,
                child: ConfigAwareWebsiteLogo.fromConfig(
                  config.auth,
                  customIconUrl: customUrl,
                  width: 48,
                  height: 48,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: KurumiTextFormField(
              controller: _controller,
              onChanged: (value) {
                final url = value.trim();
                ref.editNotifier.updateProfileIcon(
                  url.isEmpty ? null : ProfileIconConfigs(url: url),
                );
              },
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Profile icon URL',
                hintText: "Empty uses the site's icon",
              ),
            ),
          ),
        ],
      ),
    );
  }
}
