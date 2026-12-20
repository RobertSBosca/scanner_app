import 'package:material_ui/material_ui.dart';

class DialogBuilder {
  static Widget buildDialog(BuildContext context, String message) {
    return AlertDialog(
      title: const Text('Scan result'),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Accept'),
        ),
      ],
    );
  }
}
