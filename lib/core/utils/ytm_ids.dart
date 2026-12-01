/// Helpers for normalizing YouTube Music playlist/collection and channel IDs.
String normalizeYtmPlaylistId(String id) {
  if (id.startsWith('VL')) return id.substring(2);
  if (id.startsWith('MPSP')) return id.substring(4);
  return id;
}

String normalizeYtmChannelId(String channelId) {
  if (channelId.startsWith('MPLA')) return channelId.substring(4);
  return channelId;
}

bool isYtmLikedSongsPlaylistId(String id) => normalizeYtmPlaylistId(id) == 'LM';
