import 'package:material_ui/material_ui.dart';

/// Icons a category can use. Kept const so icon tree-shaking works.
const categoryIcons = <IconData>[
  Icons.local_grocery_store_outlined,
  Icons.restaurant_outlined,
  Icons.directions_car_outlined,
  Icons.local_gas_station_outlined,
  Icons.shopping_bag_outlined,
  Icons.bolt_outlined,
  Icons.local_hospital_outlined,
  Icons.movie_outlined,
  Icons.flight_outlined,
  Icons.label_outline,
  Icons.home_outlined,
  Icons.school_outlined,
  Icons.pets_outlined,
  Icons.fitness_center_outlined,
  Icons.card_giftcard_outlined,
  Icons.work_outline,
];

IconData iconFor(int codePoint) => categoryIcons.firstWhere(
      (i) => i.codePoint == codePoint,
      orElse: () => Icons.label_outline,
    );
