import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// ───────────────────────── Events ─────────────────────────

sealed class LoginEvent extends Equatable {
  const LoginEvent();

  @override
  List<Object?> get props => [];
}

class LoginEmailChanged extends LoginEvent {
  const LoginEmailChanged(this.email);
  final String email;

  @override
  List<Object?> get props => [email];
}

class LoginPasswordChanged extends LoginEvent {
  const LoginPasswordChanged(this.password);
  final String password;

  @override
  List<Object?> get props => [password];
}

class LoginObscureToggled extends LoginEvent {
  const LoginObscureToggled();
}

class LoginRememberToggled extends LoginEvent {
  const LoginRememberToggled();
}

class LoginSubmitted extends LoginEvent {
  const LoginSubmitted();
}

// ───────────────────────── State ─────────────────────────

enum LoginStatus { idle, submitting, success }

class LoginState extends Equatable {
  const LoginState({
    this.email = '',
    this.password = '',
    this.obscure = true,
    this.rememberMe = false,
    this.showErrors = false,
    this.status = LoginStatus.idle,
  });

  final String email;
  final String password;
  final bool obscure;
  final bool rememberMe;
  final bool showErrors;
  final LoginStatus status;

  static String? _validateEmail(String value) {
    final v = value.trim();
    if (v.isEmpty) return 'Email is required';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) {
      return 'Enter a valid email';
    }
    return null;
  }

  static String? _validatePassword(String value) {
    if (value.isEmpty) return 'Password is required';
    if (value.length < 6) return 'Minimum 6 characters';
    return null;
  }

  String? get emailError => showErrors ? _validateEmail(email) : null;
  String? get passwordError => showErrors ? _validatePassword(password) : null;

  bool get isValid =>
      _validateEmail(email) == null && _validatePassword(password) == null;

  LoginState copyWith({
    String? email,
    String? password,
    bool? obscure,
    bool? rememberMe,
    bool? showErrors,
    LoginStatus? status,
  }) {
    return LoginState(
      email: email ?? this.email,
      password: password ?? this.password,
      obscure: obscure ?? this.obscure,
      rememberMe: rememberMe ?? this.rememberMe,
      showErrors: showErrors ?? this.showErrors,
      status: status ?? this.status,
    );
  }

  @override
  List<Object?> get props =>
      [email, password, obscure, rememberMe, showErrors, status];
}

// ───────────────────────── Bloc ─────────────────────────

class LoginBloc extends Bloc<LoginEvent, LoginState> {
  LoginBloc() : super(const LoginState()) {
    on<LoginEmailChanged>(
      (event, emit) => emit(state.copyWith(email: event.email)),
    );
    on<LoginPasswordChanged>(
      (event, emit) => emit(state.copyWith(password: event.password)),
    );
    on<LoginObscureToggled>(
      (event, emit) => emit(state.copyWith(obscure: !state.obscure)),
    );
    on<LoginRememberToggled>(
      (event, emit) => emit(state.copyWith(rememberMe: !state.rememberMe)),
    );
    on<LoginSubmitted>(_onSubmitted);
  }

  Future<void> _onSubmitted(
    LoginSubmitted event,
    Emitter<LoginState> emit,
  ) async {
    if (state.status == LoginStatus.submitting) return;

    emit(state.copyWith(showErrors: true));
    if (!state.isValid) return;

    emit(state.copyWith(status: LoginStatus.submitting));

    // TODO(backend): replace with AuthRepository.signIn(email, password).
    await Future<void>.delayed(const Duration(milliseconds: 1200));

    emit(state.copyWith(status: LoginStatus.success));
  }
}
