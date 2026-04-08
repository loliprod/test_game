import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../api_result/api_result_screen.dart';
import '../game/screens/game_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _initApp();
  }

  Future<void> _initApp() async {
    final prefs = await SharedPreferences.getInstance();
    final isFirstLaunch = prefs.getBool('isFirstLaunch') ?? true;

    if (isFirstLaunch) {
      try {
        final dio = Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 5),
        ));
        
        // Посилання з оригінального ТЗ
        final response = await dio.get('https://ybotm4mn5d.execute-api.eu-central-1.amazonaws.com/testing');
        
        String responseText = '';
        if (response.data != null) {
          if (response.data is Map || response.data is List) {
            responseText = jsonEncode(response.data); 
          } else {
            responseText = response.data.toString();
          }
        } else {
          responseText = '{"result": "Empty response"}';
        }
        
        await prefs.setBool('isFirstLaunch', false);
        await prefs.setString('app_mode', 'text');
        await prefs.setString('api_result', responseText);
        
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => ApiResultScreen(resultText: responseText)),
          );
        }
      } catch (e) {
        // Якщо сервер лежить або видає 403 - відкриваємо гру згідно з ТЗ
        await prefs.setBool('isFirstLaunch', false);
        await prefs.setString('app_mode', 'game');
        
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const GameScreen()),
          );
        }
      }
    } else {
      final mode = prefs.getString('app_mode');
      if (mode == 'text') {
        final text = prefs.getString('api_result') ?? '{"result":"test"}';
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => ApiResultScreen(resultText: text)),
          );
        }
      } else {
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const GameScreen()),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF1E1E2C),
      body: Center(
        child: CircularProgressIndicator(color: Colors.cyanAccent),
      ),
    );
  }
}