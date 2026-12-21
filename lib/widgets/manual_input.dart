import 'package:material_ui/material_ui.dart';
import 'package:scanner_app/widgets/navbar.dart';
import 'package:scanner_app/l10n/app_localizations.dart';
import 'package:scanner_app/widgets/barcode_feedback.dart';

class ManualInputPage extends StatefulWidget {
  const ManualInputPage({super.key, required this.onBackToScanner});

  final VoidCallback onBackToScanner;

  @override
  State<ManualInputPage> createState() => _ManualInputPageState();
}

class _ManualInputPageState extends State<ManualInputPage> {
  final TextEditingController _controller = TextEditingController();
  bool _sending = false;

  Future<void> _sendBarcode() async {
    if (_sending) return;
    final code = _controller.text;
    if (code.trim().isEmpty) {
      await showBarcodeError(
        context,
        message: AppLocalizations.of(context)!.emptyBarcode,
      );
      return;
    }
    setState(() => _sending = true);
    await sendBarcodeWithFeedback(context, code);
    if (!mounted) return;
    setState(() => _sending = false);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.manualInput),
        leading: BackButton(
          onPressed: () {
            FocusScope.of(context).unfocus();
            widget.onBackToScanner();
          },
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _controller,
              decoration: const InputDecoration(
                labelText: 'ID',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _sending ? null : _sendBarcode,
              child: _sending
                  ? const BarcodeSendingIndicator()
                  : const Text('Submit'),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Navbar(),
    );
  }
}
