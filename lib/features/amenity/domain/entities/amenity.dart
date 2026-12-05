class Amenity {
  const Amenity({
    required this.id,
    required this.name,
    this.description,
    this.iconUrl,
    this.featured = false,
    this.active = true,
  });

  final String id;
  final String name;
  final String? description;
  final String? iconUrl;
  final bool featured;
  final bool active;
}

class AmenityFilter {
  const AmenityFilter({this.search, this.isFeatured, this.isActive});
  final String? search;
  final bool? isFeatured;
  final bool? isActive;
}
