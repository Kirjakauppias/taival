import 'package:flutter/material.dart';

import 'package:taival/app/theme/app_colors.dart';
import 'package:taival/features/events/models/event_category.dart';

/// Tapahtumakategorioiden valintakomponentti.
///
/// Widget ei ylläpidä omaa valintatilaa.
/// CalendarScreen vastaa valittujen kategorioiden hallinnasta.
class EventCategoryFilter extends StatelessWidget {
  const EventCategoryFilter({
    super.key,
    required this.selectedCategories,
    required this.onChanged,
  });

  /// Tällä hetkellä näkyviin valitut kategoriat.
  final Set<EventCategory> selectedCategories;

  /// Kutsutaan, kun kategorioiden valinta muuttuu.
  final ValueChanged<Set<EventCategory>> onChanged;

  /// Kategorian suomenkielinen nimi.
  static String _categoryLabel(EventCategory category) {
    return switch (category) {
      EventCategory.workShift => 'Työvuorot',
      EventCategory.personalA => 'Omat menot',
      EventCategory.personalB => 'Kumppanin menot',
      EventCategory.shared => 'Yhteiset menot',
    };
  }

  /// Kategorian tunnusväri.
  static Color _categoryColor(EventCategory category) {
    return switch (category) {
      EventCategory.workShift => AppColors.workShift,
      EventCategory.personalA => AppColors.personalA,
      EventCategory.personalB => AppColors.personalB,
      EventCategory.shared => AppColors.sharedEvent,
    };
  }

  /// Valitsee tai poistaa yksittäisen kategorian.
  void _toggleCategory(EventCategory category, bool selected) {
    // Luodaan kopio alkuperäisestä joukosta.
    final updated = {...selectedCategories};

    if (selected) {
      updated.add(category);
    } else {
      updated.remove(category);
    }

    // Ilmoitetaan uusi valinta ylemmälle widgetille.
    onChanged(updated);
  }

  /// Valitsee kaikki kategoriat.
  void _selectAll() {
    onChanged(EventCategory.values.toSet());
  }

  /// Poistaa kaikki kategoriavalinnat.
  void _clearAll() {
    onChanged(<EventCategory>{});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final allSelected =
        selectedCategories.length == EventCategory.values.length;

    final noneSelected = selectedCategories.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Näytettävät tapahtumat', style: theme.textTheme.titleMedium),

        const SizedBox(height: 8),

        // Painikkeet rivittyvät myös kapealla näytöllä.
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            TextButton(
              key: const Key('select-all-categories'),
              onPressed: allSelected ? null : _selectAll,
              child: const Text('Valitse kaikki'),
            ),

            TextButton(
              key: const Key('clear-all-categories'),
              onPressed: noneSelected ? null : _clearAll,
              child: const Text('Poista valinnat'),
            ),
          ],
        ),

        const SizedBox(height: 8),

        // Kategorioiden valintapainikkeet.
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final category in EventCategory.values)
              FilterChip(
                key: Key('category-filter-${category.name}'),

                label: Text(_categoryLabel(category)),

                // Värillinen kategorian tunniste.
                avatar: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: _categoryColor(category),
                    shape: BoxShape.circle,
                  ),
                ),

                selected: selectedCategories.contains(category),
                showCheckmark: false,

                onSelected: (selected) {
                  _toggleCategory(category, selected);
                },
              ),
          ],
        ),
      ],
    );
  }
}
