import 'package:flutter/foundation.dart';
import 'package:flutter_foodapp/core/api_client.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'support_event.dart';
import 'support_state.dart';

class SupportBloc extends Bloc<SupportEvent, SupportState> {
  SupportBloc() : super(const SupportState()) {
    on<SupportStarted>((e, emit) {});
    on<SupportTopicChanged>((e, emit) => emit(state.copyWith(
          topic: e.topic,
          clearSuccess: true,
          error: null,
        )));
    on<SupportOrderChanged>((e, emit) => emit(state.copyWith(
          orderId: e.orderId,
          clearSuccess: true,
          error: null,
        )));
    on<SupportMessageChanged>((e, emit) => emit(state.copyWith(
          message: e.message,
          clearSuccess: true,
          error: null,
        )));
    on<SupportSubmitted>(_submit);
  }

  Future<void> _submit(SupportSubmitted e, Emitter<SupportState> emit) async {
    if (!state.canSubmit) return;
    emit(state.copyWith(sending: true, error: null, clearSuccess: true));

    try {
      // Lands in the admin dashboard → Support; answers show in "My messages" (and by e-mail).
      final res = await dio.post('/support/tickets', data: {
        'topic': state.topic,
        'orderId': state.orderId.trim(),
        'message': state.message.trim(),
      });
      final ticketId = '${(res.data as Map)['id']}';
      emit(state.copyWith(
        sending: false,
        successTicketId: ticketId,
        message: '',
        orderId: '',
      ));
    } catch (err) {
      debugPrint('Support ticket failed: $err');
      emit(state.copyWith(sending: false, error: 'send_failed'));
    }
  }
}
