import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:provider/provider.dart';
import '../models/enums.dart';
import '../providers/app_provider.dart';
import '../services/ai_service.dart';
import '../utils/date_time_utils.dart';

class _Msg {
  final String role; // user | model
  final String text;
  const _Msg(this.role, this.text);
}

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});
  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final _service = AiService();
  final List<_Msg> _messages = [
    const _Msg('model',
        "Hi! I'm your MediRemind AI assistant. I can help you understand your medicine schedule, improve adherence, and use this app. (I can't diagnose or prescribe.)"),
  ];
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String _buildContext(AppProvider app) {
    final meds = app.medicines.where((m) => m.isActive).toList();
    final buf = StringBuffer();
    buf.writeln('Date: ${DT.fmtDate(DateTime.now())}');
    buf.writeln('Profile name: ${app.profile.name.isEmpty ? 'not set' : app.profile.name}');
    buf.writeln('Active medicines (${meds.length}):');
    for (final m in meds.take(20)) {
      final times = m.reminderTimes.map((t) => DT.fmtMinutes(t.minutesOfDay)).join(', ');
      buf.writeln('- ${m.name} | ${m.dosage.isEmpty ? m.type.label : m.dosage} | times: $times | ${m.frequency} | instructions: ${m.instructions.isEmpty ? 'none' : m.instructions}');
    }
    final today = app.todayDoses;
    final taken = today.where((d) => d.status.name == 'taken').length;
    final missed = today.where((d) => d.status.name == 'missed').length;
    final upcoming = today.where((d) => d.status.name == 'upcoming').length;
    buf.writeln('Today summary: taken=$taken missed=$missed upcoming=$upcoming total=${today.length}');
    final next = app.nextDose;
    if (next != null) {
      buf.writeln('Next dose: ${next.medicineName} at ${DT.fmtMinutes(next.scheduledMinutes)}');
    }
    return buf.toString();
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty || _sending) return;
    final app = context.read<AppProvider>();
    final key = app.geminiApiKey;
    setState(() {
      _messages.add(_Msg('user', text));
      _sending = true;
      _controller.clear();
    });
    _scrollToEnd();

    try {
      final history = _messages
          .where((m) => m.text.isNotEmpty)
          .take(_messages.length - 1) // exclude the message we just added? keep context
          .map((m) => {'role': m.role, 'text': m.text})
          .toList();
      // keep last 10 turns to limit size
      final trimmed = history.length > 10 ? history.sublist(history.length - 10) : history;
      final reply = await _service.send(
        apiKey: key,
        userMessage: text,
        history: trimmed,
        context: _buildContext(app),
      );
      if (!mounted) return;
      setState(() => _messages.add(_Msg('model', reply)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _messages.add(_Msg('model', 'Error: ${e.toString().replaceFirst('Exception: ', '')}')));
    } finally {
      if (mounted) setState(() => _sending = false);
      _scrollToEnd();
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(_scroll.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    });
  }

  Future<void> _editApiKey() async {
    final app = context.read<AppProvider>();
    final c = TextEditingController(text: app.geminiApiKey);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Gemini API key'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Paste your Gemini API key from Google AI Studio. It is stored locally on this device.', style: TextStyle(fontSize: 13)),
          const SizedBox(height: 12),
          TextField(controller: c, decoration: const InputDecoration(labelText: 'API key', border: OutlineInputBorder()), obscureText: true),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (saved == true) {
      await app.setGeminiApiKey(c.text.trim());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('API key saved')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final hasKey = app.geminiApiKey.trim().isNotEmpty;
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Assistant'),
        actions: [
          IconButton(icon: Icon(hasKey ? Icons.key : Icons.key_off_outlined), tooltip: 'Gemini API key', onPressed: _editApiKey),
          IconButton(icon: const Icon(Icons.delete_outline), tooltip: 'Clear chat', onPressed: () => setState(() { _messages.removeRange(1, _messages.length); })),
        ],
      ),
      body: Column(children: [
        Container(
          width: double.infinity,
          color: isDark ? const Color(0xFF3A2F00) : const Color(0xFFFFF8E6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text('AI gives general info only. Not medical advice. For emergencies contact a doctor.',
              style: TextStyle(fontSize: 12, color: isDark ? const Color(0xFFFFE082) : const Color(0xFF7A5A00))),
        ),
        if (!hasKey)
          MaterialBanner(
            content: const Text('Add your Gemini API key to enable AI responses.'),
            leading: Icon(Icons.auto_awesome, color: scheme.primary),
            actions: [TextButton(onPressed: _editApiKey, child: const Text('Add key'))],
          ),
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.all(12),
            itemCount: _messages.length + (_sending ? 1 : 0),
            itemBuilder: (context, i) {
              if (_sending && i == _messages.length) {
                return Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text('Thinking...', style: TextStyle(color: scheme.onSurfaceVariant)),
                  ),
                );
              }
              final m = _messages[i];
              final isUser = m.role == 'user';
              return Align(
                alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isUser
                        ? scheme.primary
                        : (isDark
                            ? const Color(0xFF252525)
                            : Colors.white),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isUser
                          ? Colors.transparent
                          : (isDark
                              ? const Color(0xFF444444)
                              : const Color(0xFFE0E0E0)),
                    ),
                  ),
                  child: isUser
                      ? Text(m.text, style: TextStyle(color: scheme.onPrimary))
                      : MarkdownBody(
                          data: m.text,
                          selectable: true,
                          styleSheet: MarkdownStyleSheet(
                            p: TextStyle(
                              fontSize: 15,
                              height: 1.5,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF202124),
                            ),
                            listBullet: TextStyle(
                              fontSize: 15,
                              color: isDark ? Colors.white : Colors.black,
                            ),
                            strong: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : Colors.black,
                            ),
                            em: TextStyle(
                              fontStyle: FontStyle.italic,
                              color: isDark ? Colors.white : Colors.black,
                            ),
                            code: TextStyle(
                              fontSize: 13,
                              color: isDark ? Colors.white : Colors.black,
                              backgroundColor: isDark
                                  ? const Color(0xFF383838)
                                  : const Color(0xFFF0F0F0),
                            ),
                            blockquoteDecoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF383838)
                                  : const Color(0xFFF0F0F0),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                ),
              );
            },
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(children: [
            _chip('What should I take next?'),
            _chip('How can I improve adherence?'),
            _chip('Summarize my medicines'),
            _chip('Tips for not missing doses'),
          ]),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
            child: Row(children: [
              Expanded(child: TextField(
                controller: _controller,
                minLines: 1, maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: const InputDecoration(hintText: 'Ask about your medicines...', border: OutlineInputBorder()),
              )),
              const SizedBox(width: 8),
              IconButton.filled(onPressed: _sending ? null : () => _send(), icon: const Icon(Icons.send_rounded)),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _chip(String label) => Padding(
        padding: const EdgeInsets.only(right: 6, bottom: 4),
        child: ActionChip(label: Text(label, style: const TextStyle(fontSize: 12)), onPressed: () => _send(label)),
      );
}
