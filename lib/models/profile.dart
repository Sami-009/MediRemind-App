class UserProfile {
  final String name;
  final String age;
  final String emergencyContact;
  const UserProfile({this.name = '', this.age = '', this.emergencyContact = ''});
  UserProfile copyWith({String? name, String? age, String? emergencyContact}) => UserProfile(
    name: name ?? this.name, age: age ?? this.age, emergencyContact: emergencyContact ?? this.emergencyContact);
  bool get isEmpty => name.trim().isEmpty && age.trim().isEmpty && emergencyContact.trim().isEmpty;
}
