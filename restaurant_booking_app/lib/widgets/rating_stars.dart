// FILE: lib/widgets/rating_stars.dart
import 'package:flutter/material.dart';

class RatingStars extends StatelessWidget {
  final double rating;
  final double size;
  const RatingStars({super.key, required this.rating, this.size = 16});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        if (i < rating.floor()) {
          return Icon(Icons.star, color: const Color(0xFFFBBF24), size: size);
        } else if (i < rating && rating - i >= 0.5) {
          return Icon(Icons.star_half, color: const Color(0xFFFBBF24), size: size);
        } else {
          return Icon(Icons.star_border, color: const Color(0xFFFBBF24), size: size);
        }
      }),
    );
  }
}
