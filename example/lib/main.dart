import 'package:flutter/material.dart';
import 'package:nolmu/nolmu.dart';

/// The Nolmu client for the example app's test subdomain.
///
/// Created at startup, before `runApp`, so the link that launched the app is
/// not missed.
final nolmu = Nolmu(subdomain: 'sdk-example');

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ExampleApp());
}

class ExampleApp extends StatefulWidget {
  const ExampleApp({super.key});

  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> {
  final List<NolmuLink> _links = [];
  String _deferred = 'Checking...';
  bool _offerPaste = false;

  @override
  void initState() {
    super.initState();
    nolmu.links.listen((link) => setState(() => _links.insert(0, link)));
    nolmu.start();
    _checkDeferred();
  }

  Future<void> _checkDeferred() async {
    final result = await nolmu.checkDeferredLink();
    setState(() {
      switch (result) {
        case DeferredLinkFound(:final link):
          _deferred = 'Found: ${link.appPath}';
        case DeferredLinkNeedsPaste():
          _deferred = 'A link may be on the clipboard';
          _offerPaste = true;
        case NoDeferredLink():
          _deferred = 'None';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nolmu example',
      theme: ThemeData(colorSchemeSeed: const Color(0xFF1C4286), useMaterial3: true),
      home: Scaffold(
        appBar: AppBar(title: const Text('Nolmu example')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('Deferred link', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(_deferred, key: const Key('deferred')),
            if (_offerPaste) ...[
              const SizedBox(height: 12),
              NolmuPasteButton(
                nolmu: nolmu,
                onLink: (_) => setState(() => _offerPaste = false),
              ),
            ],
            const SizedBox(height: 24),
            Text('Received links', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            if (_links.isEmpty)
              const Text('Open https://sdk-example.nolmu.link/winter on this device.')
            else
              for (final link in _links)
                Card(
                  child: ListTile(
                    title: Text(link.appPath, key: const Key('app_path')),
                    subtitle: Text('${link.link}\n${link.params}\nvia ${link.source.name}'),
                    isThreeLine: true,
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
