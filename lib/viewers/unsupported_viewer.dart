import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';

class UnsupportedViewer extends StatelessWidget {
  final String uri;
  final String name;

  const UnsupportedViewer({super.key, required this.uri, required this.name});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.insert_drive_file, size: 64),
            const SizedBox(height: 16),
            const Text("Can't preview this file."),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => OpenFilex.open(uri),
              child: const Text('Open with'),
            ),
          ],
        ),
      ),
    );
  }
}
