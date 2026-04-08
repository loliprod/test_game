import 'package:flutter/material.dart';
import 'package:flame/game.dart';
import '../components/bounce_game.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late BounceGame _game;

  @override
  void initState() {
    super.initState();
    _game = BounceGame();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E2C),
      body: SafeArea(
        child: GameWidget(
          game: _game,
          overlayBuilderMap: {
            'StartMenu': (context, BounceGame game) => StartMenuOverlay(game: game),
            'Controls': (context, BounceGame game) => ControlsOverlay(game: game),
            'GameOver': (context, BounceGame game) => GameOverOverlay(game: game),
          },
          initialActiveOverlays: const ['StartMenu'],
        ),
      ),
    );
  }
}

class StartMenuOverlay extends StatefulWidget {
  final BounceGame game;
  const StartMenuOverlay({super.key, required this.game});

  @override
  State<StartMenuOverlay> createState() => _StartMenuOverlayState();
}

class _StartMenuOverlayState extends State<StartMenuOverlay> {
  double _opacity = 0.0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) setState(() => _opacity = 1.0);
    });
  }

  void _onStart() {
    setState(() => _opacity = 0.0);
    Future.delayed(const Duration(milliseconds: 400), () {
      widget.game.startGame();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _opacity,
      duration: const Duration(milliseconds: 400),
      child: Container(
        color: Colors.black87,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'READY TO BOUNCE?',
                style: TextStyle(color: Colors.cyanAccent, fontSize: 32, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15)),
                onPressed: _onStart,
                child: const Text('START GAME', style: TextStyle(fontSize: 20)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ControlsOverlay extends StatefulWidget {
  final BounceGame game;
  const ControlsOverlay({super.key, required this.game});

  @override
  State<ControlsOverlay> createState() => _ControlsOverlayState();
}

class _ControlsOverlayState extends State<ControlsOverlay> {
  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          top: 80, 
          right: 20,
          child: IconButton(
            icon: Icon(
              widget.game.useAccelerometer ? Icons.vibration : Icons.mobile_off,
              color: widget.game.useAccelerometer ? Colors.greenAccent : Colors.white24,
              size: 32,
            ),
            onPressed: () {
              setState(() {
                widget.game.toggleAccelerometer();
              });
            },
          ),
        ),
        Positioned(
          bottom: 20,
          left: 20,
          right: 20,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                iconSize: 64,
                color: Colors.white54,
                icon: const Icon(Icons.arrow_circle_left),
                onPressed: () => widget.game.paddle.moveLeft(),
              ),
              IconButton(
                iconSize: 64,
                color: Colors.white54,
                icon: const Icon(Icons.arrow_circle_right),
                onPressed: () => widget.game.paddle.moveRight(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class GameOverOverlay extends StatefulWidget {
  final BounceGame game;
  const GameOverOverlay({super.key, required this.game});

  @override
  State<GameOverOverlay> createState() => _GameOverOverlayState();
}

class _GameOverOverlayState extends State<GameOverOverlay> {
  double _opacity = 0.0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) setState(() => _opacity = 1.0);
    });
  }

  void _onRestart() {
    setState(() => _opacity = 0.0);
    Future.delayed(const Duration(milliseconds: 400), () {
      widget.game.resetGame();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _opacity,
      duration: const Duration(milliseconds: 400),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.black87,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.cyanAccent, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'GAME OVER',
                style: TextStyle(color: Colors.redAccent, fontSize: 32, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Text(
                'Final Score: ${widget.game.totalScore}',
                style: const TextStyle(color: Colors.white, fontSize: 24),
              ),
              Text(
                'Best Score: ${widget.game.bestScore}',
                style: const TextStyle(color: Colors.yellowAccent, fontSize: 20),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _onRestart,
                child: const Text('RESTART'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}