class ServiceCategory {
  const ServiceCategory({required this.id, required this.name, this.iconKey, this.description, this.active = true});
  final String id;
  final String name;
  final String? iconKey;
  final String? description;
  final bool active;
}

class ServiceOfferingTemplate {
  const ServiceOfferingTemplate({
    required this.id,
    required this.categoryId,
    required this.categoryName,
    required this.name,
    this.active = true,
  });

  final String id;
  final String categoryId;
  final String categoryName;
  final String name;
  final bool active;
}

class HomeServiceProvider {
  const HomeServiceProvider({
    required this.id,
    required this.categoryId,
    required this.categoryName,
    this.categoryIconKey,
    required this.name,
    this.photoUrl,
    this.description,
    this.servicesOffered,
    this.serviceCharge,
    required this.phoneNumber,
    this.whatsappNumber,
    this.address,
    this.city,
    this.latitude,
    this.longitude,
    this.distanceKm,
    this.active = true,
    this.approvalStatus,
    this.rejectionReason,
    this.ownerId,
  });

  final String id;
  final String categoryId;
  final String categoryName;
  final String? categoryIconKey;
  final String name;
  final String? photoUrl;
  final String? description;
  final String? servicesOffered;
  final double? serviceCharge;
  final String phoneNumber;
  final String? whatsappNumber;
  final String? address;
  final String? city;
  final double? latitude;
  final double? longitude;
  final double? distanceKm;
  final bool active;
  final String? approvalStatus; // PENDING/APPROVED/REJECTED
  final String? rejectionReason;
  final String? ownerId;
}
