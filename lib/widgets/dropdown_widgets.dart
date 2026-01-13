import 'package:flutter/material.dart';

class DropdownWidgets {
  // Dropdown field widget
  static Widget dropdownField(
    String label,
    List<String> items,
    String? value,
    ValueChanged<String?> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE11D48), width: 2),
          ),
        ),
        items: items
            .map(
              (e) => DropdownMenuItem(
                value: e,
                child: Text(e, overflow: TextOverflow.ellipsis, maxLines: 1),
              ),
            )
            .toList(),
        onChanged: onChanged,
      ),
    );
  }

  // Dynamic Board Dropdown Widget
  static Widget dynamicBoardDropdownField({
    required Map<String, dynamic>? selectedBoard,
    required List<Map<String, dynamic>> boards,
    required bool isLoadingBoards,
    required ValueChanged<Map<String, dynamic>?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<Map<String, dynamic>>(
        initialValue: selectedBoard,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: "Board",
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE11D48), width: 2),
          ),
          suffixIcon: isLoadingBoards
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
        ),
        hint: Text(
          isLoadingBoards ? "Loading boards..." : "Select Board",
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
        ),
        items: boards
            .map(
              (board) => DropdownMenuItem<Map<String, dynamic>>(
                value: board,
                child: Text(
                  board['name'],
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
            )
            .toList(),
        onChanged: isLoadingBoards ? null : onChanged,
      ),
    );
  }

  // Dynamic Medium Dropdown Widget
  static Widget dynamicMediumDropdownField({
    required String? selectedMedium,
    required List<String> mediums,
    required bool isLoadingMediums,
    required Map<String, dynamic>? selectedBoard,
    required ValueChanged<String?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        initialValue: selectedMedium,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: "Medium",
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE11D48), width: 2),
          ),
          suffixIcon: isLoadingMediums
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
        ),
        hint: Text(
          selectedBoard == null
              ? "Select board first"
              : isLoadingMediums
              ? "Loading mediums..."
              : "Select Medium",
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
        ),
        items: mediums
            .map(
              (medium) => DropdownMenuItem<String>(
                value: medium,
                child: Text(
                  medium,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
            )
            .toList(),
        onChanged: (selectedBoard == null || isLoadingMediums)
            ? null
            : onChanged,
      ),
    );
  }

  // Dynamic Class Dropdown Widget
  static Widget dynamicClassDropdownField({
    required String? selectedClass,
    required List<String> classes,
    required bool isLoadingClasses,
    required Map<String, dynamic>? selectedBoard,
    required ValueChanged<String?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        initialValue: selectedClass,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: "Class",
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE11D48), width: 2),
          ),
          suffixIcon: isLoadingClasses
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
        ),
        hint: Text(
          selectedBoard == null
              ? "Select board first"
              : isLoadingClasses
              ? "Loading classes..."
              : "Select Class",
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
        ),
        items: classes
            .map(
              (className) => DropdownMenuItem<String>(
                value: className,
                child: Text(
                  className,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
            )
            .toList(),
        onChanged: (selectedBoard == null || isLoadingClasses)
            ? null
            : onChanged,
      ),
    );
  }

  // Multi-select dropdown field widget
  static Widget multiSelectDropdownField({
    required String label,
    required List<String> items,
    required List<String> selectedItems,
    required ValueChanged<List<String>> onChanged,
    required BuildContext context,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: items.isEmpty
                ? null // Disable tap if no items
                : () => _showMultiSelectDialog(
                    context,
                    label,
                    items,
                    selectedItems,
                    onChanged,
                  ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
              decoration: BoxDecoration(
                border: Border.all(
                  color: items.isEmpty
                      ? Colors.grey.shade300
                      : Colors.grey.shade400,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      items.isEmpty
                          ? "No ${label.toLowerCase()} available"
                          : selectedItems.isEmpty
                          ? "Select $label"
                          : "${selectedItems.length} ${label.toLowerCase()} selected",
                      style: TextStyle(
                        color: items.isEmpty
                            ? Colors.grey.shade500
                            : selectedItems.isEmpty
                            ? Colors.grey.shade600
                            : Colors.black87,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_drop_down,
                    color: items.isEmpty ? Colors.grey.shade400 : null,
                  ),
                ],
              ),
            ),
          ),
          if (selectedItems.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: selectedItems.map((item) {
                return Chip(
                  label: Text(item, style: const TextStyle(fontSize: 12)),
                  backgroundColor: const Color(0xFFE11D48).withOpacity(0.1),
                  deleteIcon: const Icon(Icons.close, size: 16),
                  onDeleted: () {
                    selectedItems.remove(item);
                    onChanged(selectedItems);
                  },
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  // Show multi-select dialog
  static void _showMultiSelectDialog(
    BuildContext context,
    String title,
    List<String> items,
    List<String> selectedItems,
    ValueChanged<List<String>> onChanged,
  ) {
    List<String> tempSelected = List.from(selectedItems);

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text("Select $title"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: items.map((item) {
                return CheckboxListTile(
                  title: Text(item),
                  value: tempSelected.contains(item),
                  activeColor: const Color(0xFFE11D48),
                  onChanged: (bool? value) {
                    setState(() {
                      if (value == true) {
                        tempSelected.add(item);
                      } else {
                        tempSelected.remove(item);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE11D48),
              ),
              onPressed: () {
                onChanged(tempSelected);
                Navigator.pop(context);
              },
              child: const Text("OK", style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}
