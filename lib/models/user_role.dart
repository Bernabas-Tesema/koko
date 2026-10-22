enum UserRole {
  customer,
  businessOwner,
  driver,
  admin;

  String get label {
    switch (this) {
      case UserRole.customer:
        return 'Customer';
      case UserRole.businessOwner:
        return 'Restaurant';
      case UserRole.driver:
        return 'Driver';
      case UserRole.admin:
        return 'Admin';
    }
  }

  String get subtitle {
    switch (this) {
      case UserRole.customer:
        return 'Order food nearby';
      case UserRole.businessOwner:
        return 'Manage your restaurant';
      case UserRole.driver:
        return 'Deliver orders & earn';
      case UserRole.admin:
        return 'Manage KOKO platform';
    }
  }

  String get apiCode {
    switch (this) {
      case UserRole.customer:
        return 'customer';
      case UserRole.businessOwner:
        return 'business_owner';
      case UserRole.driver:
        return 'delivery_driver';
      case UserRole.admin:
        // Login payload maps backend super_admin → "admin" for this client.
        return 'admin';
    }
  }
}
