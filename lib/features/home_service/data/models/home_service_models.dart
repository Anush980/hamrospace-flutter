import 'package:hamrospace/features/home_service/domain/entities/home_service.dart';

class ServiceCategoryModel extends ServiceCategory {
  const ServiceCategoryModel({required super.id, required super.name, super.iconKey, super.description, super.active});

  factory ServiceCategoryModel.fromJson(Map<String, dynamic> j) => ServiceCategoryModel(
        id: j['id'].toString(),
        name: j['name'] as String? ?? '',
        iconKey: j['iconKey'] as String?,
        description: j['description'] as String?,
        active: j['active'] as bool? ?? true,
      );
}

class ServiceOfferingTemplateModel extends ServiceOfferingTemplate {
  const ServiceOfferingTemplateModel({
    required super.id,
    required super.categoryId,
    required super.categoryName,
    required super.name,
    super.active,
  });

  factory ServiceOfferingTemplateModel.fromJson(Map<String, dynamic> j) =>
      ServiceOfferingTemplateModel(
        id: j['id'].toString(),
        categoryId: j['categoryId']?.toString() ?? '',
        categoryName: j['categoryName'] as String? ?? '',
        name: j['name'] as String? ?? '',
        active: j['active'] as bool? ?? true,
      );
}

class HomeServiceProviderModel extends HomeServiceProvider {
  const HomeServiceProviderModel({
    required super.id,
    required super.categoryId,
    required super.categoryName,
    super.categoryIconKey,
    required super.name,
    super.photoUrl,
    super.description,
    super.servicesOffered,
    super.serviceCharge,
    required super.phoneNumber,
    super.whatsappNumber,
    super.address,
    super.city,
    super.latitude,
    super.longitude,
    super.distanceKm,
    super.active,
    super.approvalStatus,
    super.rejectionReason,
    super.ownerId,
  });

  factory HomeServiceProviderModel.fromJson(Map<String, dynamic> j) => HomeServiceProviderModel(
        id: j['id'].toString(),
        categoryId: j['categoryId']?.toString() ?? '',
        categoryName: j['categoryName'] as String? ?? '',
        categoryIconKey: j['categoryIconKey'] as String?,
        name: j['name'] as String? ?? '',
        photoUrl: j['photoUrl'] as String?,
        description: j['description'] as String?,
        servicesOffered: j['servicesOffered'] as String?,
        serviceCharge: (j['serviceCharge'] as num?)?.toDouble(),
        phoneNumber: j['phoneNumber'] as String? ?? '',
        whatsappNumber: j['whatsappNumber'] as String?,
        address: j['address'] as String?,
        city: j['city'] as String?,
        latitude: (j['latitude'] as num?)?.toDouble(),
        longitude: (j['longitude'] as num?)?.toDouble(),
        distanceKm: (j['distanceKm'] as num?)?.toDouble(),
        active: j['active'] as bool? ?? true,
        approvalStatus: j['approvalStatus'] as String?,
        rejectionReason: j['rejectionReason'] as String?,
        ownerId: j['ownerId']?.toString(),
      );
}
