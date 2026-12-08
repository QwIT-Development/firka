import 'package:flutter_bloc/flutter_bloc.dart';

enum ActiveToastType { fetching, error, reauth, none }

class ToastState {
  final ActiveToastType type;
  final Object? extra;

  const ToastState(this.type, [this.extra]);
}

class ToastCubit extends Cubit<ToastState> {
  ToastCubit() : super(const ToastState(ActiveToastType.none));

  void setActiveToast(ActiveToastType type, [Object? extra]) {
    emit(ToastState(type, extra));
  }

  void clear() {
    setActiveToast(ActiveToastType.none);
  }
}
