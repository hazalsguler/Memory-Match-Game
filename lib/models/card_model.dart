class GameCardModel {
  final int id;
  final String emoji;
  bool isFlipped;
  bool isMatched;

  GameCardModel({
    required this.id,
    required this.emoji,
    this.isFlipped = false,
    this.isMatched = false,
  });
}
