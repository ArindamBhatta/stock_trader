import 'package:equatable/equatable.dart';

/// A one-off message (snackbar) carried in a state. The [id] increases each
/// time, so two identical messages in a row are still shown twice.
class UiMessage extends Equatable {
  const UiMessage(this.id, this.text, {this.isError = true});

  final int id;
  final String text;
  final bool isError;

  @override
  List<Object?> get props => [id, text, isError];
}
