import 'package:pilinarafuture/common/widgets/flutter/popup_menu.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/network_proxy.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/settings/settings.dart';

String proxyModeLabel(ProxyMode mode) => switch (mode) {
  .direct => tr('proxy.direct'),
  .system => tr('proxy.system'),
  .custom => tr('proxy.custom'),
};

class NetworkProxyDialog extends StatefulWidget {
  const NetworkProxyDialog({super.key});

  @override
  State<NetworkProxyDialog> createState() => _NetworkProxyDialogState();
}

class _NetworkProxyDialogState extends State<NetworkProxyDialog> {
  ProxyMode mode = NetworkProxy.mode;
  bool all = prefs.read(K.proxyAll);
  String protocol = prefs.read(K.proxyProtocol) == 'socks5' ? 'socks5' : 'http';
  String host = prefs.read(K.systemProxyHost);
  String port = prefs.read(K.systemProxyPort);
  String username = prefs.read(K.proxyUsername);
  String bypass = prefs.read(K.proxyBypass);
  String password = '';
  String? error;
  bool saving = false;

  Future<void> save() async {
    if (saving) return;
    setState(() => saving = true);
    try {
      if (mode == .custom) {
        final user = username.trim();
        final secret = password.isEmpty
            ? await NetworkProxy.password(host.trim(), port.trim(), user)
            : password;
        if (ProxyPolicy.endpoint(host, port, user, secret, protocol) == null) {
          error = tr('proxy.invalid');
          return;
        }
        if (password.isNotEmpty || user.isEmpty) {
          await NetworkProxy.savePassword(
            host.trim(),
            port.trim(),
            user,
            secret,
          );
        }
      }
      await prefs.writeChanged([
        K.networkProxyMode.to(mode.name),
        K.enableSystemProxy.clear,
        K.proxyAll.to(all),
        if (mode == .custom) ...[
          K.proxyProtocol.to(protocol),
          K.systemProxyHost.to(host.trim()),
          K.systemProxyPort.to(port.trim()),
          K.proxyUsername.to(username.trim()),
          K.proxyBypass.to(bypass.trim()),
        ],
      ]);
      await networkSession.refreshProxy();
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      error = tr('proxy.failed');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: AlertDialog(
      title: Text(tr('proxy.title')),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: AbsorbPointer(
            absorbing: saving,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MorphDropdown<ProxyMode>(
                  isExpanded: true,
                  value: mode,
                  items: [
                    for (final m in ProxyMode.values)
                      DropdownMenuItem(
                        value: m,
                        child: Text(proxyModeLabel(m)),
                      ),
                  ],
                  onChanged: (value) => setState(() {
                    mode = value!;
                    error = null;
                  }),
                ),
                if (mode == .custom) ...[
                  MorphDropdown<String>(
                    isExpanded: true,
                    value: protocol,
                    items: const [
                      DropdownMenuItem(value: 'http', child: Text('HTTP')),
                      DropdownMenuItem(value: 'socks5', child: Text('SOCKS5')),
                    ],
                    onChanged: (v) => setState(() => protocol = v!),
                  ),
                  TextFormField(
                    initialValue: host,
                    decoration: InputDecoration(
                      labelText: tr('proxy.host'),
                      hintText: '127.0.0.1',
                    ),
                    onChanged: (v) => host = v,
                  ),
                  TextFormField(
                    initialValue: port,
                    decoration: InputDecoration(
                      labelText: tr('proxy.port'),
                      hintText: '1–65535',
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (v) => port = v,
                  ),
                  TextFormField(
                    initialValue: username,
                    decoration: InputDecoration(
                      labelText: tr('proxy.username'),
                    ),
                    onChanged: (v) => username = v,
                  ),
                  TextFormField(
                    initialValue: password,
                    obscureText: true,
                    enableSuggestions: false,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: tr('proxy.password'),
                      helperMaxLines: 2,
                      helperText: prefs.read(K.proxyUsername).isEmpty
                          ? null
                          : tr('proxy.keep'),
                    ),
                    onChanged: (v) => password = v,
                  ),
                  TextFormField(
                    initialValue: bypass,
                    decoration: InputDecoration(
                      labelText: tr('proxy.bypass'),
                      hintText: '*.example.org, 192.168.1.1',
                    ),
                    onChanged: (v) => bypass = v,
                  ),
                ],
                if (mode != .direct)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(tr('proxy.all')),
                    subtitle: Text(tr('proxy.scope')),
                    value: all,
                    onChanged: (value) => setState(() => all = value),
                  ),
                if (error case final message?)
                  Text(
                    message,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: Text(tr('pages.setting.models.extra_settings.text_2cd0f3be')),
        ),
        TextButton(
          onPressed: saving ? null : save,
          child: Text(tr('pages.setting.models.extra_settings.text_36f33ada')),
        ),
      ],
    ),
  );
}
