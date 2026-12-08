import 'package:flutter/material.dart';
import '../models/location_model.dart';
import 'food_style.dart';

/// Tugas 3: detail tempat saat marker diketuk.
class PlaceDetailSheet extends StatelessWidget {
  const PlaceDetailSheet({super.key, required this.location});

  final LocationModel location;

  @override
  Widget build(BuildContext context) {
    final style = FoodStyle.of(location);
    final hasDesc = location.description.trim().isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: style.color.withValues(alpha: 0.15),
                child: Icon(style.icon, color: style.color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  location.name,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(style.label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 16),
          Text('Deskripsi', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(
            hasDesc ? location.description : 'Belum ada deskripsi.',
            style: TextStyle(color: hasDesc ? null : Colors.grey),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.place, size: 16, color: Colors.grey),
              const SizedBox(width: 4),
              Text(
                '${location.latitude.toStringAsFixed(5)}, '
                '${location.longitude.toStringAsFixed(5)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
