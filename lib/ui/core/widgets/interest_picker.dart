import 'package:flutter/material.dart';

import '../../../domain/models/learning_request.dart';
import '../../features/home/view_models/academy_search_view_model.dart' show kSubjects;
import 'choices.dart';
import 'form_bits.dart';

class InterestPicker extends StatelessWidget {
  const InterestPicker({super.key, required this.selected, required this.onToggle});
  final Set<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    Widget group(Iterable<String> options) => Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final label in options)
          PillChip(
            label,
            selected: selected.contains(label),
            onTap: () {
              if (selected.length >= maxProfileInterests && !selected.contains(label)) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('관심 항목은 총 $maxProfileInterests개까지 고를 수 있어요.')));
                return;
              }
              onToggle(label);
            },
          ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel('관심 과목', hint: '· 총 ${selected.length}/$maxProfileInterests개'),
        group(kSubjects),
        const SizedBox(height: 16),
        const FieldLabel('키우고 싶은 역량'),
        group(skillActivities.keys),
      ],
    );
  }
}
