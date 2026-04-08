import 'package:flutter/material.dart';

class ApiResultScreen extends StatelessWidget {
  final String resultText;
  const ApiResultScreen({super.key, required this.resultText});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('API Result')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: TextField(
            controller: TextEditingController(text: resultText),
            readOnly: true,
            maxLines: 5,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              labelText: 'Content',
            ),
          ),
        ),
      ),
    );
  }
}