import 'dart:async';
import 'dart:io';
import 'package:archive/archive.dart' as archive;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:obtainium/providers/apps_provider.dart';
import 'e2e_helpers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('real system prompt', (tester) async {
    final client = HttpClient();
    final res = await (await client.getUrl(
      Uri.parse('$e2eBaseUrl/testapp-v2.apk'),
    )).close();
    final apk = <int>[];
    await res.forEach(apk.addAll);
    final xapk = archive.ZipEncoder().encode(
      archive.Archive()..addFile(
        archive.ArchiveFile('$e2eTestPackageId.apk', apk.length, apk),
      ),
    );
    var requests = 0;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((r) {
      requests++;
      final bytes = r.uri.path.endsWith('.xapk') ? xapk : apk;
      r.response.headers.set('accept-ranges', 'bytes');
      r.response.contentLength = bytes.length;
      r.response.add(bytes);
      unawaited(r.response.close().catchError((_) {}));
    });
    await clearAppData();
    await seedAppJson(
      appJson(
        id: e2eTestPackageId,
        name: 'Real prompt',
        url: 'http://127.0.0.1:${server.port}/app.apk',
        latestVersion: '2',
        additionalSettings: const {'allowInsecure': true},
      ),
    );
    await launchApp(tester, prefs: const {'verificationShareMode': 'none'});
    await pumpUntil(tester, find.text('Real prompt'));
    final p = readProvider<AppsProvider>();
    List<String> kept() => p.apkDir
        .listSync()
        .whereType<File>()
        .map((f) => f.path.split('/').last)
        .where((n) => n.startsWith(e2eTestPackageId))
        .toList();
    Future<int> run(String path) async {
      requests = 0;
      final e = p.apps[e2eTestPackageId]!;
      e.app = e.app.copyWith(
        apkUrls: [MapEntry('u', 'http://127.0.0.1:${server.port}$path')],
      );
      final ids = await p
          .downloadAndInstallLatestApps([e2eTestPackageId], appContext)
          .timeout(const Duration(minutes: 3));
      await Future<void>.delayed(const Duration(seconds: 1));
      // ignore: avoid_print
      print('REAL $path requests=$requests installed=$ids kept=${kept()}');
      return requests;
    }

    await run('/app.apk'); // Cancel
    final apkRetry = await run('/app.apk'); // Cancel
    await run('/app.xapk'); // Cancel
    final xapkRetry = await run('/app.xapk'); // Install
    final info = await getInstalledInfo(e2eTestPackageId);
    // ignore: avoid_print
    print('REAL installedVersion=${info?.versionName} kept=${kept()}');
    restoreErrorWidgetBuilder();
    await server.close(force: true);
    expect(info?.versionName, '2');
    expect(kept(), isEmpty);
    expect(apkRetry, 1);
    expect(xapkRetry, 1, reason: 'cancelled XAPK was downloaded again');
  });
}
