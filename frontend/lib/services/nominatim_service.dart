// Geocoding service for turning map search text into location suggestions.
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

/// Resolves coordinates into displayable addresses using OpenStreetMap data.
class NominatimService {
  static const String _baseUrl = 'https://nominatim.openstreetmap.org';

  /// Returns a concise address for [point], or a display name as fallback.
  static Future<String?> reverseGeocode(LatLng point) async {
    final uri = Uri.parse(
      '$_baseUrl/reverse'
      '?format=jsonv2'
      '&lat=${point.latitude}'
      '&lon=${point.longitude}'
      '&zoom=18'
      '&addressdetails=1',
    );

    final response = await http.get(
      uri,
      headers: const {
        'User-Agent': 'SocialU/1.0',
        'Accept': 'application/json',
      },
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Reverse geocoding failed: ${response.statusCode}');
    }

    final data = jsonDecode(response.body);
    if (data is! Map<String, dynamic>) {
      return null;
    }

    final address = data['address'];
    if (address is Map<String, dynamic>) {
      final parts = <String>[
        // Extract relevant address components in order of specificity for a concise display.
        for (final key in const [
          'road',
          'pedestrian',
          'suburb',
          'neighbourhood',
          'city',
          'town',
          'village',
          'municipality',
          'state',
        ])
          // Only include non-empty fields to avoid showing blank components in the address.
          if ((address[key] ?? '').toString().trim().isNotEmpty)
            (address[key] ?? '').toString().trim(),
      ];

      if (parts.isNotEmpty) {
        // Avoid showing duplicated fields, for example identical city and municipality.
        final uniqueParts = <String>[];
        for (final part in parts) {
          if (!uniqueParts.contains(part)) {
            uniqueParts.add(part);
          }
        }
        return uniqueParts.join(', ');
      }
    }

    final displayName = data['display_name']?.toString().trim();
    if (displayName != null && displayName.isNotEmpty) {
      return displayName;
    }

    return null;
  }
}
