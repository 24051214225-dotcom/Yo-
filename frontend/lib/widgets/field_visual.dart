import 'package:flutter/material.dart';

IconData iconForCategory(String category) {
  switch (category.toLowerCase()) {
    case 'padel':
      return Icons.sports_tennis_rounded;
    case 'minisoccer':
    case 'futsal':
    default:
      return Icons.sports_soccer_rounded;
  }
}

Color colorForCategory(BuildContext context, String category) =>
    Theme.of(context).colorScheme.primary;

class FieldVisual extends StatelessWidget {
  const FieldVisual({
    required this.category,
    this.imageUrl,
    this.height = 130,
    super.key,
  });

  final String category;
  final String? imageUrl;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final color = colorForCategory(context, category);
    final image = imageUrl?.trim();
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: 0.92),
            color.withValues(alpha: 0.68),
          ],
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (image != null && image.startsWith('assets/'))
              Image.asset(
                image,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.expand(),
              )
            else if (image != null && image.startsWith('http'))
              Image.network(
                image,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.expand(),
              ),
            Positioned(
              right: -14,
              top: -30,
              child: Icon(
                iconForCategory(category),
                size: (height ?? 130) * 1.25,
                color: Colors.white.withValues(alpha: 0.13),
              ),
            ),
            Positioned(
              left: 18,
              bottom: 17,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.19),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.32),
                  ),
                ),
                child: Text(
                  category.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
