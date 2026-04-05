import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ConfigPage extends StatefulWidget {
  const ConfigPage({super.key});

  @override
  State<ConfigPage> createState() => _ConfigPageState();
}

class _ConfigPageState extends State<ConfigPage> {
  final TextEditingController _controller = TextEditingController();

  Future<void> _saveCodeAndNavigate() async {
    final code = _controller.text.trim();
    if (code.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('userCode', code);

    // Replace this with your actual login screen route
    Navigator.pushReplacementNamed(context, '/login');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Enter Configuration Code')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _controller,
              decoration: const InputDecoration(
                labelText: 'Code',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saveCodeAndNavigate,
              child: const Text('Save and Continue'),
            ),
          ],
        ),
      ),
    );
  }
}
