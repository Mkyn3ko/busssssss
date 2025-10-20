import 'package:flutter/material.dart';
import '../constants.dart';

class RestaurantInfoMediumCard extends StatelessWidget {
  final String image;
  final String name;
  final String location;
  final int delivertTime;
  final double rating;
  final VoidCallback press;

  const RestaurantInfoMediumCard({
    super.key,
    required this.image,
    required this.name,
    required this.location,
    required this.delivertTime,
    required this.rating,
    required this.press,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: press,
      child: Container(
        width: 200,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.white,
          boxShadow: [BoxShadow(blurRadius: 4, color: Colors.grey.withOpacity(0.2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              child: Image.asset(image, height: 120, width: double.infinity, fit: BoxFit.cover),
            ),
            Padding(
              padding: const EdgeInsets.all(defaultPadding / 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: Theme.of(context).textTheme.titleMedium),
                  Text(location, style: Theme.of(context).textTheme.bodySmall),
                  Row(
                    children: [
                      const Icon(Icons.star, color: Colors.yellow, size: 16),
                      Text('$rating'),
                      const SizedBox(width: 8),
                      Text('$delivertTime min'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}