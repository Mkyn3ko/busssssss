import 'package:flutter/material.dart';

class BigCardImageSlide extends StatelessWidget {
  final List<String> images;
  const BigCardImageSlide({super.key, required this.images});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 200,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: images.length,
        itemBuilder: (context, index) => Padding(
          padding: const EdgeInsets.only(right: 8.0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(images[index], fit: BoxFit.cover, width: 300),
          ),
        ),
      ),
    );
  }
}