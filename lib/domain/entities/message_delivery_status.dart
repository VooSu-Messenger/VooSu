enum MessageDeliveryStatus { queued, sending, sent, delivered, read, failed }

extension MessageDeliveryStatusX on MessageDeliveryStatus {
  String get wire {
    return switch (this) {
      MessageDeliveryStatus.queued => 'queued',
      MessageDeliveryStatus.sending => 'sending',
      MessageDeliveryStatus.sent => 'sent',
      MessageDeliveryStatus.delivered => 'delivered',
      MessageDeliveryStatus.read => 'read',
      MessageDeliveryStatus.failed => 'failed',
    };
  }

  static MessageDeliveryStatus fromWire(String value) {
    return switch (value) {
      'queued' => MessageDeliveryStatus.queued,
      'sending' => MessageDeliveryStatus.sending,
      'failed' => MessageDeliveryStatus.failed,
      'delivered' => MessageDeliveryStatus.delivered,
      'read' => MessageDeliveryStatus.read,
      _ => MessageDeliveryStatus.sent,
    };
  }
}
