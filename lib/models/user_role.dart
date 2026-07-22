enum UserRole {
  customer,
  businessOwner,
  driver;

  String get label {
    switch (this) {
      case UserRole.customer:
        return 'Customer';
      case UserRole.businessOwner:
        return 'Restaurant';
      case UserRole.driver:
        return 'Driver';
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
    }
  }
}
