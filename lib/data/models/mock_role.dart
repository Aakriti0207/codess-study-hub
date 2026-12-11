enum MockRole { student, moderator, administrator }

extension MockRolePermissions on MockRole {
  bool get canModerate =>
      this == MockRole.moderator || this == MockRole.administrator;
  bool get canAdminister => this == MockRole.administrator;
}
