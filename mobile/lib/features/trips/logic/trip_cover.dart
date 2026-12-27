/// Built-in photos for trips. The API has no cover photo yet, so the app picks
/// one that suits the trip's destination or name.
enum TripCover {
  spiti({'spiti', 'kaza', 'langza', 'lahaul', 'kinnaur'}),
  lake({'ladakh', 'leh', 'pangong', 'nubra', 'kargil', 'nainital', 'lake'}),
  beach({
    ...{'goa', 'beach', 'sea', 'island', 'andaman', 'lakshadweep', 'gokarna'},
    ...{'pondicherry', 'puducherry', 'puri', 'varkala', 'kovalam', 'alibaug'},
    ...{'calangute', 'panaji', 'diu', 'maldives', 'bali', 'phuket'},
  }),
  hills({
    ...{'munnar', 'ooty', 'coorg', 'kodaikanal', 'wayanad', 'kerala', 'assam'},
    ...{'darjeeling', 'meghalaya', 'shillong', 'lonavala', 'mahabaleshwar'},
    ...{'chikmagalur', 'tea', 'forest'},
  }),
  fort({
    ...{'rajasthan', 'jaipur', 'udaipur', 'jodhpur', 'jaisalmer', 'pushkar'},
    ...{'bikaner', 'chittorgarh', 'agra', 'delhi', 'hampi', 'khajuraho'},
    ...{'gwalior', 'varanasi', 'amritsar', 'fort', 'palace'},
  }),
  mountains({
    ...{'manali', 'himachal', 'shimla', 'kasol', 'dharamshala', 'mcleodganj'},
    ...{'kullu', 'bir', 'dalhousie', 'kashmir', 'srinagar', 'gulmarg'},
    ...{'uttarakhand', 'mussoorie', 'rishikesh', 'auli', 'kedarnath'},
    ...{'sikkim', 'gangtok', 'nepal', 'himalaya', 'himalayas', 'trek'},
    ...{'mountain', 'mountains'},
  }),

  /// Anywhere else.
  journey({});

  const TripCover(this._words);

  final Set<String> _words;

  String get asset => 'assets/covers/$name.jpg';

  /// The destination decides. The name is used when it says nothing.
  static TripCover of({required String destination, required String name}) =>
      _match(destination) ?? _match(name) ?? journey;

  static TripCover? _match(String text) {
    final words = text.toLowerCase().split(RegExp('[^a-z]+')).toSet();
    for (final cover in values) {
      if (cover._words.any(words.contains)) return cover;
    }
    return null;
  }
}
