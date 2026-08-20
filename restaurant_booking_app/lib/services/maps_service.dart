import 'package:url_launcher/url_launcher.dart';
import 'package:geocoding/geocoding.dart' as geo;
class MapsService {
  /// Opens Google Maps navigation to the given coordinates.
  /// Falls back to a search by address if no coordinates available.




  static Future<geo.Location?> getCoordinatesFromAddress(
      String address) async {
    try {
      final geocoding = geo.Geocoding();

      final List<geo.Location> locations =
      await geocoding.locationFromAddress(address);

      if (locations.isEmpty) return null;

      return locations.first;
    } catch (e) {
      print("Geocoding Error: $e");
      return null;
    }
  }


  static Future<void> openLocation({
    double? latitude,
    double? longitude,
    String? googleMapsUrl,
    String? address,
    String? label,
  }) async {
    Uri uri;

    if (googleMapsUrl != null && googleMapsUrl.isNotEmpty) {
      // Use the custom URL set by the admin
      uri = Uri.parse(googleMapsUrl);
    } else if (latitude != null && longitude != null) {
      // Deep-link to Google Maps with coordinates + label
      final encodedLabel = Uri.encodeComponent(label ?? 'Restaurant');
      uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude&query_place_id=$encodedLabel',
      );
    } else if (address != null && address.isNotEmpty) {
      // Fall back to address search
      final encodedAddress = Uri.encodeComponent(address);
      uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$encodedAddress',
      );
    } else {
      return;
    }

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  /// Builds a Google Maps directions URL from coordinates
  static String buildMapsUrl(double lat, double lng, {String? label}) {
    final encodedLabel = Uri.encodeComponent(label ?? '');
    return 'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
  }

  /// Builds a Google Maps search URL from address string
  static String buildAddressSearchUrl(String address) {
    final encoded = Uri.encodeComponent(address);
    return 'https://www.google.com/maps/search/?api=1&query=$encoded';
  }
}
