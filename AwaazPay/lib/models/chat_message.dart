class ChatMessage {
  final String text;
  final bool fromUser;
  final DateTime time;
  final String? actionLabel;
  final String? actionRoute;
  ChatMessage(this.text, this.fromUser, {this.actionLabel, this.actionRoute}) : time = DateTime.now();
}
