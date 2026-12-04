import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:socialu/theme/app_theme.dart';

/// Styled text entry shared by fields in the event-creation form.
class CreateEventTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final int maxLines;
  final String? Function(String?)? validator;

  const CreateEventTextField({
    super.key,
    required this.controller,
    required this.label,
    this.maxLines = 1,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      validator: validator,
      style: TextStyle(color: colorScheme.onSurface),
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

/// Read-only location field that opens map selection and shows resolution state.
class CreateEventLocationField extends StatelessWidget {
  final TextEditingController controller;
  final LatLng? selectedLocation;
  final String Function(LatLng) formatCoordinates;
  final bool isResolvingLocation;
  final VoidCallback onPickLocation;
  final String? Function(String?)? validator;

  const CreateEventLocationField({
    super.key,
    required this.controller,
    required this.selectedLocation,
    required this.formatCoordinates,
    required this.isResolvingLocation,
    required this.onPickLocation,
    required this.validator,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return TextFormField(
      controller: controller,
      readOnly: true,
      validator: validator,
      onTap: onPickLocation,
      style: TextStyle(color: colorScheme.onSurface),
      decoration: InputDecoration(
        labelText: 'Location',
        hintText: 'Select on map',
        helperText: selectedLocation == null
            ? null
            : 'Picked: ${formatCoordinates(selectedLocation!)}',
        suffixIcon: IconButton(
          onPressed: isResolvingLocation ? null : onPickLocation,
          icon: isResolvingLocation
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.map_outlined),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

/// Tappable form row used for date and time picker values.
class CreateEventPickerTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  const CreateEventPickerTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: context.appSurfaceAlt,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: context.appMutedText, size: 20),
            const SizedBox(width: 12),
            Text(label, style: TextStyle(color: context.appMutedText)),
            const Spacer(),
            Text(
              value,
              style: TextStyle(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Creation action button that switches to progress feedback while submitting.
class CreateEventSubmitButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onSubmit;

  const CreateEventSubmitButton({
    super.key,
    required this.isLoading,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ElevatedButton(
      onPressed: isLoading ? null : onSubmit,
      style: ElevatedButton.styleFrom(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: isLoading
          ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Text(
              'Create Event',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
    );
  }
}
