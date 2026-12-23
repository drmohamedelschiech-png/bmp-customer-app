import 'package:flutter/material.dart';

class BranchGallery extends StatelessWidget {
  const BranchGallery({super.key});

  static const images = <String>[
    'assets/ui/branch_1_storefront.jpg',
    'assets/ui/branch_2_shelves.jpg',
    'assets/ui/branch_3_counter.jpg',
    'assets/ui/branch_4_interior.jpg',
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'من فرعنا',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: Color(0xFF10213D),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 105,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: images.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) => ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 140,
                child: Image.asset(images[i], fit: BoxFit.cover),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
