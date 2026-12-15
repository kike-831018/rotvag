import 'package:cloud_firestore/cloud_firestore.dart';

class CareersVacancy {
  const CareersVacancy({
    required this.id,
    required this.title,
    required this.description,
    required this.requirements,
    required this.location,
    required this.modality,
    required this.employmentType,
    required this.active,
  });

  final String id;
  final String title;
  final String description;
  final String requirements;
  final String location;
  final String modality;
  final String employmentType;
  final bool active;

  factory CareersVacancy.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    return CareersVacancy(
      id: doc.id,
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      requirements: data['requirements'] as String? ?? '',
      location: data['location'] as String? ?? '',
      modality: data['modality'] as String? ?? '',
      employmentType: data['employmentType'] as String? ?? '',
      active: data['active'] == true,
    );
  }
}
