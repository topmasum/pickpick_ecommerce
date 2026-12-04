class AppInfo {
  static const name = 'Pick Pick';
}

/// Firestore collection names in one place
class Col {
  static const users = 'users';
  static const products = 'products';
  static const categories = 'categories';
  static const orders = 'orders';
  static const settings = 'settings';
}

class DeliveryZone {
  static const insideDhaka = 'inside_dhaka';
  static const outsideDhaka = 'outside_dhaka';

  static const labels = {
    insideDhaka: 'Inside Dhaka',
    outsideDhaka: 'Outside Dhaka',
  };
}

class Roles {
  static const customer = 'customer';
  static const admin = 'admin';
}