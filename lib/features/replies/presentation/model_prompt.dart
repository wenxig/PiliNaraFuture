import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/features/replies/application/filter.dart';
import 'package:pilinarafuture/features/replies/application/model_library.dart';
import 'package:pilinarafuture/features/replies/data/review_preferences.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';
import 'package:pilinarafuture/features/replies/presentation/model_panel.dart';
import 'package:pilinarafuture/i18n/strings.dart';

/// The home route may be covered by a restored page or a deep link while
/// local checksums are pending. Let the caller retry on the next reveal.
Future<bool> offerReviewModels(
  BuildContext context,
  VoidCallback manage,
) async {
  if (!ReplyFilter.supported ||
      reviewPreferences.modelsPrompted ||
      !reviewPreferences.policy.enabled) {
    return true;
  }
  final library = ReplyFilter.instance.models;
  await library.open();
  if (!context.mounted ||
      !library.empty ||
      library.busy ||
      !reviewPreferences.policy.enabled) {
    return true;
  }
  if (ModalRoute.isCurrentOf(context) == false) return false;
  final selection = await chooseReviewModels(context, library);
  try {
    await reviewPreferences.markModelsPrompted();
  } catch (_) {
    // A settings write failure should not override the user's selection.
  }
  if (selection != null && selection.isNotEmpty && context.mounted) {
    unawaited(startReviewDownloads(context, library, selection, manage));
  }
  return true;
}

Future<void> startReviewDownloads(
  BuildContext context,
  ModelLibrary library,
  Set<ReviewStage> selection,
  VoidCallback manage,
) async {
  void notify(String message) {
    if (!context.mounted || ModalRoute.isCurrentOf(context) == false) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        persist: false,
        content: Text(message),
        action: SnackBarAction(
          label: tr('reply.model.manage'),
          onPressed: manage,
        ),
      ),
    );
  }

  notify(tr('reply.model.started'));
  await library.installSelection(selection);
  if (selection.any((stage) => library.issue(stage) != null)) {
    notify(tr('reply.model.failed'));
  } else if (selection.every((stage) => library.installed(stage) != null)) {
    notify(tr('reply.model.ready'));
  }
}

Future<Set<ReviewStage>?> chooseReviewModels(
  BuildContext context,
  ModelLibrary library,
) {
  final selection = {ReviewStage.text, ReviewStage.username};
  return showAppDialog<Set<ReviewStage>>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, update) {
        final bytes = selection.fold<int>(
          0,
          (total, stage) => total + library.downloadSize(stage),
        );
        return AlertDialog(
          scrollable: true,
          icon: const Icon(Icons.smart_toy_outlined),
          title: Text(tr('reply.model.ask')),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('reply.model.explain', [
                    tr('settings.category6'),
                    tr('settings.open.aiReplies'),
                  ]),
                ),
                const SizedBox(height: 8),
                for (final stage in ReviewStage.values)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(modelTitle(stage)),
                    subtitle: Text(
                      [
                        modelSize(library.downloadSize(stage)),
                        if (stage == ReviewStage.image &&
                            library.hasLegacyEncoder)
                          tr('reply.model.reuse'),
                      ].join(' · '),
                    ),
                    value: selection.contains(stage),
                    onChanged: (value) => update(() {
                      if (value == true) {
                        selection.add(stage);
                      } else {
                        selection.remove(stage);
                      }
                    }),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(tr('reply.model.skip')),
            ),
            FilledButton(
              onPressed: selection.isEmpty
                  ? null
                  : () => Navigator.pop(context, selection),
              child: Text(
                selection.isEmpty
                    ? tr('reply.model.choose')
                    : tr('reply.model.fetch', [modelSize(bytes)]),
              ),
            ),
          ],
        );
      },
    ),
  );
}
