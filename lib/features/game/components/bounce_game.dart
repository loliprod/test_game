import 'dart:async';
import 'dart:math';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame/collisions.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sensors_plus/sensors_plus.dart';

enum BonusType { expandPaddle, slowMotion }

class BounceGame extends FlameGame with HasCollisionDetection, PanDetector {
  late Paddle paddle;
  int totalScore = 0;
  int bestScore = 0;
  double timeLeft = 60.0;
  
  bool isGameStarted = false;
  bool isGameOver = false;
  bool useAccelerometer = true;

  late TextComponent scoreText;
  late TextComponent timerText;
  double spawnTimer = 0.0;
  double bonusTimer = 0.0;
  double globalSpeedMultiplier = 1.0;

  StreamSubscription<AccelerometerEvent>? _accelSubscription;

  @override
  Color backgroundColor() => const Color(0xFF1E1E2C);

  @override
  Future<void> onLoad() async {
    final prefs = await SharedPreferences.getInstance();
    bestScore = prefs.getInt('best_score') ?? 0;

    _initGameComponents();
    pauseEngine();

    _accelSubscription = accelerometerEventStream().listen((AccelerometerEvent event) {
      if (isGameStarted && !isGameOver && useAccelerometer) {
        paddle.position.x -= event.x * 3.5; 
        paddle.clampPosition(size.x);
      }
    });
  }

  void _initGameComponents() {
    scoreText = TextComponent(
      text: 'Score: 0',
      position: Vector2(20, 40),
      textRenderer: TextPaint(style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
      priority: 100, 
    );
    add(scoreText);

    timerText = TextComponent(
      text: 'Time: 60',
      position: Vector2(size.x - 120, 40),
      textRenderer: TextPaint(style: const TextStyle(color: Colors.redAccent, fontSize: 24, fontWeight: FontWeight.bold)),
      priority: 100,
    );
    add(timerText);

    paddle = Paddle(Vector2(size.x / 2, size.y - 120));
    add(paddle);
    add(ScreenHitbox());
  }

  void startGame() {
    isGameStarted = true;
    overlays.remove('StartMenu');
    overlays.add('Controls');
    resumeEngine();
  }

  void toggleAccelerometer() {
    useAccelerometer = !useAccelerometer;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!isGameStarted || isGameOver) return;

    timeLeft -= dt;
    timerText.text = 'Time: ${timeLeft.ceil()}';

    if (timeLeft <= 0) {
      triggerGameOver();
      return;
    }

    spawnTimer += dt;
    if (spawnTimer > 2.5) {
      add(Ball(Vector2(Random().nextDouble() * (size.x - 60) + 30, 80)));
      spawnTimer = 0.0;
    }

    bonusTimer += dt;
    if (bonusTimer > 10.0) {
      add(Bonus(Vector2(Random().nextDouble() * (size.x - 60) + 30, 0)));
      bonusTimer = 0.0;
    }
  }

  void addScore(int points) {
    totalScore += points;
    scoreText.text = 'Score: $totalScore';
  }

  Future<void> triggerGameOver() async {
    isGameOver = true;
    overlays.remove('Controls');

    final bonusesOnScreen = children.whereType<Bonus>().toList();
    for (final bonus in bonusesOnScreen) {
      bonus.removeFromParent();
    }

    final ballsOnScreen = children.whereType<Ball>().toList();
    for (final ball in ballsOnScreen) {
      if (ball.isMounted) {
        totalScore += ball.bounces;
        scoreText.text = 'Score: $totalScore';
        ball.removeFromParent();
        await Future.delayed(const Duration(milliseconds: 300));
      }
    }

    final prefs = await SharedPreferences.getInstance();
    if (totalScore > bestScore) {
      bestScore = totalScore;
      await prefs.setInt('best_score', bestScore);
    }

    overlays.add('GameOver');
    pauseEngine(); 
  }

  void resetGame() {
    children.whereType<Ball>().forEach((b) => b.removeFromParent());
    children.whereType<Bonus>().forEach((b) => b.removeFromParent());
    
    totalScore = 0;
    timeLeft = 60.0;
    globalSpeedMultiplier = 1.0;
    isGameOver = false;
    isGameStarted = false;
    paddle.size.x = 120;
    scoreText.text = 'Score: 0';
    timerText.text = 'Time: 60';
    
    overlays.remove('GameOver');
    overlays.add('StartMenu');
    pauseEngine(); 
  }

  @override
  void onPanUpdate(DragUpdateInfo info) {
    if (!isGameStarted || isGameOver) return;
    paddle.position.x += info.delta.global.x;
    paddle.clampPosition(size.x);
  }

  @override
  void onRemove() {
    _accelSubscription?.cancel();
    super.onRemove();
  }
}

class Paddle extends PositionComponent with CollisionCallbacks {
  Paddle(Vector2 position) : super(position: position, size: Vector2(120, 24), anchor: Anchor.center, priority: 10);

  @override
  Future<void> onLoad() async {
    add(RectangleHitbox());
  }

  void moveLeft() {
    position.x -= 30;
    clampPosition((parent as BounceGame).size.x);
  }

  void moveRight() {
    position.x += 30;
    clampPosition((parent as BounceGame).size.x);
  }

  void clampPosition(double screenWidth) {
    position.x = position.x.clamp(size.x / 2, screenWidth - size.x / 2);
  }

  @override
  void render(Canvas canvas) {
    final rrect = RRect.fromRectAndRadius(size.toRect(), const Radius.circular(12));
    canvas.drawRRect(rrect, Paint()..color = Colors.cyanAccent);
  }
}

class Bonus extends PositionComponent with CollisionCallbacks, HasGameReference<BounceGame> {
  late BonusType type;

  Bonus(Vector2 position) : super(position: position, size: Vector2(30, 30), anchor: Anchor.center) {
    type = Random().nextBool() ? BonusType.expandPaddle : BonusType.slowMotion;
  }

  @override
  Future<void> onLoad() async {
    add(RectangleHitbox());
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (game.isGameOver) return;
    
    position.y += 100 * dt;
    if (position.y > game.size.y) removeFromParent();
  }

  @override
  void onCollisionStart(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);
    if (other is Paddle) {
      if (type == BonusType.expandPaddle) {
        other.size.x = min(other.size.x + 60, game.size.x - 40);
      } else {
        game.globalSpeedMultiplier = 0.5;
        Future.delayed(const Duration(seconds: 5), () => game.globalSpeedMultiplier = 1.0);
      }
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final color = type == BonusType.expandPaddle ? Colors.greenAccent : Colors.purpleAccent;
    canvas.drawRect(size.toRect(), Paint()..color = color);
    final text = type == BonusType.expandPaddle ? '< >' : 'SLOW';
    TextPaint(style: const TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.bold))
        .render(canvas, text, Vector2(2, 8));
  }
}

class Ball extends PositionComponent with CollisionCallbacks, HasGameReference<BounceGame> {
  Vector2 velocity;
  int bounces = 0;
  late TextComponent bounceText;

  Ball(Vector2 position)
      : velocity = Vector2((Random().nextDouble() - 0.5) * 300, 200),
        super(position: position, size: Vector2(46, 46), anchor: Anchor.center);

  @override
  Future<void> onLoad() async {
    add(CircleHitbox());
    bounceText = TextComponent(
      text: bounces.toString(),
      position: Vector2(size.x / 2, size.y / 2),
      anchor: Anchor.center,
      textRenderer: TextPaint(style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
    );
    add(bounceText);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (game.isGameOver) return;
    
    position += (velocity * game.globalSpeedMultiplier) * dt;

    if (position.x <= size.x / 2) {
      velocity.x = velocity.x.abs();
      position.x = size.x / 2 + 1;
    } else if (position.x >= game.size.x - size.x / 2) {
      velocity.x = -velocity.x.abs();
      position.x = game.size.x - size.x / 2 - 1;
    }
    
    if (position.y <= size.y / 2) {
      velocity.y = velocity.y.abs();
      position.y = size.y / 2 + 1;
    }

    if (position.y > game.size.y + 50) {
      game.addScore(bounces);
      removeFromParent();
    }
  }

  @override
  void onCollisionStart(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);
    
    if (other is Paddle) {
      velocity.y = -velocity.y.abs() * 1.05;
      velocity.x += (Random().nextDouble() - 0.5) * 150; 
      bounces++;
      bounceText.text = bounces.toString();
    } else if (other is Ball) {
      final collisionNormal = (position - other.position).normalized();
      velocity = collisionNormal * velocity.length;
      position += collisionNormal * 2;
    }
  }

  @override
  void render(Canvas canvas) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [Colors.orangeAccent.shade100, Colors.deepOrange],
        center: const Alignment(-0.3, -0.3),
        radius: 0.8,
      ).createShader(size.toRect());

    canvas.drawCircle(Offset(size.x / 2, size.y / 2), size.x / 2, paint);
  }
}