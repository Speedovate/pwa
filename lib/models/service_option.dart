import 'package:flutter/material.dart';
import 'package:pwa/models/address.model.dart';
import 'package:pwa/models/order.model.dart';

enum ServiceOption {
  express(Icons.electric_rickshaw_outlined, 'Express', 'Exclusive Ride'),
  errands(Icons.inventory_2_outlined, 'Errand', 'Pick & Drop'),
  eatOut(Icons.restaurant_outlined, 'Eat Out', 'Ride & Dine'),
  explore(Icons.explore_outlined, 'Explore', 'Stay Tuned');

  const ServiceOption(this.icon, this.label, this.subtitle);

  final IconData icon;
  final String label;
  final String subtitle;

  bool get canBook => this != explore;

  ServiceOption forDropoff(Address? dropoff) {
    if (this != express && this != eatOut) return this;
    return _matchesPartner(dropoff?.featureName) ||
            _matchesPartner(dropoff?.addressLine)
        ? eatOut
        : express;
  }

  static ServiceOption fromOrder(Order order) {
    // Errands can also be delivered to a partner restaurant.
    if (order.hasLuggage == true ||
        order.hasLuggageFee ||
        (order.hasLuggage == null &&
            (order.quantity ?? 0) > 0 &&
            order.note?.trim().isNotEmpty == true)) {
      return errands;
    }
    switch (order.taxiOrder?.tripDetails?.bookingService) {
      case 'eat_out':
        return eatOut;
      case 'express':
        return express;
    }
    return _matchesPartner(order.taxiOrder?.dropoffAddress) ? eatOut : express;
  }

  static bool _matchesPartner(String? name) {
    if (name == null) return false;
    final words = name.toLowerCase().split(RegExp(r'[^a-z0-9]+')).toSet();
    return (words.contains('max') && words.contains('bunny')) ||
        (words.contains('sabie') && words.contains('bakes'));
  }
}

/// A tour booking (`trip_details.booking_service` is "tour", or it carries its tour).
bool isTourOrder(Order order) =>
    order.taxiOrder?.tripDetails?.bookingService == 'tour' || order.taxiOrder?.tourOrder != null;

/// The service a booking was, as the home page names them: Tour, Errand, Eat Out or Tricycle.
String bookingServiceLabel(Order order) {
  if (isTourOrder(order)) return 'Tour';
  return switch (ServiceOption.fromOrder(order)) {
    ServiceOption.errands => 'Errand',
    ServiceOption.eatOut => 'Eat Out',
    _ => 'Tricycle',
  };
}
