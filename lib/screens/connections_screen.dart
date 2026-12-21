import 'package:material_ui/material_ui.dart';
import 'package:scanner_app/widgets/navbar.dart';
import 'package:scanner_app/l10n/app_localizations.dart';
import 'package:scanner_app/networking/connection.dart';
import 'package:scanner_app/state_management/scan_validation.dart';
import 'package:scanner_app/widgets/snack_bar_message.dart';

class ConnectionsScreen extends StatefulWidget {
  const ConnectionsScreen({super.key, required this.scanValidation});

  final ScanValidation scanValidation;

  @override
  State<ConnectionsScreen> createState() => _ConnectionsScreenState();
}

class _ConnectionsScreenState extends State<ConnectionsScreen> {
  final TextEditingController _hostController = TextEditingController();
  final TextEditingController _patternController = TextEditingController();
  bool _testing = false;
  bool _savingPattern = false;
  String? _patternError;

  @override
  void initState() {
    super.initState();
    _hostController.text = ServerConnection.serverHost;
    _patternController.text = widget.scanValidation.pattern;
  }

  @override
  void dispose() {
    _hostController.dispose();
    _patternController.dispose();
    super.dispose();
  }

  Future<void> _testConnection() async {
    if (_testing) return;
    final host = _hostController.text.trim();
    if (host.isEmpty) {
      showMessage(
        context,
        text: AppLocalizations.of(context)!.enterHostWarning,
        icon: Icons.warning_amber_outlined,
      );
      return;
    }

    ServerConnection.changeHost(host);
    setState(() => _testing = true);

    final succeeded = await ServerConnection.test();

    if (!mounted) return;
    setState(() => _testing = false);

    showMessage(
      context,
      text: succeeded
          ? AppLocalizations.of(context)!.connectionTestYes
          : AppLocalizations.of(context)!.connectionTestNo,
      background: succeeded ? Colors.green : Colors.red,
      icon: succeeded ? Icons.check_circle_outline : Icons.error_outline,
    );
  }

  Future<void> _savePattern() async {
    if (_savingPattern) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _savingPattern = true;
      _patternError = null;
    });

    String? error;
    try {
      final saved = await widget.scanValidation.save(_patternController.text);
      if (!saved) error = l10n.scanPatternSaveError;
    } on FormatException {
      error = l10n.scanPatternInvalid;
    } on Exception {
      error = l10n.scanPatternSaveError;
    }

    if (!mounted) return;
    setState(() {
      _savingPattern = false;
      _patternError = error;
    });
    if (error == null) {
      FocusScope.of(context).unfocus();
      showMessage(
        context,
        text: l10n.scanPatternSaved,
        background: Colors.green,
        icon: Icons.check_circle_outline,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              TextField(
                controller: _hostController,
                decoration: InputDecoration(
                  labelText: l10n.hostAddress,
                  hintText: '127.0.0.1',
                  hintStyle: TextStyle(color: Colors.grey),
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.storage),
                ),
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _testConnection(),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _testing ? null : _testConnection,
                icon: _testing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.wifi_tethering),
                label: Text(_testing ? 'Testing...' : 'Test connection'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
              const Divider(height: 40),
              TextField(
                controller: _patternController,
                readOnly: _savingPattern,
                autocorrect: false,
                enableSuggestions: false,
                smartDashesType: SmartDashesType.disabled,
                smartQuotesType: SmartQuotesType.disabled,
                keyboardType: TextInputType.visiblePassword,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: l10n.scanPatternLabel,
                  hintText: '[0-9]{6}',
                  helperText: l10n.scanPatternHelp,
                  helperMaxLines: 3,
                  errorText: _patternError,
                  errorMaxLines: 2,
                  border: const OutlineInputBorder(),
                ),
                onChanged: (_) {
                  if (_patternError != null) {
                    setState(() => _patternError = null);
                  }
                },
                onSubmitted: (_) => _savePattern(),
              ),
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: _savingPattern ? null : _savePattern,
                child: Text(l10n.scanPatternSave),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const Navbar(),
    );
  }
}
