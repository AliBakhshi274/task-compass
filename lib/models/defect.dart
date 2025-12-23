class Defect {
  final int? id;
  final int buildingId;
  final String title;
  final String description;
  // final String photoPath; // path to the photo file
  final String deadline; // deadline for fixing the defect
  final int isFixed; // 0 = not fixed, 1 = fixed

  final List<String> photoPaths;

  Defect({
    this.id,
    required this.buildingId,
    required this.title,
    required this.description,
    // required this.photoPath,
    required this.deadline,
    this.isFixed = 0, // default to not fixed
    this.photoPaths = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'building_id': buildingId,
      'title': title,
      'description': description,
      // 'photo_path': photoPath,
      'deadline': deadline,
      'is_fixed': isFixed,
    };
  }

  factory Defect.fromMap(Map<String, dynamic> map, {List<String>? photos}) {
    return Defect(
      id: map['id'],
      buildingId: map['building_id'],
      title: map['title'],
      description: map['description'],
      // photoPath: map['photo_path'],
      deadline: map['deadline'],
      isFixed: map['is_fixed'],
      photoPaths: photos ?? [],
    );
  }

}
