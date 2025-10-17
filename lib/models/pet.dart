class Pet {
  final int petId;
  final String name;
  final String type;
  final int age;
  final String description;
  final String imageUrl;
  final int ownerId;

  Pet({
    required this.petId,
    required this.name,
    required this.type,
    required this.age,
    required this.description,
    required this.imageUrl,
    required this.ownerId,
  });

  factory Pet.fromJson(Map<String, dynamic> json) {
    return Pet(
      petId: json['petId'] ?? 0,
      name: json['name'] ?? '',
      type: json['type'] ?? '',
      age: json['age'] ?? 0,
      description: json['description'] ?? '',
      imageUrl: json['imageUrl'] ?? '',
      ownerId: json['ownerId'] ?? 0,
    );
  }
}
