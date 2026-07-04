import 'dart:convert';

/// Wire protocol shared by the LAN (Wi-Fi) and Nearby (Bluetooth) transports.
///
/// Every message is a single JSON object: `{"type": ..., "data": {...}}`.
/// Over TCP, messages are newline-delimited. Over Nearby Connections, each
/// message is one bytes payload.
class NetMessage {
  static const int protocolVersion = 1;

  /// Sent by the host right after a client connects.
  /// data: {'hostColor': int, 'version': int}
  static const String typeStart = 'start';

  /// A chess move. data: {'from': int, 'to': int, 'promo': String?}
  /// Square indices use the squares package convention (0 = a8 .. 63 = h1).
  static const String typeMove = 'move';

  /// The sender resigns. data: {}
  static const String typeResign = 'resign';

  /// The sender is leaving (back button / app closed). data: {}
  static const String typeBye = 'bye';

  final String type;
  final Map<String, dynamic> data;

  const NetMessage(this.type, [this.data = const {}]);

  NetMessage.start({required int hostColor})
      : this(typeStart, {'hostColor': hostColor, 'version': protocolVersion});

  NetMessage.move({required int from, required int to, String? promo})
      : this(typeMove, {'from': from, 'to': to, 'promo': promo});

  const NetMessage.resign() : this(typeResign);

  const NetMessage.bye() : this(typeBye);

  String encode() => jsonEncode({'type': type, 'data': data});

  /// Returns null if [raw] isn't a valid message.
  static NetMessage? decode(String raw) {
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic>) return null;
      final type = json['type'];
      if (type is! String) return null;
      final data = json['data'];
      return NetMessage(
        type,
        data is Map<String, dynamic> ? data : const {},
      );
    } catch (_) {
      return null;
    }
  }
}
