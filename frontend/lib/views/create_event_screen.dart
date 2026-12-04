// Event creation form, including time selection and map-based location picking.
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:socialu/providers/event_provider.dart';
import 'package:socialu/services/nominatim_service.dart';
import 'package:socialu/views/map_location_picker_screen.dart';
import 'package:socialu/widgets/create_event_form_widgets.dart';

/// A screen with a form for creating a new event.
/// On submit it creates the event through EventProvider -> EventRepository -> ApiService.
class CreateEventScreen extends StatefulWidget {
  /// If opened from the calendar, the selected day is pre-filled.
  final DateTime? initialDate;

  const CreateEventScreen({super.key, this.initialDate});

  @override
  State<CreateEventScreen> createState() => _CreateEventScreenState();
}

/// Holds form input, picker results, and submission progress for a new event.
class _CreateEventScreenState extends State<CreateEventScreen> {
  final _formKey = GlobalKey<FormState>();

  final _subjectController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();

  late DateTime _selectedDate;
  TimeOfDay _startTime = const TimeOfDay(hour: 12, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 13, minute: 0);

  bool _isLoading = false;
  bool _isResolvingLocation = false;

  LatLng? _selectedLocation;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate ?? DateTime.now();
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  /// Encodes picker time in the API's `HH:mm` event format.
  String _formatTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  /// Encodes picker dates in the API's `yyyy-MM-dd` event format.
  String _formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

  /// Keeps selected coordinates readable if address resolution cannot succeed.
  String _formatCoordinates(LatLng point) {
    return '${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}';
  }

  /// Requests a coordinate from the map and attempts to resolve its address.
  Future<void> _pickLocationFromMap() async {
    // Open the map picker and wait for a selected coordinate to come back.
    final picked = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) =>
            MapLocationPickerScreen(initialLocation: _selectedLocation),
      ),
    );

    if (picked == null) {
      return;
    }

    setState(() {
      _selectedLocation = picked;
      _isResolvingLocation = true;
      _locationController.text = _formatCoordinates(picked);
    });

    try {
      // Convert coordinates into a readable address, but keep coordinates as fallback.
      final resolvedLocation = await NominatimService.reverseGeocode(picked);

      if (!mounted) {
        return;
      }

      setState(() {
        _locationController.text =
            resolvedLocation ?? _formatCoordinates(picked);
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not resolve a place name. Using coordinates.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isResolvingLocation = false;
        });
      }
    }
  }

  /// Opens the calendar date dialog and stores a confirmed date.
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  /// Opens the start-time picker and stores a confirmed time.
  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime,
    );
    if (picked != null) setState(() => _startTime = picked);
  }

  /// Opens the end-time picker and stores a confirmed time.
  Future<void> _pickEndTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _endTime,
    );
    if (picked != null) setState(() => _endTime = picked);
  }

  /// Validates fields and time ordering before creating the event.
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    // Validate time order before sending anything to the backend.
    if (_minutes(_endTime) <= _minutes(_startTime)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End time must be after start time.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Build the API payload from the validated form fields.
      await context.read<EventProvider>().createEvent({
        'subject': _subjectController.text.trim(),
        'description': _descriptionController.text.trim(),
        'location': _locationController.text.trim(),
        'date': _formatDate(_selectedDate),
        'time_start': _formatTime(_startTime),
        'time_end': _formatTime(_endTime),
      });

      if (mounted) {
        // Return true so the previous screen can refresh its event list.
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Event created!')));
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to create event: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New Event')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CreateEventTextField(
                  controller: _subjectController,
                  label: 'Title',
                  // Simple non-empty validation for the required title field.
                  // The validator returns a string error message if validation fails, or null if it passes.
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                CreateEventTextField(
                  controller: _descriptionController,
                  label: 'Description',
                  maxLines: 3,
                ),
                const SizedBox(height: 12),
                CreateEventLocationField(
                  controller: _locationController,
                  selectedLocation: _selectedLocation,
                  formatCoordinates: _formatCoordinates,
                  isResolvingLocation: _isResolvingLocation,
                  onPickLocation: _pickLocationFromMap,
                  // Simple non-empty validation for the required location field.
                  // The validator returns a string error message if validation fails, or null if it passes.
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 20),
                CreateEventPickerTile(
                  icon: Icons.calendar_today,
                  label: 'Date',
                  value: _formatDate(_selectedDate),
                  onTap: _pickDate,
                ),
                const SizedBox(height: 8),
                CreateEventPickerTile(
                  icon: Icons.access_time,
                  label: 'Start',
                  value: _formatTime(_startTime),
                  onTap: _pickStartTime,
                ),
                const SizedBox(height: 8),
                CreateEventPickerTile(
                  icon: Icons.access_time_filled,
                  label: 'End',
                  value: _formatTime(_endTime),
                  onTap: _pickEndTime,
                ),
                const SizedBox(height: 32),
                CreateEventSubmitButton(
                  isLoading: _isLoading,
                  onSubmit: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
