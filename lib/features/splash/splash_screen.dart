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
        final dio = Dio();
        final response = await dio.get('https://ybotm4mn5d.execute-api.eu-central-1.amazonaws.com/testing');
        
        await prefs.setBool('isFirstLaunch', false);
        await prefs.setString('app_mode', 'text');
        await prefs.setString('api_result', response.data.toString());
        
        if (mounted) _navigateToText(response.data.toString());
      } catch (e) {
        await prefs.setBool('isFirstLaunch', false);
        await prefs.setString('app_mode', 'game');
        
        if (mounted) _navigateToGame();
      }
    } else {
      final mode = prefs.getString('app_mode');
      if (mode == 'text') {
        final text = prefs.getString('api_result') ?? '{"result":"test"}';
        if (mounted) _navigateToText(text);
      } else {
        if (mounted) _navigateToGame();
      }
    }
  }

  void _navigateToText(String text) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => ApiResultScreen(resultText: text)),
    );
  }

  void _navigateToGame() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const GameScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: CircularProgressIndicator(color: Colors.greenAccent),
      ),
    );
  }
}