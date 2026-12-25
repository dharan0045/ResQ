import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

Future<String> copyModelToDocuments(String assetPath, String fileName) async {
  if (!Platform.isAndroid) {
    throw UnsupportedError('The bundled llama model is only used on Android.');
  }

  final documents = await getApplicationDocumentsDirectory();
  final destination = File(
    '${documents.path}${Platform.pathSeparator}$fileName',
  );
  if (await destination.exists() && await destination.length() > 0) {
    return destination.path;
  }

  final temporaryFile = File('${destination.path}.tmp');
  if (await temporaryFile.exists()) {
    await temporaryFile.delete();
  }
  final data = await rootBundle.load(assetPath);
  await temporaryFile.writeAsBytes(
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    flush: true,
  );
  if (await destination.exists()) {
    await destination.delete();
  }
  final installedModel = await temporaryFile.rename(destination.path);
  return installedModel.path;
}
