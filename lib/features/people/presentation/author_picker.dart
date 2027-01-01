import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/list_tile.dart';
import 'package:pilinarafuture/design/motion/disclosure.dart';
import 'package:pilinarafuture/design/motion/entry.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/latest_intent.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/people/data/author_lookup.dart';
import 'package:pilinarafuture/i18n/strings.dart';

Future<AuthorChoice?> showAuthorPicker(BuildContext context) =>
    showAppDialog<AuthorChoice>(
      context: context,
      builder: (_) => AuthorPicker(
        accounts: Listenable.merge([
          activeAccounts.mainRevision,
          activeAccounts.searchRevision,
        ]),
      ),
    );

enum _Request { search, uid }

class AuthorPicker extends StatefulWidget {
  const AuthorPicker({
    required this.accounts,
    this.lookup = const AuthorLookup(),
    super.key,
  });
  final Listenable accounts;
  final AuthorLookup lookup;

  @override
  State<AuthorPicker> createState() => _AuthorPickerState();
}

class _AuthorPickerState extends State<AuthorPicker> {
  final _intent = LatestIntent();
  final _keyword = TextEditingController();
  final _uid = TextEditingController();
  _Request? _pending;
  List<AuthorChoice> _results = const [];
  CancelToken? _token;
  String? _notice;

  @override
  void initState() {
    super.initState();
    widget.accounts.addListener(_clear);
  }

  @override
  void didUpdateWidget(AuthorPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.accounts != widget.accounts) {
      oldWidget.accounts.removeListener(_clear);
      widget.accounts.addListener(_clear);
      _clear();
    }
  }

  @override
  void dispose() {
    widget.accounts.removeListener(_clear);
    _cancel();
    _keyword.dispose();
    _uid.dispose();
    super.dispose();
  }

  void _cancel() {
    _intent.cancel();
    _token?.cancel();
    _token = null;
  }

  void _clear() {
    _cancel();
    if (_pending != null || _notice != null || _results.isNotEmpty) {
      setState(() {
        _pending = null;
        _results = const [];
        _notice = null;
      });
    }
  }

  Future<void> _submit(_Request request) async {
    if (_pending == request) return;
    _clear();
    final keyword = _keyword.text.trim();
    final mid = int.tryParse(_uid.text.trim());
    if (request == .search && keyword.isEmpty) {
      setState(
        () => _notice = tr(
          'pages.setting.pages.play_speed_set.showtoast_c975aa81',
        ),
      );
      return;
    }
    if (request == .uid && (mid == null || mid <= 0)) {
      setState(
        () => _notice = tr(
          'pages.setting.pages.play_speed_set.showtoast_5f3772eb',
        ),
      );
      return;
    }
    final current = _intent.begin();
    setState(() => _pending = request);
    if (request == .uid) {
      String? name;
      try {
        name = await widget.lookup.name(mid!);
      } catch (_) {
        // A missing public name must not prevent selecting by known UID.
      }
      if (!mounted || !current()) return;
      setState(() => _pending = null);
      finishRoute(context, AuthorLookup.choice(mid!, name));
      return;
    }
    List<AuthorChoice>? matches;
    try {
      matches = await widget.lookup.search(keyword, _token = CancelToken());
    } catch (_) {
      matches = null;
    }
    if (!mounted || !current()) return;
    _token = null;
    setState(() {
      _pending = null;
      _results = matches ?? const [];
      if (matches == null) {
        _notice = tr('pages.setting.pages.play_speed_set.showtoast_9096bdbc');
      } else if (_results.isEmpty) {
        _notice = tr('pages.setting.pages.play_speed_set.showtoast_b509e9d9');
      }
    });
  }

  static const _border = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(6)),
  );

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(tr('pages.setting.pages.play_speed_set.text_929ccde6')),
    content: SizedBox(
      width: double.maxFinite,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _keyword,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: tr(
                'pages.setting.pages.play_speed_set.labeltext_1cd0ce34',
              ),
              border: _border,
            ),
            onChanged: (_) => _clear(),
            onSubmitted: (_) => _submit(.search),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _pending == .search ? null : () => _submit(.search),
              child: Text(
                tr('pages.setting.pages.play_speed_set.text_44ce7ae9'),
              ),
            ),
          ),
          ListMorph(
            open: _pending != null,
            child: const LinearProgressIndicator(),
          ),
          if (_notice case final notice?)
            Semantics(liveRegion: true, child: Text(notice)),
          if (_results.isNotEmpty)
            EntryFade(
              child: SizedBox(
                height: 180,
                child: ListView.builder(
                  primary: false,
                  itemCount: _results.length,
                  itemBuilder: (context, index) {
                    final user = _results[index];
                    return AppListTile(
                      title: Text(user.name),
                      subtitle: Text(
                        tr('pages.setting.pages.play_speed_set.text_92942a6d', [
                          user.mid,
                        ]),
                      ),
                      onTap: () => finishRoute(context, user),
                    );
                  },
                ),
              ),
            ),
          const Divider(),
          TextField(
            controller: _uid,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: tr(
                'pages.setting.pages.play_speed_set.labeltext_d88249f5',
              ),
              border: _border,
            ),
            onChanged: (_) => _clear(),
            onSubmitted: (_) => _submit(.uid),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => dismissRoute(context),
        child: Text(tr('pages.setting.pages.play_speed_set.text_2cd0f3be')),
      ),
      TextButton(
        onPressed: _pending == .uid ? null : () => _submit(.uid),
        child: Text(tr('pages.setting.pages.play_speed_set.text_acfc4e74')),
      ),
    ],
  );
}
