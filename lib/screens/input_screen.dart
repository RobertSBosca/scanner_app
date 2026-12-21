import 'package:material_ui/material_ui.dart';
import 'package:scanner_app/l10n/app_localizations.dart';
import 'package:scanner_app/state_management/scan_validation.dart';
import 'package:scanner_app/widgets/barcode_scanner.dart';
import 'package:scanner_app/widgets/carousel_pageview.dart';
import 'package:scanner_app/widgets/manual_input.dart';

class InputScreen extends StatefulWidget {
  const InputScreen({super.key, required this.scanValidation});

  final ScanValidation scanValidation;

  @override
  State<InputScreen> createState() => _InputScreenState();
}

class _InputScreenState extends State<InputScreen> {
  final _pages = PageController();
  bool _multipleCodes = false;

  void _showPage(int page) {
    if (page == 0) FocusManager.instance.primaryFocus?.unfocus();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(page);
      return;
    }
    _pages.animateToPage(
      page,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context)!;
    return CarouselPageView(
      controller: _pages,
      pageList: [
        _InputPage(
          opensManualInput: true,
          label: labels.manualInput,
          onPressed: () => _showPage(1),
          child: BarcodeScannerPage(
            scanValidation: widget.scanValidation,
            multipleCodes: _multipleCodes,
            onMultipleCodesChanged: (value) => setState(() {
              _multipleCodes = value;
            }),
          ),
        ),
        _InputPage(
          opensManualInput: false,
          label: labels.barcodeScanner,
          onPressed: () => _showPage(0),
          child: ManualInputPage(onBackToScanner: () => _showPage(0)),
        ),
      ],
    );
  }
}

class _InputPage extends StatelessWidget {
  const _InputPage({
    required this.opensManualInput,
    required this.label,
    required this.onPressed,
    required this.child,
  });

  final bool opensManualInput;
  final String label;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const corner = Radius.circular(24);
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        PositionedDirectional(
          top: 0,
          bottom: 0,
          start: opensManualInput ? null : 0,
          end: opensManualInput ? 0 : null,
          child: Center(
            child: Tooltip(
              message: label,
              excludeFromSemantics: true,
              child: FilledButton.tonal(
                onPressed: onPressed,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.square(48),
                  fixedSize: const Size(48, 168),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    // The square edges meet while the two pages slide.
                    borderRadius: BorderRadiusDirectional.horizontal(
                      start: opensManualInput ? corner : Radius.zero,
                      end: opensManualInput ? Radius.zero : corner,
                    ),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: RotatedBox(
                        quarterTurns: opensManualInput ? 1 : 3,
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Icon(
                      opensManualInput ? Icons.arrow_forward : Icons.arrow_back,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
