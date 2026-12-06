enum MessageDeliveryStatus { queued, sending, sent, failed }

extension MessageDeliveryStatusX on MessageDeliveryStatus {
  String get wire {
    return switch (this) {
      MessageDeliveryStatus.queued => 'queued',
      MessageDeliveryStatus.sending => 'sending',
      MessageDeliveryStatus.sent => 'sent',
      MessageDeliveryStatus.failed => 'failed',
    };
  }

  static MessageDeliveryStatus fromWire(String value) {
    return switch (value) {
      'queued' => MessageDeliveryStatus.queued,
      'sending' => MessageDeliveryStatus.sending,
      'failed' => MessageDeliveryStatus.failed,
      _ => MessageDeliveryStatus.sent,
    };
  }
}
