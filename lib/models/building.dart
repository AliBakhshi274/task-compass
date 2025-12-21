class Building {
  final int? id;
  final String name;
  final String address;
  final String type;
  final String nextInspectionDate; // next scheduled inspection date

  Building({
    this.id,
    required this.name,
    required this.address,
    required this.type,
    required this.nextInspectionDate,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'address': address,
      'type': type,
      'next_inspection_date': nextInspectionDate,
    };
  }

  factory Building.fromMap(Map<String, dynamic> map) {
    return Building(
      id: map['id'],
      name: map['name'],
      address: map['address'],
      type: map['type'],
      nextInspectionDate: map['next_inspection_date'],
    );
  }
}
