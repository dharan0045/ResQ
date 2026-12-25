import 'dart:async';

import 'package:flutter/material.dart';

import 'core_engine.dart';

const Color _navy = Color(0xFF010823);
const Color _surface = Color(0xFF0B1437);
const Color _blue = Color(0xFF1364FF);
const Color _outline = Color(0xFF1E295D);
const Color _text = Color(0xFFF4F6FF);
const Color _mutedText = Color(0xFF9AA6CC);

void main() {
  runApp(const ResQApp());
}

class ResQApp extends StatelessWidget {
  const ResQApp({super.key, this.enableNativeInference});

  final bool? enableNativeInference;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ResQ',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        fontFamily: 'sans-serif',
        scaffoldBackgroundColor: _navy,
        colorScheme: const ColorScheme.dark(
          primary: _blue,
          secondary: _blue,
          surface: _surface,
          onSurface: _text,
        ),
      ),
      home: _ResQHome(enableNativeInference: enableNativeInference),
    );
  }
}

class _ChatMessage {
  const _ChatMessage({required this.text, required this.isUser});

  final String text;
  final bool isUser;
}

class _ResQHome extends StatefulWidget {
  const _ResQHome({required this.enableNativeInference});

  final bool? enableNativeInference;

  @override
  State<_ResQHome> createState() => _ResQHomeState();
}

class _ResQHomeState extends State<_ResQHome> {
  static const _splashDuration = Duration(milliseconds: 2500);

  late final DisasterAIController _engine;
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _messageScrollController = ScrollController();
  final List<_ChatMessage> _messages = <_ChatMessage>[];

  Timer? _splashTimer;
  bool _splashElapsed = false;
  bool _isGenerating = false;
  String? _engineError;

  @override
  void initState() {
    super.initState();
    _engine = DisasterAIController(
      enableNativeInference: widget.enableNativeInference,
    );
    _splashTimer = Timer(_splashDuration, () {
      if (mounted) setState(() => _splashElapsed = true);
    });
    _bootstrapEngine();
  }

  Future<void> _bootstrapEngine() async {
    try {
      await _engine.bootstrapEngine();
      if (!mounted) return;
      setState(() {
        if (_engine.engineWarning != null) {
          _messages.add(
            _ChatMessage(text: _engine.engineWarning!, isUser: false),
          );
        }
      });
      _scrollToLatest();
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _engineError = error.toString();
        _messages.add(
          _ChatMessage(
            text: 'ResQ could not load its local response library: $error',
            isUser: false,
          ),
        );
      });
    }
  }

  Future<void> _sendMessage() async {
    final question = _inputController.text.trim();
    if (question.isEmpty || _isGenerating) return;

    if (_engine.status.value == EngineStatus.loading || _engineError != null) {
      setState(() {
        _messages.add(
          _ChatMessage(
            text: _engine.status.value == EngineStatus.loading
                ? 'ResQ is still preparing its local response library. Please try again shortly.'
                : 'The local response library is unavailable. Restart ResQ after checking the bundled assets.',
            isUser: false,
          ),
        );
      });
      _scrollToLatest();
      return;
    }

    _inputController.clear();
    setState(() {
      _isGenerating = true;
      _messages.add(_ChatMessage(text: question, isUser: true));
    });
    _scrollToLatest();

    try {
      final response = await _engine.triggerEmergencyInference(
        'auto',
        question,
      );
      if (!mounted) return;
      setState(() {
        _messages.add(_ChatMessage(text: response, isUser: false));
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _messages.add(
          _ChatMessage(
            text: 'ResQ could not complete that request: $error',
            isUser: false,
          ),
        );
      });
    } finally {
      if (mounted) {
        setState(() => _isGenerating = false);
        _scrollToLatest();
      }
    }
  }

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_messageScrollController.hasClients) return;
      _messageScrollController.animateTo(
        _messageScrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    _inputController.dispose();
    _messageScrollController.dispose();
    unawaited(_engine.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _navy,
      body: SafeArea(
        child: ValueListenableBuilder<EngineStatus>(
          valueListenable: _engine.status,
          builder: (context, status, _) {
            final showChat = _splashElapsed && status != EngineStatus.loading;
            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: showChat
                  ? _buildChat(context)
                  : _ResQSplash(
                      key: const ValueKey<String>('resq-splash'),
                      isLoading: status == EngineStatus.loading,
                    ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildChat(BuildContext context) {
    return Column(
      key: const ValueKey<String>('resq-chat'),
      children: [
        const _ChatHeader(),
        const _WelcomeBanner(),
        Expanded(
          child: _messages.isEmpty && !_isGenerating
              ? const _EmptyConversation()
              : ListView.builder(
                  controller: _messageScrollController,
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
                  itemCount: _messages.length + (_isGenerating ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == _messages.length) {
                      return const _TypingIndicator();
                    }
                    return _MessageBubble(message: _messages[index]);
                  },
                ),
        ),
        _MessageComposer(
          controller: _inputController,
          enabled: !_isGenerating,
          onSend: _sendMessage,
        ),
      ],
    );
  }
}

class _ResQSplash extends StatelessWidget {
  const _ResQSplash({super.key, required this.isLoading});

  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: DecoratedBox(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: _blue.withAlpha(75),
              blurRadius: 88,
              spreadRadius: 6,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'ResQ',
              style: TextStyle(
                color: _text,
                fontSize: 64,
                height: 1,
                fontWeight: FontWeight.w800,
                letterSpacing: -3,
              ),
            ),
            if (isLoading) ...[
              const SizedBox(height: 28),
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  color: _blue,
                  strokeWidth: 2.5,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'ResQ is mounting local AI engine...',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _text,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.15,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ChatHeader extends StatelessWidget {
  const _ChatHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 62,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: _navy,
        border: Border(bottom: BorderSide(color: _outline, width: 1)),
      ),
      alignment: Alignment.centerLeft,
      child: const Text(
        'ResQ',
        style: TextStyle(
          color: _text,
          fontSize: 21,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        ),
      ),
    );
  }
}

class _WelcomeBanner extends StatelessWidget {
  const _WelcomeBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _outline, width: 1),
      ),
      child: const Row(
        children: [
          _ResQMark(),
          SizedBox(width: 13),
          Expanded(
            child: Text(
              'I am ResQ. Ask your questions.',
              style: TextStyle(
                color: _text,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResQMark extends StatelessWidget {
  const _ResQMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: _blue.withAlpha(32),
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: const Icon(Icons.bolt_rounded, color: _blue, size: 22),
    );
  }
}

class _EmptyConversation extends StatelessWidget {
  const _EmptyConversation();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 44),
        child: Text(
          'Ask about local emergency guidance, water, shelter, or safety.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _mutedText, fontSize: 14, height: 1.5),
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final _ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.84,
        ),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
        decoration: BoxDecoration(
          color: isUser ? _blue : _surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isUser ? 18 : 5),
            bottomRight: Radius.circular(isUser ? 5 : 18),
          ),
          border: isUser ? null : Border.all(color: _outline, width: 1),
        ),
        child: SelectableText(
          message.text,
          style: const TextStyle(color: _text, fontSize: 14, height: 1.45),
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _outline),
        ),
        child: const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2, color: _blue),
        ),
      ),
    );
  }
}

class _MessageComposer extends StatelessWidget {
  const _MessageComposer({
    required this.controller,
    required this.enabled,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 11, 14, 13),
        decoration: const BoxDecoration(
          color: _navy,
          border: Border(top: BorderSide(color: _outline, width: 1)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Container(
                height: 50,
                padding: const EdgeInsets.symmetric(horizontal: 17),
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: _outline, width: 1),
                ),
                alignment: Alignment.center,
                child: TextField(
                  key: const ValueKey<String>('resq-message-input'),
                  controller: controller,
                  enabled: enabled,
                  minLines: 1,
                  maxLines: 1,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => onSend(),
                  style: const TextStyle(color: _text, fontSize: 14),
                  decoration: const InputDecoration(
                    hintText: 'Ask ResQ anything...',
                    hintStyle: TextStyle(color: _mutedText),
                    isCollapsed: true,
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 11),
            _SendButton(enabled: enabled, onPressed: onSend),
          ],
        ),
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({required this.enabled, required this.onPressed});

  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Send message',
      child: GestureDetector(
        key: const ValueKey<String>('resq-send-button'),
        onTap: enabled ? onPressed : null,
        child: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: _blue.withAlpha(110), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: _blue.withAlpha(38),
                blurRadius: 14,
                spreadRadius: 1,
              ),
            ],
          ),
          padding: const EdgeInsets.all(4),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: enabled ? _blue : _blue.withAlpha(120),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.arrow_upward_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
        ),
      ),
    );
  }
}
