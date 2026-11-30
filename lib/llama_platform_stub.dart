class LlamaPlatform {
  bool get isLoaded => false;

  Future<void> loadModel(String modelPath, {required int contextSize}) async {
    throw UnsupportedError('Native llama inference is not available here.');
  }

  Future<String> generate(String prompt) async {
    throw UnsupportedError('Native llama inference is not available here.');
  }

  Future<void> dispose() async {}
}
