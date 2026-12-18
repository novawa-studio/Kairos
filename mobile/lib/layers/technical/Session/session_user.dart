import 'package:equatable/equatable.dart';

class SessionUser extends Equatable {
  const SessionUser({required this.id, required this.email, required this.displayName, required this.isAdmin});

  factory SessionUser.fromJson(Map<String, dynamic> json) => SessionUser(
        id: json['id'] as String,
        email: json['email'] as String,
        displayName: json['displayName'] as String,
        isAdmin: json['isAdmin'] as bool? ?? false,
      );

  final String id;
  final String email;
  final String displayName;
  final bool isAdmin;

  Map<String, Object> toJson() => {'id': id, 'email': email, 'displayName': displayName, 'isAdmin': isAdmin};

  @override
  List<Object> get props => [id, email, displayName, isAdmin];
}
