// lib/widgets/badge_card.dart

import 'package:flutter/material.dart';

class BadgeCard extends StatelessWidget {
  final String title;
  final String description;
  final String icon;
  final bool isUnlocked;

  const BadgeCard({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    this.isUnlocked = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: isUnlocked ? 2 : 0,
      color: isUnlocked ? Colors.white : Colors.grey[200],
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Text(
              icon,
              style: TextStyle(
                fontSize: 40,
                // Buat ikon jadi abu-abu jika terkunci
                color: isUnlocked ? Colors.black : Colors.grey[400],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: isUnlocked ? Colors.black : Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(
                      color: isUnlocked ? Colors.grey[700] : Colors.grey[500],
                    ),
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