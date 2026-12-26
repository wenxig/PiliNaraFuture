import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/http/browser_relay.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/settings/settings.dart';

class BrowserRelayDialog extends StatefulWidget {
  const BrowserRelayDialog({super.key});
  @override
  State<BrowserRelayDialog> createState() => _BrowserRelayDialogState();
}

class _BrowserRelayDialogState extends State<BrowserRelayDialog> {
  String address = prefs.read(K.browserRelayUrl);
  bool enabled = BrowserRelay.current.address.isNotEmpty;
  bool resources = prefs.read(K.browserRelayResources);
  bool busy = false;
  String? error;

  Future<void> save() async {
    final url = address.trim();
    if (enabled && !BrowserRelay.valid(url)) {
      setState(() => error = tr('proxy.webInvalid'));
      return;
    }
    setState(() => busy = true);
    try {
      await prefs.writeChanged([
        K.browserRelayEnabled.to(enabled),
        K.browserRelayResources.to(resources),
        if (enabled) K.browserRelayUrl.to(url),
      ]);
      BrowserRelay.current = BrowserRelay(
        address: enabled ? url : '',
        resources: resources,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          error = tr('settings.error');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('proxy.title')),
    scrollable: true,
    content: SizedBox(
      width: 420,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(tr('proxy.web')),
            value: enabled,
            onChanged: busy ? null : (v) => setState(() => enabled = v),
          ),
          if (enabled) ...[
            TextFormField(
              initialValue: address,
              enabled: !busy,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: tr('proxy.webUrl'),
                hintText: 'https://example.org/relay',
              ),
              onChanged: (v) => address = v,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(tr('proxy.webResources')),
              value: resources,
              onChanged: busy ? null : (v) => setState(() => resources = v),
            ),
            Text(tr('proxy.webWarning')),
          ] else
            Text(tr('proxy.webDefault')),
          if (error case final message?)
            Text(
              message,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: busy ? null : () => Navigator.pop(context),
        child: Text(tr('pages.setting.models.extra_settings.text_2cd0f3be')),
      ),
      TextButton(
        onPressed: busy ? null : save,
        child: Text(tr('pages.setting.models.extra_settings.text_36f33ada')),
      ),
    ],
  );
}
