import 'package:flutter/material.dart';
import '../models/card_model.dart';

class GameCard extends StatelessWidget {
  final GameCardModel card;
  final VoidCallback onTap;

  const GameCard({super.key, required this.card, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: card.isMatched || card.isFlipped ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: card.isMatched || card.isFlipped
              ? Colors.white
              : Colors.brown[300],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Text(
            card.isFlipped || card.isMatched ? card.emoji : "❓",
            style: const TextStyle(fontSize: 30),
          ),
        ),
      ),
    );
  }
}
