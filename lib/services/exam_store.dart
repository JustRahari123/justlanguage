import '../models/exam.dart';
import 'app_state.dart';

/// Exam Prep purchase + DET bookings (Split Plan A). Nothing else
/// lives here.
///
/// Exam Prep access is unlocked ONLY by a successful one-time
/// purchase. Never unlocked on a failed or cancelled payment.
/// The Papi payment is a mock in v0.1: no live Papi call, no real
/// money is taken. In v0.2 this is replaced by the real Papi
/// webhook: unlock ONLY on confirmed SUCCESS from Papi.
class ExamStore {
  final AppState state;
  ExamStore(this.state);

  /// Mock Papi payment for Exam Prep. `succeed: false` simulates a
  /// failed payment (used in tests): Exam Prep stays locked and an
  /// error message is set.
  void purchaseExamPrepMock(String method, {bool succeed = true}) {
    if (!succeed) {
      state.mutate(() {
        state.examPrepUnlocked = false;
        state.examPrepPaymentError =
            'Payment did not go through — Exam Prep is still locked. Please try again.';
      });
      return;
    }
    state.mutate(() {
      state.examPrepUnlocked = true;
      state.examPrepPaymentMethod = method;
      state.examPrepPaymentError = null;
    });
  }

  void cancelExamPrepPurchase() {
    state.examPrepPaymentError =
        'Payment cancelled — Exam Prep is still locked. You can try again any time.';
    state.refresh();
  }

  /// Creates a booking request. Status starts at Requested; payment
  /// moves it to Paid; a voucher is attached only by the owner.
  /// Bookings are local in v0.1 and are not persisted.
  DetBooking createBooking(DetBookingType type) {
    final booking = DetBooking(
      id: 'DET-${state.bookings.length + 1}',
      type: type,
    );
    state.bookings.add(booking);
    state.refresh();
    return booking;
  }

  /// Owner supplies a real voucher code (from Duolingo's Global
  /// Partner Network). The app never generates a code itself — this
  /// is the only way a booking becomes "Voucher sent".
  void supplyVoucher(String bookingId, String code) {
    final i = state.bookings.indexWhere((b) => b.id == bookingId);
    if (i < 0) return;
    if (code.trim().isEmpty) return;
    state.bookings[i] = state.bookings[i].copyWith(
      status: DetBookingStatus.voucherSent,
      voucherCode: code.trim(),
    );
    state.refresh();
  }

  /// A second account on the same phone must not see the first
  /// account's booking requests. Called from log-out; the Exam
  /// Prep units themselves are shared content and stay loaded.
  void resetForLogout() => state.bookings.clear();
}
