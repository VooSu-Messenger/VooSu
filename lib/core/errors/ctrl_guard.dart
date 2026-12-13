import 'package:voosu/core/errors/ctrl_messages.dart';


void ensureCtrlSuccess(int? code, {Map<String, dynamic>? params}) {
  if (CtrlMessages.isSuccess(code)) {
    return;
  }
  throw StateError(CtrlMessages.messageFor(code, params: params));
}
