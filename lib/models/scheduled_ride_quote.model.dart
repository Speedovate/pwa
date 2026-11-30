typedef ScheduledRideQuote = ({
  int vehicleTypeId,
  int pricingProfileId,
  double subTotal,
  double discount,
  double total,
  int paymentId,
});

typedef ScheduledRideSelection = ({
  DateTime pickup,
  ScheduledRideQuote quote,
});

const scheduledRideUnconfirmedMessage =
    "We couldn't confirm your scheduled ride. Check Upcoming Rides before booking again.";

const scheduledFareUnavailableMessage =
    "Could not get an estimate for this pickup time.";

class ScheduledRideQuoteException implements Exception {
  const ScheduledRideQuoteException(this.message);

  final String message;
}

String? scheduledRideRejectionMessage(int statusCode, String message) {
  if (statusCode == 401) return "Please log in again to schedule a ride.";
  if (statusCode == 429) return "Too many requests. Wait a moment and try again.";
  if (statusCode != 400 && statusCode != 422) return null;

  // Legacy endpoints also return internal exceptions as HTTP 400.
  const customerMessages = {
    "Scheduled rides are not available for this booking.",
    "Select different pickup and drop-off locations.",
    "Select a vehicle for this scheduled ride.",
    "Pickup and drop-off must be in the same service area.",
    "This vehicle is not available for the selected route.",
    "Enter a pickup date and time.",
    "Enter a valid pickup date and time.",
    "Pickup time must be in the future.",
    "The scheduled fare changed. Review the new estimate and try again.",
    "Ongoing booking!",
    "Low balance. Top up now!",
  };
  return customerMessages.contains(message) ? message : null;
}

// The picker's UTC fields already represent the Manila wall-clock time.
Map<String, String> scheduledPickupParameters(DateTime pickup) {
  final iso = pickup.toIso8601String();
  final dateEnd = iso.indexOf('T');
  return {
    'pickup_date': iso.substring(0, dateEnd),
    'pickup_time': iso.substring(dateEnd + 1, dateEnd + 9),
  };
}
