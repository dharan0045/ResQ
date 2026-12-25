import 'package:llama_flutter_android/llama_flutter_android.dart';

class LlamaPlatform {
  final LlamaController _controller = LlamaController();
  bool _isLoaded = false;

  bool get isLoaded => _isLoaded;

  Future<void> loadModel(String modelPath, {required int contextSize}) async {
    await _controller.loadModel(
      modelPath: modelPath,
      threads: 4,
      contextSize: contextSize,
    );
    _isLoaded = true;
  }

  Future<String> generate(String prompt) async {
    if (!_isLoaded) {
      throw StateError('The on-device model has not been loaded.');
    }

    final output = StringBuffer();
    await for (final token in _controller.generate(
      prompt: prompt,
      maxTokens: 128,
      temperature: 0.15,
      topP: 0.8,
      topK: 20,
      repeatPenalty: 1.15,
    )) {
      output.write(token);
    }
    return output.toString();
  }

  Future<void> dispose() async {
    if (!_isLoaded) return;
    _isLoaded = false;
    await _controller.dispose();
  }
}
