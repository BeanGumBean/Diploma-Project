import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';
import '../voice_service.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
//import 'package:uuid/uuid.dart';

class AIScreen extends StatefulWidget {
  const AIScreen({super.key});
  @override
  State<AIScreen> createState() => _AIScreenState();
}

class _AIScreenState extends State<AIScreen> {
  final VoiceService _voiceService = VoiceService();
  final List<String> _messages = [];
  final TextEditingController _controller = TextEditingController();
  bool _isListening = false;
  late String sessionId;

  @override
  void initState() {
    super.initState();
    sessionId = Supabase.instance.client.auth.currentUser!.id;
    _voiceService.init();
    _addMessage('Olezha: Привет! Чем могу помочь?');
    _voiceService.speak('Привет! Чем могу помочь?');
  }

  void _addMessage(String message) {
    setState(() => _messages.add(message));
  }

  Future<void> _sendMessage(String input) async {
    final text = input.trim();
    if (text.isEmpty) return;
    _addMessage('Вы: $text');
    _controller.clear();

    final response = await http.post(
      Uri.parse('https://xrnzlsusxbzzsygchdvc.supabase.co/functions/v1/ai-chat'),
      headers: {
        'Authorization': 'Bearer ${Supabase.instance.client.auth.currentSession?.accessToken}',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'prompt': input,
        'session_id': sessionId
        }),
    );

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      final aiReply = body['text'];
      final returndeSessionid = body['session_id'] as String?;
      _addMessage('Olezha: $aiReply');
      _voiceService.speak(aiReply);

      if (returndeSessionid != null && returndeSessionid != sessionId) {
        sessionId = returndeSessionid;
      }
    } else {
      _addMessage('Olezha: Ошибка. Попробуйте снова.');
    }
  }

  void _toggleListening() {
    if (_isListening) {
      _voiceService.stopListening();
      setState(() => _isListening = false);
    } else {
      _voiceService.startListening(
        onTemporaryResult: (text) {
          setState(() {
          _controller.text = text;
          _controller.selection = TextSelection.fromPosition(
            TextPosition(offset: _controller.text.length),
          );
          });
        },
        onFinalResult: (text) {
          // if (text.trim().isNotEmpty) {
          //   _sendMessage(text); 
          // }
          setState(() => _isListening = false);
        },
      );
      setState(() => _isListening = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppHeader(title: 'Olezha', onBack: () => {
        _voiceService.speak(''),
        Navigator.pop(context)
      }),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              itemCount: _messages.length,
              itemBuilder: (context, index) => ListTile(title: Text(_messages[index])),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: InputField(controller: _controller, hint: 'Введите сообщение...', onSumbit: _sendMessage, label: ''),
                ),
                IconButton(
                  icon: Icon(_isListening ? Icons.stop : Icons.mic), iconSize: 32,
                  onPressed: _toggleListening,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}